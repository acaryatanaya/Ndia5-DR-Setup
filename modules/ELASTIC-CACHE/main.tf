
############################################
# Valkey Serverless Security Group
############################################

resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Private access to Ndia5 DR Valkey"
  vpc_id      = var.vpc_id

  tags = merge(var.tags, {
    Name = "${var.name}-sg"
  })
}


############################################
# EKS and Bastion Access
# 6379 = Primary endpoint
# 6380 = Read-optimized endpoint
############################################

resource "aws_vpc_security_group_ingress_rule" "clients" {
  for_each = {
    for pair in setproduct(
      keys(var.allowed_security_group_ids),
      [6379, 6380]
    ) :
    "${pair[0]}-${pair[1]}" => {
      source_sg_id = var.allowed_security_group_ids[pair[0]]
      port         = pair[1]
    }
  }

  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = each.value.source_sg_id

  ip_protocol = "tcp"
  from_port   = each.value.port
  to_port     = each.value.port

  description = "Valkey access from approved client"
}


############################################
# Security Group Egress
############################################

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}


############################################
# Valkey ACL User
############################################

resource "aws_elasticache_user" "backend" {
  user_id   = var.user_name
  user_name = var.user_name

  engine = "valkey"

  access_string = var.access_string

  # Password retrieved from Secrets Manager
  # Write-only argument

  passwords_wo         = var.user_password
  passwords_wo_version = var.user_password_version

  tags = var.tags
}


############################################
# Valkey User Group
############################################

resource "aws_elasticache_user_group" "this" {
  engine        = "valkey"
  user_group_id = var.user_group_id

  user_ids = [
    aws_elasticache_user.backend.user_id
  ]

  tags = var.tags
}


############################################
# Valkey Serverless Cache
############################################

resource "aws_elasticache_serverless_cache" "this" {

  name        = var.name
  description = "Ndia5 DR Serverless Valkey Cache"

  engine               = "valkey"
  major_engine_version = var.engine_version

  # Reuse existing RDS subnets
  subnet_ids = var.subnet_ids

  # Private network access
  security_group_ids = [
    aws_security_group.this.id
  ]

  # ACL authentication
  user_group_id = aws_elasticache_user_group.this.user_group_id

  # Serverless capacity limits
  cache_usage_limits {
    data_storage {
      maximum = var.max_storage_gb
      unit    = "GB"
    }

    ecpu_per_second {
      maximum = var.max_ecpu_per_second
    }
  }

  # Backup configuration
  snapshot_retention_limit = var.snapshot_retention_days
  daily_snapshot_time      = var.daily_snapshot_time

  # Omit kms_key_id to use AWS-owned KMS key.

  tags = merge(var.tags, {
    Name = var.name
  })
}
