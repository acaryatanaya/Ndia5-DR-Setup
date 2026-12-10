# ############################
# # OpenSearch security group
# ############################

# resource "aws_security_group" "this" {
#   name_prefix = "${var.domain_name}-"
#   description = "Private access to ${var.domain_name}"
#   vpc_id      = var.vpc_id

#   tags = merge(var.tags, {
#     Name = "${var.domain_name}-sg"
#   })

#   lifecycle {
#     create_before_destroy = true
#   }
# }

# resource "aws_vpc_security_group_ingress_rule" "https" {
#   for_each = var.allowed_security_group_ids

#   security_group_id            = aws_security_group.this.id
#   referenced_security_group_id = each.value

#   ip_protocol = "tcp"
#   from_port   = 443
#   to_port     = 443

#   description = "HTTPS access from approved security group"
# }

# resource "aws_vpc_security_group_egress_rule" "all" {
#   security_group_id = aws_security_group.this.id
#   cidr_ipv4         = "0.0.0.0/0"
#   ip_protocol       = "-1"

#   description = "Outbound traffic"
# }

# ############################
# # OpenSearch domain
# ############################

# data "aws_region" "current" {}

# resource "aws_opensearch_domain" "this" {
#   domain_name    = var.domain_name
#   engine_version = var.engine_version

#   cluster_config {
#     instance_type          = var.instance_type
#     instance_count         = var.instance_count
#     dedicated_master_enabled = false
#     zone_awareness_enabled = false
#     warm_enabled           = false
#   }

#   ebs_options {
#     ebs_enabled = true
#     volume_type = var.volume_type
#     volume_size = var.volume_size
#     iops        = var.volume_iops
#     throughput  = var.volume_throughput
#   }

#   vpc_options {
#     subnet_ids         = [var.subnet_id]
#     security_group_ids = [aws_security_group.this.id]
#   }

#   encrypt_at_rest {
#     enabled = true
#     # kms_key_id intentionally omitted:
#     # OpenSearch uses the AWS-managed service key.
#   }

#   node_to_node_encryption {
#     enabled = true
#   }

#   domain_endpoint_options {
#     enforce_https       = true
#     tls_security_policy = "Policy-Min-TLS-1-2-2019-07"
#   }

#   advanced_security_options {
#     enabled                        = true
#     internal_user_database_enabled = true

#     master_user_options {
#       master_user_name     = var.master_user_name
#       master_user_password = var.master_user_password
#     }
#   }

#   # Match the UAT access policy as requested.
#   # The VPC security group still restricts network reachability.
#   access_policies = jsonencode({
#     Version = "2012-10-17"
#     Statement = [
#       {
#         Effect = "Allow"
#         Principal = {
#           AWS = "*"
#         }
#         Action = "es:ESHttp*"
#         Resource = "arn:aws:es:${data.aws_region.current.name}:${
#           data.aws_caller_identity.current.account_id
#         }:domain/${var.domain_name}/*"
#       }
#     ]
#   })

#   # Match UAT automated snapshot start hour.
#   snapshot_options {
#     automated_snapshot_start_hour = 0
#   }

#   advanced_options = {
#     "rest.action.multi.allow_explicit_index" = "true"
#     "indices.fielddata.cache.size"           = "20"
#     "indices.query.bool.max_clause_count"    = "1024"
#   }

#   tags = merge(var.tags, {
#     Name = var.domain_name
#   })

#   depends_on = [
#     aws_vpc_security_group_ingress_rule.https
#   ]

#   lifecycle {
#     prevent_destroy = false
#   }
# }

# data "aws_caller_identity" "current" {}
