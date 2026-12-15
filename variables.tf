############################
# General
############################
variable "region" {
  description = "AWS region."
  type        = string
  default     = "ap-south-2" # Hyderabad
}

variable "project" {
  description = "Project name, used as a resource name prefix and tag."
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)."
  type        = string
  default     = "prod"
}

variable "tags" {
  description = "Extra tags applied to everything Terraform creates."
  type        = map(string)
  default     = {}
}

############################
# Existing VPC, subnets and security groups (created outside Terraform, only looked up)
############################
variable "vpc_id" {
  description = "ID of the existing VPC."
  type        = string

  validation {
    condition     = startswith(var.vpc_id, "vpc-")
    error_message = "vpc_id must look like vpc-0123456789abcdef0."
  }
}

# --- Subnets: one setting per resource ---
variable "bastion_subnet_id" {
  description = "Existing PRIVATE subnet for the bastion."
  type        = string

  validation {
    condition     = startswith(var.bastion_subnet_id, "subnet-")
    error_message = "bastion_subnet_id must look like subnet-0123456789abcdef0."
  }
}

variable "eks_subnet_ids" {
  description = "Existing subnets shared by the EKS control plane and the worker nodes"
  type        = list(string)
  default     = []
}

# --- Security groups ---
variable "bastion_ssh_allowed_cidrs" {
  description = "CIDR ranges allowed to SSH (port 22) to the bastion"
  type        = list(string)

  validation {
    condition     = length(var.bastion_ssh_allowed_cidrs) >= 1 && alltrue([for c in var.bastion_ssh_allowed_cidrs : can(cidrhost(c, 0))])
    error_message = "Provide at least one valid CIDR (e.g. 10.0.0.0/16) for SSH access to the bastion."
  }

  validation {
    condition     = !contains(var.bastion_ssh_allowed_cidrs, "0.0.0.0/0")
    error_message = "Do not open SSH to 0.0.0.0/0. Use your VPC, VPN or office CIDR."
  }
}

variable "eks_node_security_group_ids" {
  description = "Existing security group(s) added to every EKS worker node"
  type        = list(string)
  default     = []
}

############################
# Existing services (RDS replica, ECR) - looked up, not created
############################
variable "rds_replica_identifier" {
  description = "DB instance identifier of the existing RDS read replica in this region"
  type        = string
  default     = null
}

variable "ecr_repository_names" {
  description = "Names of the existing (replicated) ECR repositories in this region."
  type        = list(string)
  default     = []
}

variable "allow_bastion_to_rds" {
  description = "Add an inbound rule (bastion's first security group -> DB port) to the RDS replica's security group(s)."
  type        = bool
  default     = false
}

############################
# Bastion server (Ubuntu 22.04)
############################

variable "bastion_instance_type" {
  description = "Bastion instance type."
  type        = string
  default     = "t3.medium"
}

variable "bastion_root_volume_size" {
  description = "Bastion root volume size (GiB). The volume is always encrypted (default AWS-managed EBS key)."
  type        = number
  default     = 20
}

variable "bastion_ami_id" {
  description = "Explicit AMI ID. Null = latest Ubuntu 22.04 from Canonical."
  type        = string
  default     = null
}

variable "bastion_extra_packages" {
  description = "Extra apt packages to install"
  type        = list(string)
  default     = []
}

variable "bastion_extra_policy_arns" {
  description = "Extra managed IAM policies for the bastion role."
  type        = list(string)
  default     = []
}

variable "enable_ebs_encryption_by_default" {
  description = "Turn on 'EBS encryption by default' for the whole account in this region."
  type        = bool
  default     = false
}

############################
# EKS (private endpoint only - there is no public access setting on purpose)
############################
variable "create_eks" {
  description = "Create the EKS cluster, node groups and add-ons in the existing subnets."
  type        = bool
  default     = false
}

variable "eks_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.35"
}

variable "eks_enabled_log_types" {
  description = "Control plane log types sent to CloudWatch."
  type        = list(string)
  default     = ["api", "audit", "authenticator", "controllerManager", "scheduler"]
}

variable "eks_admin_principal_arns" {
  description = "Extra IAM role/user ARNs granted cluster-admin. The Terraform caller and the bastion role are admins automatically."
  type        = list(string)
  default     = []
}

variable "eks_node_instance_types" {
  description = "Worker node instance types"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "eks_node_capacity_type" {
  description = "ON_DEMAND or SPOT."
  type        = string
  default     = "ON_DEMAND"
}

variable "eks_node_disk_size" {
  description = "Worker node disk size (GiB). Always encrypted."
  type        = number
  default     = 30
}

############################
# EKS managed node group scaling
############################

variable "eks_node_group_name" {
  description = "Name of the EKS managed node group."
  type        = string
  default     = "eks-node-group"
}

variable "eks_node_min_size" {
  description = "Minimum number of EKS worker nodes."
  type        = number
  default     = 1

  validation {
    condition     = var.eks_node_min_size >= 1
    error_message = "eks_node_min_size must be at least 1."
  }
}

variable "eks_node_desired_size" {
  description = "Initial desired number of EKS worker nodes."
  type        = number
  default     = 1

  validation {
    condition     = var.eks_node_desired_size >= var.eks_node_min_size
    error_message = "Desired size must be greater than or equal to minimum size."
  }
}

variable "eks_node_max_size" {
  description = "Maximum number of EKS worker nodes."
  type        = number
  default     = 3

  validation {
    condition     = var.eks_node_max_size >= var.eks_node_desired_size
    error_message = "Maximum size must be greater than or equal to desired size."
  }
}

variable "eks_addons" {
  description = "EKS managed add-ons keyed by name. addon_version = null uses the EKS default."
  type = map(object({
    addon_version            = optional(string)
    service_account_role_arn = optional(string)
    configuration_values     = optional(string)
  }))
  default = {
    "vpc-cni"                = {}
    "coredns"                = {}
    "kube-proxy"             = {}
    "aws-ebs-csi-driver"     = {}
    "eks-pod-identity-agent" = {}
    "metrics-server"         = {}
  }
}

variable "platform_codebuild_security_group_id" {
  description = "Security group ID attached to the EKS platform CodeBuild project."
  type        = string
}

variable "platform_codebuild_role_arn" {
  description = "IAM role ARN used by the EKS platform CodeBuild project."
  type        = string
}


variable "nlb_subnet_mappings" {
  description = "Hyderabad public subnets and EIP allocations for NLB."
  type = list(object({
    subnet_id     = string
    allocation_id = string
  }))
}

############################################
# Fluent Bit S3 archival
############################################

variable "fluent_bit_s3_bucket_name" {
  description = "Existing S3 bucket for Fluent Bit Kubernetes log archival."
  type        = string
  default     = "ndia5-dr-opensearch-logs-backup"
}

variable "fluent_bit_s3_prefix" {
  description = "S3 prefix allowed for Fluent Bit log uploads."
  type        = string
  default     = "eks-logs/*"
}

############################################
# Application Service Account Configurations
############################################
variable "application_irsa_roles" {
  description = "Application service accounts and their IAM permissions."

  type = map(object({
    namespace       = string
    service_account = string
    policy_arns     = optional(list(string), [])
    inline_policy   = optional(string)
  }))

  default = {}
}


############################
# OpenSearch
############################

# variable "opensearch_subnet_id" {
#   description = "Existing private subnet used by the single-AZ DR OpenSearch domain."
#   type        = string

#   validation {
#     condition     = startswith(var.opensearch_subnet_id, "subnet-")
#     error_message = "opensearch_subnet_id must be a valid subnet ID."
#   }
# }

# variable "opensearch_master_user_name" {
#   description = "Internal master username for DR OpenSearch."
#   type        = string
#   default     = "ndia5admin"
# }

# variable "opensearch_master_user_password" {
#   description = "Internal master password. Supply through a secure TF_VAR environment variable."
#   type        = string
#   sensitive   = true
# }

# variable "opensearch_snapshot_bucket_name" {
#   description = "Existing S3 bucket for DR OpenSearch snapshots."
#   type        = string
#   default     = "ndia5-dr-opensearch-logs-backup"
# }

############################################
# Amazon ElastiCache Serverless - Valkey
############################################

variable "valkey_name" {
  description = "Valkey Serverless cache name"
  type        = string
  default     = "ndia5-dr-valkey"
}

variable "valkey_engine_version" {
  description = "Valkey major engine version"
  type        = string
  default     = "9"
}

variable "valkey_user_name" {
  description = "Valkey ACL username; must match Secrets Manager"
  type        = string
  default     = "ndia5-dr-admin"
}

variable "valkey_user_group_id" {
  description = "Valkey application user group"
  type        = string
  default     = "ndia5-dr-valkey-app-users"
}

variable "valkey_access_string" {
  description = "Valkey backend ACL permissions"
  type        = string

  default = "on ~* resetchannels &* -@all +@read +@write +@connection +@keyspace -@admin -@dangerous +subscribe +psubscribe +unsubscribe +punsubscribe +publish +ssubscribe +sunsubscribe +spublish"
}

variable "valkey_user_password_version" {
  description = "Increment when Valkey password changes"
  type        = number
  default     = 1
}

variable "valkey_max_storage_gb" {
  description = "Maximum Serverless storage in GB"
  type        = number
  default     = 10
}

variable "valkey_max_ecpu_per_second" {
  description = "Maximum Serverless ECPU per second"
  type        = number
  default     = 5000
}

variable "valkey_snapshot_retention_days" {
  description = "Snapshot retention period"
  type        = number
  default     = 7
}

variable "valkey_daily_snapshot_time" {
  description = "Daily snapshot time UTC"
  type        = string
  default     = "01:00"
}
