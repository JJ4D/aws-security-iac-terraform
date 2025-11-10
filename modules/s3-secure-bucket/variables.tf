variable "bucket_name" {
  description = "Name of the S3 bucket to create. Must be globally unique."
  type        = string
}

variable "enable_versioning" {
  description = "Whether to enable object versioning."
  type        = bool
  default     = true
}

variable "force_destroy" {
  description = "Whether to force destroy the bucket even if it contains objects."
  type        = bool
  default     = false
}

variable "block_public_access" {
  description = "Whether to block all forms of public access."
  type        = bool
  default     = true
}

variable "enable_access_logging" {
  description = "Enable S3 server access logging."
  type        = bool
  default     = false
}

variable "log_bucket_name" {
  description = "Target bucket for access logs. Required when access logging is enabled."
  type        = string
  default     = null

  validation {
    condition     = var.enable_access_logging ? var.log_bucket_name != null : true
    error_message = "log_bucket_name must be provided when enable_access_logging is true."
  }
}

variable "log_object_prefix" {
  description = "Prefix for access log objects."
  type        = string
  default     = "logs/"
}

variable "kms_key_arn" {
  description = "Optional KMS key ARN used for bucket encryption."
  type        = string
  default     = null
}

variable "noncurrent_version_expiration_days" {
  description = "Number of days before noncurrent object versions expire."
  type        = number
  default     = 90
}

variable "tags" {
  description = "Optional tags to apply to all created resources."
  type        = map(string)
  default     = {}
}

