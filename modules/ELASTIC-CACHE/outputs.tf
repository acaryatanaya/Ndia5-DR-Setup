
output "cache_name" {
  value = aws_elasticache_serverless_cache.this.name
}

output "cache_arn" {
  value = aws_elasticache_serverless_cache.this.arn
}

output "primary_endpoint" {
  value = aws_elasticache_serverless_cache.this.endpoint[0].address
}

output "primary_port" {
  value = aws_elasticache_serverless_cache.this.endpoint[0].port
}

output "reader_endpoint" {
  value = aws_elasticache_serverless_cache.this.reader_endpoint[0].address
}

output "reader_port" {
  value = aws_elasticache_serverless_cache.this.reader_endpoint[0].port
}

output "security_group_id" {
  value = aws_security_group.this.id
}

output "user_group_id" {
  value = aws_elasticache_user_group.this.user_group_id
}
