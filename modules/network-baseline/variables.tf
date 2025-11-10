variable "name" {
  description = "Identifier used for naming VPC resources."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
}

variable "availability_zones" {
  description = "List of availability zones to use."
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "List of CIDR blocks for public subnets. Must align with availability_zones."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_cidrs) == length(var.availability_zones)
    error_message = "public_subnet_cidrs must have the same number of elements as availability_zones."
  }
}

variable "private_subnet_cidrs" {
  description = "List of CIDR blocks for private subnets. Must align with availability_zones."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_cidrs) == length(var.availability_zones)
    error_message = "private_subnet_cidrs must have the same number of elements as availability_zones."
  }
}

variable "enable_nat_gateway" {
  description = "Provision NAT gateway(s) for private subnets."
  type        = bool
  default     = true
}

variable "single_nat_gateway" {
  description = "If true, create a single NAT gateway in the first AZ; otherwise, one per AZ."
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "Enable VPC flow logs."
  type        = bool
  default     = true
}

variable "alb_ingress_cidrs" {
  description = "CIDR blocks allowed to reach the load balancer security group."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "app_port" {
  description = "Application port exposed by the app security group."
  type        = number
  default     = 8080
}

variable "db_port" {
  description = "Database port exposed by the database security group."
  type        = number
  default     = 5432
}

variable "tags" {
  description = "Tags applied to created resources."
  type        = map(string)
  default     = {}
}

