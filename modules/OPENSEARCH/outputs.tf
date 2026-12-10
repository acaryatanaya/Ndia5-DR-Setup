# output "domain_id" {
#   description = "OpenSearch domain ID."
#   value       = aws_opensearch_domain.this.domain_id
# }

# output "domain_arn" {
#   description = "OpenSearch domain ARN."
#   value       = aws_opensearch_domain.this.arn
# }

# output "domain_endpoint" {
#   description = "Private OpenSearch domain endpoint."
#   value       = aws_opensearch_domain.this.endpoint
# }

# output "dashboard_endpoint" {
#   description = "OpenSearch Dashboards endpoint."
#   value       = "https://${aws_opensearch_domain.this.endpoint}/_dashboards/"
# }

# output "security_group_id" {
#   description = "OpenSearch security group ID."
#   value       = aws_security_group.this.id
# }

# output "snapshot_role_arn" {
#   description = "IAM role ARN for OpenSearch S3 snapshots."
#   value       = aws_iam_role.snapshot.arn
# }

# output "snapshot_bucket_name" {
#   description = "Existing S3 snapshot bucket."
#   value       = var.snapshot_bucket_name
# }
