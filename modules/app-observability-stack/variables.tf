variable "trail_name" {
  description = "Name of the CloudTrail trail."
  type        = string
}

variable "is_organization_trail" {
  description = "Whether to create an organization-wide trail."
  type        = bool
  default     = false
}

variable "create_log_bucket" {
  description = "Create an S3 bucket for CloudTrail logs when true."
  type        = bool
  default     = true
}

variable "log_bucket_name" {
  description = "Name of the S3 bucket for CloudTrail logs. Required if create_log_bucket is false."
  type        = string
  default     = null

  validation {
    condition     = var.create_log_bucket || var.log_bucket_name != null
    error_message = "log_bucket_name must be provided when create_log_bucket is false."
  }
}

variable "log_bucket_kms_key_arn" {
  description = "Optional KMS key ARN used to encrypt CloudTrail log objects."
  type        = string
  default     = null
}

variable "cloudwatch_retention_days" {
  description = "Retention period for CloudWatch logs emitted by CloudTrail."
  type        = number
  default     = 365
}

variable "enable_insight_selectors" {
  description = "Enable CloudTrail Insights for API call rate and error anomalies."
  type        = bool
  default     = true
}

variable "sns_topic_name" {
  description = "Optional name of an SNS topic for CloudTrail notifications. Leave null to skip."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags applied to created resources."
  type        = map(string)
  default     = {}
}

