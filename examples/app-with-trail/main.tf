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

module "network" {
  source = "../../modules/network-baseline"

  name                 = var.name
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  enable_nat_gateway   = true
  single_nat_gateway   = true
  tags                 = var.tags
}

module "app_bucket" {
  source = "../../modules/s3-secure-bucket"

  bucket_name                        = var.app_bucket_name
  enable_access_logging              = true
  log_bucket_name                    = var.log_archive_bucket_name
  noncurrent_version_expiration_days = 30
  tags                               = var.tags
}

module "cloudtrail" {
  source = "../../modules/app-observability-stack"

  trail_name                = "${var.name}-trail"
  create_log_bucket         = true
  sns_topic_name            = "${var.name}-trail-alerts"
  enable_insight_selectors  = true
  cloudwatch_retention_days = 180
  tags                      = var.tags
}

output "network" {
  description = "Key network outputs for workload placement."
  value = {
    vpc_id             = module.network.vpc_id
    private_subnet_ids = module.network.private_subnet_ids
    security_groups = {
      app = module.network.app_security_group_id
      db  = module.network.db_security_group_id
    }
  }
}

output "observability" {
  description = "CloudTrail delivery resources."
  value = {
    trail_arn            = module.cloudtrail.trail_arn
    log_bucket_name      = module.cloudtrail.log_bucket_name
    cloudwatch_log_group = module.cloudtrail.cloudwatch_log_group_name
    sns_topic_arn        = module.cloudtrail.sns_topic_arn
  }
}

