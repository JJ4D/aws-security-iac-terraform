locals {
  log_bucket_name = var.create_log_bucket ? coalesce(var.log_bucket_name, "${var.trail_name}-trail-logs") : var.log_bucket_name
}

resource "aws_s3_bucket" "trail_logs" {
  count = var.create_log_bucket ? 1 : 0

  bucket = local.log_bucket_name

  force_destroy = false

  tags = merge(
    {
      Name      = "${var.trail_name}-trail-logs"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_s3_bucket_versioning" "trail_logs" {
  count = var.create_log_bucket ? 1 : 0

  bucket = aws_s3_bucket.trail_logs[0].id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "trail_logs" {
  count = var.create_log_bucket ? 1 : 0

  bucket = aws_s3_bucket.trail_logs[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.log_bucket_kms_key_arn != null ? "aws:kms" : "AES256"
      kms_master_key_id = var.log_bucket_kms_key_arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "trail_logs" {
  count = var.create_log_bucket ? 1 : 0

  bucket                  = aws_s3_bucket.trail_logs[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}
data "aws_region" "current" {}

data "aws_iam_policy_document" "trail_bucket" {
  statement {
    sid     = "AWSCloudTrailAclCheck"
    effect  = "Allow"
    actions = ["s3:GetBucketAcl"]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.${data.aws_partition.current.dns_suffix}"]
    }

    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::${local.log_bucket_name}"
    ]
  }

  statement {
    sid     = "AWSCloudTrailWrite"
    effect  = "Allow"
    actions = ["s3:PutObject"]

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.${data.aws_partition.current.dns_suffix}"]
    }

    resources = [
      "arn:${data.aws_partition.current.partition}:s3:::${local.log_bucket_name}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-acl"
      values   = ["bucket-owner-full-control"]
    }

    condition {
      test     = "StringLike"
      variable = "s3:x-amz-server-side-encryption"
      values   = [var.log_bucket_kms_key_arn != null ? "aws:kms" : "AES256"]
    }
  }
}

resource "aws_s3_bucket_policy" "trail_logs" {
  count = var.create_log_bucket ? 1 : 0

  bucket = aws_s3_bucket.trail_logs[0].id
  policy = data.aws_iam_policy_document.trail_bucket.json
}

resource "aws_cloudwatch_log_group" "trail" {
  name              = "/aws/cloudtrail/${var.trail_name}"
  retention_in_days = var.cloudwatch_retention_days

  tags = merge(
    {
      Name      = "${var.trail_name}-trail-logs"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

data "aws_iam_policy_document" "trail_cw_assume" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["cloudtrail.${data.aws_partition.current.dns_suffix}"]
    }

    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "trail_cloudwatch" {
  name               = "${var.trail_name}-trail-cw-role"
  assume_role_policy = data.aws_iam_policy_document.trail_cw_assume.json

  tags = merge(
    {
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

data "aws_iam_policy_document" "trail_cw" {
  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]
    resources = ["${aws_cloudwatch_log_group.trail.arn}:*"]
  }
}

resource "aws_iam_role_policy" "trail_cw" {
  name   = "${var.trail_name}-trail-cw-policy"
  role   = aws_iam_role.trail_cloudwatch.id
  policy = data.aws_iam_policy_document.trail_cw.json
}

resource "aws_sns_topic" "trail" {
  count = var.sns_topic_name != null ? 1 : 0

  name = var.sns_topic_name

  tags = merge(
    {
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_cloudtrail" "this" {
  name                          = var.trail_name
  s3_bucket_name                = var.create_log_bucket ? aws_s3_bucket.trail_logs[0].bucket : local.log_bucket_name
  enable_log_file_validation    = true
  include_global_service_events = true
  is_multi_region_trail         = true
  is_organization_trail         = var.is_organization_trail
  cloud_watch_logs_group_arn    = aws_cloudwatch_log_group.trail.arn
  cloud_watch_logs_role_arn     = aws_iam_role.trail_cloudwatch.arn
  sns_topic_name                = var.sns_topic_name != null ? aws_sns_topic.trail[0].name : null

  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  dynamic "insight_selector" {
    for_each = var.enable_insight_selectors ? [1] : []
    content {
      insight_type = "ApiErrorRateInsight"
    }
  }

  dynamic "insight_selector" {
    for_each = var.enable_insight_selectors ? [1] : []
    content {
      insight_type = "ApiCallRateInsight"
    }
  }
}

