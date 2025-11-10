locals {
  subnet_keys = [
    for idx in range(length(var.availability_zones)) : format("%02d", idx)
  ]

  public_subnets = {
    for idx in range(length(var.availability_zones)) :
    local.subnet_keys[idx] => {
      cidr = var.public_subnet_cidrs[idx]
      az   = var.availability_zones[idx]
    }
  }

  private_subnets = {
    for idx in range(length(var.availability_zones)) :
    local.subnet_keys[idx] => {
      cidr = var.private_subnet_cidrs[idx]
      az   = var.availability_zones[idx]
    }
  }

  nat_gateway_config = var.enable_nat_gateway ? (
    var.single_nat_gateway ?
    { "primary" = local.public_subnets[local.subnet_keys[0]] } :
    local.public_subnets
  ) : {}
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = merge(
    {
      Name      = "${var.name}-vpc"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(
    {
      Name      = "${var.name}-igw"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_subnet" "public" {
  for_each = local.public_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = each.value.az
  map_public_ip_on_launch = true

  tags = merge(
    {
      Name      = "${var.name}-public-${each.key}"
      Tier      = "public"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_subnet" "private" {
  for_each = local.private_subnets

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  tags = merge(
    {
      Name      = "${var.name}-private-${each.key}"
      Tier      = "private"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_eip" "nat" {
  for_each = local.nat_gateway_config

  domain = "vpc"

  tags = merge(
    {
      Name      = "${var.name}-nat-eip-${each.key}"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_nat_gateway" "this" {
  for_each = local.nat_gateway_config

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = aws_subnet.public[var.single_nat_gateway ? local.subnet_keys[0] : each.key].id

  tags = merge(
    {
      Name      = "${var.name}-nat-${each.key}"
      ManagedBy = "terraform"
    },
    var.tags,
  )

  depends_on = [aws_internet_gateway.this]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = merge(
    {
      Name      = "${var.name}-public-rt"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  for_each = aws_subnet.private

  vpc_id = aws_vpc.this.id

  tags = merge(
    {
      Name      = "${var.name}-private-rt-${each.key}"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_route" "private_nat" {
  for_each = var.enable_nat_gateway ? aws_route_table.private : {}

  route_table_id         = each.value.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id = var.enable_nat_gateway ? (
    var.single_nat_gateway
    ? values(aws_nat_gateway.this)[0].id
    : aws_nat_gateway.this[each.key].id
  ) : null
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}

resource "aws_security_group" "alb" {
  name        = "${var.name}-alb-sg"
  description = "Allow inbound HTTP/S traffic to the load balancer."
  vpc_id      = aws_vpc.this.id

  ingress {
    description = "Allow HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = var.alb_ingress_cidrs
  }

  ingress {
    description = "Allow HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.alb_ingress_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    {
      Name      = "${var.name}-alb-sg"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_security_group" "app" {
  name        = "${var.name}-app-sg"
  description = "Allow traffic from the load balancer to the application."
  vpc_id      = aws_vpc.this.id

  ingress {
    description     = "Load balancer to app"
    from_port       = var.app_port
    to_port         = var.app_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    {
      Name      = "${var.name}-app-sg"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_security_group" "db" {
  name        = "${var.name}-db-sg"
  description = "Allow database traffic from the application tier."
  vpc_id      = aws_vpc.this.id

  ingress {
    description     = "App to DB"
    from_port       = var.db_port
    to_port         = var.db_port
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    {
      Name      = "${var.name}-db-sg"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_cloudwatch_log_group" "flow" {
  count             = var.enable_flow_logs ? 1 : 0
  name              = "/aws/vpc/${var.name}-flow"
  retention_in_days = 90

  tags = merge(
    {
      Name      = "${var.name}-flow-logs"
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

resource "aws_iam_role" "flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  name               = "${var.name}-flow-logs-role"
  assume_role_policy = data.aws_iam_policy_document.flow_logs_assume[0].json

  tags = merge(
    {
      ManagedBy = "terraform"
    },
    var.tags,
  )
}

data "aws_iam_policy_document" "flow_logs_assume" {
  count = var.enable_flow_logs ? 1 : 0

  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

data "aws_iam_policy_document" "flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  statement {
    effect = "Allow"
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams"
    ]
    resources = [aws_cloudwatch_log_group.flow[0].arn]
  }
}

resource "aws_iam_role_policy" "flow_logs" {
  count  = var.enable_flow_logs ? 1 : 0
  name   = "${var.name}-flow-logs-policy"
  role   = aws_iam_role.flow_logs[0].id
  policy = data.aws_iam_policy_document.flow_logs[0].json
}

resource "aws_flow_log" "this" {
  count                = var.enable_flow_logs ? 1 : 0
  log_destination      = aws_cloudwatch_log_group.flow[0].arn
  log_destination_type = "cloud-watch-logs"
  traffic_type         = "ALL"
  vpc_id               = aws_vpc.this.id
  iam_role_arn         = aws_iam_role.flow_logs[0].arn
}

