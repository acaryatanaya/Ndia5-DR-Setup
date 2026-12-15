############################
# Existing resources (looked up)
############################
output "vpc_id" {
  description = "Existing VPC ID."
  value       = data.aws_vpc.this.id
}

output "subnet_azs" {
  description = "Availability zone of every existing subnet in use."
  value       = local.subnet_azs
}

output "security_groups_created" {
  description = "Security groups created by the modules."
  value = {
    bastion     = module.ec2.security_group_id
    eks_cluster = try(module.eks_cluster[0].cluster_additional_security_group_id, null)
    eks_nodes   = try(module.eks_cluster[0].node_security_group_id, null)
  }
}

output "rds_replica_endpoint" {
  description = "RDS replica endpoint (null if rds_replica_identifier is not set)."
  value       = local.rds_address
}

output "rds_replica_port" {
  description = "RDS replica port."
  value       = local.rds_port
}

output "ecr_repository_urls" {
  description = "ECR repository URLs in this region."
  value       = local.ecr_repository_urls
}

############################
# Bastion (private: no public IP)
############################
output "bastion_instance_id" {
  description = "Bastion instance ID."
  value       = module.ec2.instance_ids[0]
}

output "bastion_private_ip" {
  description = "Bastion private IP (reachable only from inside the VPC / VPN / peering, or through SSM)."
  value       = module.ec2.private_ips[0]
}

output "bastion_ssm_command" {
  description = "No VPN? Open a shell through SSM Session Manager (needs NAT or SSM VPC endpoints)."
  value       = "aws ssm start-session --region ${var.region} --target ${module.ec2.instance_ids[0]}"
}

output "bastion_role_arn" {
  description = "IAM role of the bastion."
  value       = module.ec2.role_arn
}

output "bastion_bootstrap_log" {
  description = "Where to look if a tool is missing after first boot."
  value       = "sudo tail -n 100 /var/log/bastion-bootstrap.log   (on the bastion)"
}

############################
# EKS (private endpoint: kubectl only works from inside the VPC, e.g. the bastion)
############################
output "eks_cluster_name" {
  description = "EKS cluster name."
  value       = try(module.eks_cluster[0].cluster_name, null)
}

output "eks_cluster_endpoint" {
  description = "EKS API endpoint (resolves to private IPs inside the VPC only)."
  value       = try(module.eks_cluster[0].cluster_endpoint, null)
}

output "eks_node_group_names" {
  description = "EKS node names (eks-node-1, eks-node-2, ...)."
  value       = try(module.eks_cluster[0].node_group_names, null)
}

output "eks_kubeconfig_command" {
  description = "EKS kubeconfig command. Automatically configured during bastion bootstrap."
  value = var.create_eks ? (
    "aws eks update-kubeconfig --region ${var.region} --name ${module.eks_cluster[0].cluster_name}"
  ) : null
}


############################################
# EKS Platform Integration Contract
############################################

output "eks_cluster_arn" {
  description = "EKS cluster ARN."
  value       = try(module.eks_cluster[0].cluster_arn, null)
}

output "eks_cluster_version" {
  description = "Kubernetes version of the EKS cluster."
  value       = try(module.eks_cluster[0].cluster_version, null)
}

output "eks_cluster_ca_data" {
  description = "Base64 encoded EKS cluster certificate authority data."
  value       = try(module.eks_cluster[0].cluster_certificate_authority_data, null)
}

output "eks_oidc_provider_arn" {
  description = "IAM OIDC provider ARN used for IRSA."
  value       = try(module.eks_cluster[0].oidc_provider_arn, null)
}

output "eks_oidc_provider_url" {
  description = "OIDC issuer URL without https://."
  value       = try(module.eks_cluster[0].oidc_provider_url, null)
}

output "eks_node_group_arns" {
  description = "EKS managed node group ARNs."
  value       = try(module.eks_cluster[0].node_group_arns, [])
}

output "eks_node_role_arn" {
  description = "IAM role ARN associated with EKS worker nodes."
  value       = try(module.eks_cluster[0].node_role_arn, null)
}

############################################
# Platform Metadata
############################################

output "aws_region" {
  description = "AWS region where infrastructure is deployed."
  value       = var.region
}

output "project_name" {
  description = "Infrastructure project name."
  value       = var.project
}

output "deployment_environment" {
  description = "Infrastructure deployment environment."
  value       = var.environment
}

#Application Service Account
output "application_irsa_role_arns" {
  description = "IAM role ARNs for application service accounts."

  value = try(
    module.eks_cluster[0].application_irsa_role_arns,
    {}
  )
}

# ############################
# # OpenSearch DR
# ############################

# output "opensearch_domain_name" {
#   description = "DR OpenSearch domain name."
#   value       = module.opensearch.domain_id
# }

# output "opensearch_domain_endpoint" {
#   description = "Private DR OpenSearch endpoint."
#   value       = module.opensearch.domain_endpoint
# }

# output "opensearch_dashboard_endpoint" {
#   description = "DR OpenSearch Dashboards URL."
#   value       = module.opensearch.dashboard_endpoint
# }

# output "opensearch_security_group_id" {
#   description = "DR OpenSearch security group."
#   value       = module.opensearch.security_group_id
# }

# output "opensearch_snapshot_role_arn" {
#   description = "IAM role for DR OpenSearch S3 snapshots."
#   value       = module.opensearch.snapshot_role_arn
# }

############################################
# Valkey Serverless Outputs
############################################

output "valkey_cache_name" {
  value = module.elastic_cache.cache_name
}

output "valkey_cache_arn" {
  value = module.elastic_cache.cache_arn
}

output "valkey_primary_endpoint" {
  value = module.elastic_cache.primary_endpoint
}

output "valkey_primary_port" {
  value = module.elastic_cache.primary_port
}

output "valkey_reader_endpoint" {
  value = module.elastic_cache.reader_endpoint
}

output "valkey_reader_port" {
  value = module.elastic_cache.reader_port
}

output "valkey_security_group_id" {
  value = module.elastic_cache.security_group_id
}

output "valkey_user_group_id" {
  value = module.elastic_cache.user_group_id
}
