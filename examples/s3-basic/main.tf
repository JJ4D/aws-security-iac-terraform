terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

module "secure_bucket" {
  source = "../../modules/s3-secure-bucket"

  bucket_name                        = var.bucket_name
  enable_access_logging              = false
  noncurrent_version_expiration_days = 60
  tags                               = var.tags
}

output "bucket_name" {
  description = "Provisioned secure bucket name."
  value       = module.secure_bucket.bucket_name
}

output "read_only_policy" {
  description = "Sample read-only policy JSON."
  value       = module.secure_bucket.read_only_policy
}

