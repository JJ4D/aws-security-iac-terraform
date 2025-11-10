# Secure AWS Terraform Modules

Reusable Terraform modules that provision security-focused AWS building blocks.

## Modules
- `modules/s3-secure-bucket`: S3 bucket with default encryption, TLS-only access policy, versioning, optional access logging, and least-privilege IAM policy documents.
- `modules/network-baseline`: Opinionated VPC with public/private subnets across AZs, optional single or multi NAT gateways, tiered security groups, and CloudWatch flow logs.
- `modules/app-observability-stack`: Organization-ready CloudTrail trail streaming to encrypted S3 and CloudWatch Logs with optional SNS alerts.

## Examples
- `examples/s3-basic`: Provisions a hardened bucket and outputs ready-to-use IAM policies.
- `examples/network-two-tier`: Builds a two-tier network foundation with security group outputs for downstream workloads.
- `examples/app-with-trail`: Combines all modules to showcase workload storage + observability defaults.

## Getting Started
1. Install Terraform `>= 1.5` and configure AWS credentials (e.g., `AWS_PROFILE`, `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY`).
2. `cd` into any example directory. Examples include committed `.terraform.lock.hcl` files so provider versions stay consistent.
3. Export or supply required variables (e.g., unique bucket names), then run:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```
4. Replace placeholder values (unique bucket names, existing log archive buckets, etc.) before applying.

## Security Defaults
- Default encryption for all storage with optional customer-managed KMS keys.
- TLS-enforced S3 access and lifecycle retention for noncurrent versions.
- Private subnets by default with controlled ingress paths and flow logging.
- Multi-region CloudTrail with log file validation and Insights.

## Next Steps
- Run `terraform fmt -recursive` and `terraform validate` locally whenever Terraform files change.
- Extend the examples with workload-specific resources (EC2, ECS, Lambda) referencing the exported security groups and policies.

