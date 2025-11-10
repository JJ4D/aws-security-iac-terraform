output "vpc_id" {
  description = "ID of the created VPC."
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets."
  value       = [for subnet in aws_subnet.public : subnet.id]
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = [for subnet in aws_subnet.private : subnet.id]
}

output "alb_security_group_id" {
  description = "Security group ID for the load balancer tier."
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "Security group ID for the application tier."
  value       = aws_security_group.app.id
}

output "db_security_group_id" {
  description = "Security group ID for the database tier."
  value       = aws_security_group.db.id
}

output "nat_gateway_ids" {
  description = "IDs of created NAT gateways."
  value       = [for nat in aws_nat_gateway.this : nat.id]
}

output "flow_logs_log_group_arn" {
  description = "ARN of the CloudWatch log group used for VPC flow logs."
  value       = var.enable_flow_logs ? aws_cloudwatch_log_group.flow[0].arn : null
}

