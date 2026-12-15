
variable "name" {
  description = "Valkey Serverless cache name"
  type        = string
}

variable "vpc_id" {
  description = "Existing DR VPC ID"
  type        = string
}

variable "subnet_ids" {
  description = "Existing RDS subnet IDs"
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "At least two distinct RDS subnets are required."
  }
}

variable "allowed_security_group_ids" {
  description = "Approved EKS and bastion security groups"
  type        = map(string)
}

variable "engine_version" {
  description = "Valkey major engine version"
  type        = string
  default     = "9"
}

variable "user_name" {
  description = "Valkey ACL username"
  type        = string
}

variable "user_group_id" {
  description = "Valkey ACL user group ID"
  type        = string
}

variable "user_password" {
  description = "Ephemeral password from Secrets Manager"
  type        = string
  sensitive   = true
  ephemeral   = true
}

variable "user_password_version" {
  description = "Write-only password update version"
  type        = number
  default     = 1
}

variable "access_string" {
  description = "Backend application ACL permissions"
  type        = string
}

variable "max_storage_gb" {
  description = "Maximum Serverless cache storage"
  type        = number
  default     = 10
}

variable "max_ecpu_per_second" {
  description = "Maximum Serverless ECPU per second"
  type        = number
  default     = 5000
}

variable "snapshot_retention_days" {
  description = "Snapshot retention days"
  type        = number
  default     = 7
}

variable "daily_snapshot_time" {
  description = "Daily snapshot time in UTC"
  type        = string
  default     = "01:00"
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default     = {}
}
