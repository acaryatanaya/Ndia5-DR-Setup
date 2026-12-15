############################################
# Valkey Password from Existing Backend Secret
###########################################
ephemeral "aws_secretsmanager_secret_version" "valkey_credentials" {
  secret_id = "ndia5/dr/backend"
}

############################
# Existing VPC 
############################
data "aws_vpc" "this" {
  id = var.vpc_id
}

data "aws_subnet" "this" {
  for_each = toset(local.all_subnet_ids)

  id = each.value

  lifecycle {
    postcondition {
      condition     = self.vpc_id == var.vpc_id
      error_message = "Subnet ${self.id} belongs to ${self.vpc_id}, not to the configured VPC ${var.vpc_id}."
    }
  }
}

# RDS read replica and replicated ECR repositories.
data "aws_db_instance" "replica" {
  count = var.rds_replica_identifier != null ? 1 : 0

  db_instance_identifier = var.rds_replica_identifier
}

data "aws_db_subnet_group" "rds" {
  count = var.rds_replica_identifier != null ? 1 : 0

  name = data.aws_db_instance.replica[0].db_subnet_group
}

data "aws_ecr_repository" "this" {
  for_each = toset(var.ecr_repository_names)

  name = each.value
}

############################
# Guards for EKS (fail at plan time with a clear message)
############################
resource "terraform_data" "eks_prereqs" {
  count = var.create_eks ? 1 : 0

  lifecycle {
    precondition {
      condition     = length(distinct([for id in var.eks_subnet_ids : local.subnet_azs[id]])) >= 2
      error_message = "eks_subnet_ids must contain subnets in at least 2 different availability zones."
    }
    precondition {
      condition     = data.aws_vpc.this.enable_dns_support && data.aws_vpc.this.enable_dns_hostnames
      error_message = "The VPC must have DNS support and DNS hostnames enabled. A private-only EKS endpoint cannot be resolved without them."
    }
  }
}

############################
# Optional: account-wide "EBS encryption by default" for this region
############################
resource "aws_ebs_encryption_by_default" "this" {
  count = var.enable_ebs_encryption_by_default ? 1 : 0

  enabled = true
}

############################
# Bastion server (modules/EC-2): Ubuntu 22.04, key pair, IAM role + profile, encrypted root volume,
# users + AWS CLI + kubectl + eksctl via user data. Uses YOUR existing private subnet and security
# group(s); nothing is created for networking.
############################
module "ec2" {
  source = "./modules/EC-2"

  name           = "${local.name}-bastion"
  instance_count = 1
  instance_type  = var.bastion_instance_type
  os             = "ubuntu-22.04"
  ami_id         = var.bastion_ami_id

  subnet_ids          = [var.bastion_subnet_id]
  vpc_id              = var.vpc_id
  ssh_allowed_cidrs   = var.bastion_ssh_allowed_cidrs
  associate_public_ip = false # private subnet: no public IP, no Elastic IP
  create_eip          = false
  root_volume_size    = var.bastion_root_volume_size # encrypted with the default EBS key by the module

  # IAM role + instance profile
  iam_managed_policy_arns = local.bastion_managed_policy_arns
  iam_inline_policy_json  = local.bastion_inline_policy

  # First-boot bootstrap
  region = var.region
  # eks_cluster_name = var.create_eks ? module.eks_cluster[0].cluster_name : ""
  eks_cluster_name = var.create_eks ? local.eks_cluster_name : ""
  kubectl_minor    = var.eks_version
  extra_packages   = var.bastion_extra_packages

  depends_on = [data.aws_subnet.this]
}

############################
# Optional: let the bastion reach the RDS replica (adds a rule to the existing SG)
############################
resource "aws_vpc_security_group_ingress_rule" "bastion_to_rds" {
  for_each = var.allow_bastion_to_rds ? toset(local.rds_security_group_ids) : toset([])

  security_group_id            = each.value
  referenced_security_group_id = module.ec2.security_group_id
  ip_protocol                  = "tcp"
  from_port                    = local.rds_port
  to_port                      = local.rds_port
  description                  = "Bastion access to RDS replica"
}

############################
# EKS (modules/EKS-CLUSTER): private endpoint only; control plane and nodes share eks_subnet_ids
############################
module "eks_cluster" {
  source = "./modules/EKS-CLUSTER"
  count  = var.create_eks ? 1 : 0

  name            = local.eks_cluster_name
  cluster_version = var.eks_version
  subnet_ids      = var.eks_subnet_ids # control plane network interfaces AND worker nodes

  # Private only: the API is reachable from inside the VPC (the bastion), never from the internet.
  endpoint_private_access = true
  endpoint_public_access  = false

  vpc_id                         = var.vpc_id
  api_allowed_security_group_ids = [module.ec2.security_group_id, var.platform_codebuild_security_group_id] # the bastion may reach the API (443)
  enabled_log_types              = var.eks_enabled_log_types

  # Static keys (values may be unknown until apply), so for_each works on the first run.
  admin_principals = merge(
    { for i, arn in var.eks_admin_principal_arns : "extra-${i}" => arn },
    {
      bastion   = module.ec2.role_arn
      codebuild = var.platform_codebuild_role_arn
    }
  )

  # Worker nodes: eks-node-1, eks-node-2, ... (the EKS cluster security group is added automatically)
  node_group_name     = var.eks_node_group_name
  node_instance_types = var.eks_node_instance_types
  node_capacity_type  = var.eks_node_capacity_type
  node_disk_size      = var.eks_node_disk_size

  node_min_size     = var.eks_node_min_size
  node_desired_size = var.eks_node_desired_size
  node_max_size     = var.eks_node_max_size

  addons                    = var.eks_addons
  fluent_bit_s3_bucket_name = var.fluent_bit_s3_bucket_name
  fluent_bit_s3_prefix      = var.fluent_bit_s3_prefix

  #Application Service Account Configuration
  application_irsa_roles = var.application_irsa_roles

  depends_on = [terraform_data.eks_prereqs]
}
# EKS creates its own cluster security group (attached to the control plane and the nodes).
############################################
# Valkey Serverless Subnet Validation
############################################

resource "terraform_data" "valkey_prereqs" {
  lifecycle {
    precondition {
      condition = (
        var.rds_replica_identifier != null &&
        length(local.rds_subnet_ids) >= 2 &&
        try(
          data.aws_db_subnet_group.rds[0].vpc_id == var.vpc_id,
          false
        ) &&
        length(distinct([
          for id in local.rds_subnet_ids :
          local.subnet_azs[id]
        ])) >= 2
      )

      error_message = "Valkey requires an existing RDS subnet group in the configured VPC with at least two subnets across two Availability Zones."
    }
  }
}

############################################
# Amazon ElastiCache Serverless - Valkey
############################################

module "elastic_cache" {
  source = "./modules/ELASTIC-CACHE"

  name   = var.valkey_name
  vpc_id = var.vpc_id

  # Reuse existing RDS subnets
  subnet_ids = local.rds_subnet_ids

  # Existing EKS and Bastion security groups
  allowed_security_group_ids = merge(
    {
      bastion = module.ec2.security_group_id
    },
    var.create_eks ? {
      eks_nodes = module.eks_cluster[0].node_security_group_id
    } : {}
  )

  # Engine
  engine_version = var.valkey_engine_version

  # ACL username
  user_name = var.valkey_user_name

  # ACL group
  user_group_id = var.valkey_user_group_id

  # Password from existing Secrets Manager secret
  user_password = jsondecode(
    ephemeral.aws_secretsmanager_secret_version.valkey_credentials.secret_string
  )["REDIS_PASSWORD"]

  user_password_version = var.valkey_user_password_version

  access_string = var.valkey_access_string

  # Serverless capacity
  max_storage_gb      = var.valkey_max_storage_gb
  max_ecpu_per_second = var.valkey_max_ecpu_per_second

  # Backup configuration
  snapshot_retention_days = var.valkey_snapshot_retention_days
  daily_snapshot_time     = var.valkey_daily_snapshot_time

  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "Terraform"
    Name        = var.valkey_name
  }

  depends_on = [
    module.eks_cluster,
    terraform_data.valkey_prereqs
  ]
}

# ############################
# # OpenSearch DR
# ############################

# module "opensearch" {
#   source = "./modules/OPENSEARCH"

#   domain_name    = "ndia5-dr-opensearch"
#   engine_version = "OpenSearch_3.5"

#   instance_type  = "t3.medium.search"
#   instance_count = 1

#   vpc_id    = var.vpc_id
#   subnet_id = var.opensearch_subnet_id

#   # Permit HTTPS from the EKS worker nodes and bastion.
#   allowed_security_group_ids = toset(compact([
#     module.ec2.security_group_id,
#     try(module.eks_cluster[0].node_security_group_id, "")
#   ]))

#   volume_size       = 100
#   volume_type       = "gp3"
#   volume_iops       = 3000
#   volume_throughput = 125

#   master_user_name     = var.opensearch_master_user_name
#   master_user_password = var.opensearch_master_user_password

#   snapshot_bucket_name = var.opensearch_snapshot_bucket_name
#   snapshot_role_name  = "ndia5-dr-OpenSearchSnapshot-Role"

#   tags = {
#     Project     = "Bankify-Ndia5"
#     Environment = "DR"
#     Name        = "ndia5-dr-opensearch"
#   }

#   depends_on = [
#     module.eks_cluster,
#     data.aws_subnet.this
#   ]
# }

############################
# Network Load Balancer
############################

resource "terraform_data" "nlb_prereqs" {
  lifecycle {
    precondition {
      condition = (
        length(distinct([
          for mapping in var.nlb_subnet_mappings :
          data.aws_subnet.this[mapping.subnet_id].availability_zone
        ])) == 2
      )

      error_message = "NLB subnet mappings must use two different Availability Zones."
    }
  }
}

module "nlb" {
  source = "./modules/NLB"

  name   = "Ndia5-DR-NLB"
  vpc_id = var.vpc_id

  subnet_mappings = var.nlb_subnet_mappings

  allowed_cidrs = ["0.0.0.0/0"]

  health_check_protocol = "HTTPS"
  health_check_path     = "/"
  health_check_matcher  = "200-499"

  depends_on = [terraform_data.nlb_prereqs]

  tags = {
    Project = "Ndia5"
    Region  = "ap-south-2"
  }
}
