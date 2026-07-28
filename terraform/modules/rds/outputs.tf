output "db_instance_id" {
  value = aws_db_instance.this.id
}

output "db_endpoint" {
  description = "Connection endpoint, only resolvable from inside the VPC"
  value       = aws_db_instance.this.endpoint
}

output "db_name" {
  value = aws_db_instance.this.db_name
}

output "db_port" {
  value = aws_db_instance.this.port
}
