output "bucket_id" {
  description = "ID of the S3 bucket."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "ARN of the S3 bucket."
  value       = aws_s3_bucket.this.arn
}

output "bucket_name" {
  description = "Name of the S3 bucket."
  value       = aws_s3_bucket.this.bucket
}

output "read_only_policy" {
  description = "IAM policy document granting read-only access to the bucket."
  value       = data.aws_iam_policy_document.read_only.json
}

output "write_only_policy" {
  description = "IAM policy document granting write-only access to the bucket."
  value       = data.aws_iam_policy_document.write_only.json
}

