output "trail_arn" {
  description = "ARN of the created CloudTrail trail."
  value       = aws_cloudtrail.this.arn
}

output "log_bucket_name" {
  description = "Name of the S3 bucket receiving CloudTrail logs."
  value       = local.log_bucket_name
}

output "cloudwatch_log_group_name" {
  description = "CloudWatch log group used for CloudTrail delivery."
  value       = aws_cloudwatch_log_group.trail.name
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic used for notifications."
  value       = var.sns_topic_name != null ? aws_sns_topic.trail[0].arn : null
}

