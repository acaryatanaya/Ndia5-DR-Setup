# variable "domain_name" {
#   description = "OpenSearch domain name."
#   type        = string
# }

# variable "engine_version" {
#   description = "OpenSearch engine version."
#   type        = string
#   default     = "OpenSearch_3.5"
# }

# variable "instance_type" {
#   description = "OpenSearch data node instance type."
#   type        = string
#   default     = "t3.medium.search"
# }

# variable "instance_count" {
#   description = "Number of OpenSearch data nodes."
#   type        = number
#   default     = 1
# }

# variable "subnet_id" {
#   description = "Existing private subnet for the single-AZ OpenSearch domain."
#   type        = string
# }

# variable "vpc_id" {
#   description = "Existing DR VPC ID."
#   type        = string
# }

# variable "allowed_security_group_ids" {
#   description = "Security groups permitted to access OpenSearch over HTTPS."
#   type        = set(string)
# }

# variable "volume_size" {
#   description = "EBS volume size in GiB."
#   type        = number
#   default     = 100
# }

# variable "volume_type" {
#   description = "EBS volume type."
#   type        = string
#   default     = "gp3"
# }

# variable "volume_iops" {
#   description = "Provisioned EBS IOPS."
#   type        = number
#   default     = 3000
# }

# variable "volume_throughput" {
#   description = "Provisioned EBS throughput in MiB/s."
#   type        = number
#   default     = 125
# }

# variable "master_user_name" {
#   description = "OpenSearch internal master username."
#   type        = string
# }

# variable "master_user_password" {
#   description = "OpenSearch internal master password. Supply securely through TF_VAR_opensearch_master_user_password."
#   type        = string
#   sensitive   = true

#   validation {
#     condition = (
#       length(var.master_user_password) >= 8 &&
#       length(var.master_user_password) <= 128 &&
#       can(regex("[A-Z]", var.master_user_password)) &&
#       can(regex("[a-z]", var.master_user_password)) &&
#       can(regex("[0-9]", var.master_user_password)) &&
#       can(regex("[^A-Za-z0-9]", var.master_user_password))
#     )
#     error_message = "Password must be 8-128 characters and contain uppercase, lowercase, numeric and special characters."
#   }
# }

# variable "snapshot_bucket_name" {
#   description = "Existing S3 bucket used for DR OpenSearch snapshots."
#   type        = string
# }

# variable "snapshot_role_name" {
#   description = "IAM role name assumed by OpenSearch for S3 snapshots."
#   type        = string
# }

# variable "tags" {
#   description = "Tags applied to OpenSearch resources."
#   type        = map(string)
#   default     = {}
# }
