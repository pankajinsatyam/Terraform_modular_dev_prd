# ---------------------------------------------------------------------------
# VPC module: one VPC with public + private subnets across 2-3 AZs.
# Public subnets  -> internet-facing load balancers, NAT gateway
# Private subnets -> EKS worker nodes and anything that must not be public
# ---------------------------------------------------------------------------

# Look up the AZs available in the current region
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  # Pick the first N AZs
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)

  # Tags every resource gets, so ownership and origin are always clear
  common_tags = merge(var.tags, {
    module = "terraform-modules/vpc"
  })

  # Subnet tags that tell EKS where to put public / internal load balancers
  public_subnet_eks_tags  = var.eks_cluster_name == null ? {} : { "kubernetes.io/role/elb" = "1", "kubernetes.io/cluster/${var.eks_cluster_name}" = "shared" }
  private_subnet_eks_tags = var.eks_cluster_name == null ? {} : { "kubernetes.io/role/internal-elb" = "1", "kubernetes.io/cluster/${var.eks_cluster_name}" = "shared" }

  # Number of NAT gateways: 0, 1 (shared) or one per AZ
  nat_count = var.enable_nat_gateway ? (var.single_nat_gateway ? 1 : var.az_count) : 0
}

# The VPC itself, with DNS turned on (EKS needs it)
resource "aws_vpc" "this" {
  cidr_block           = var.cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, { Name = "${var.name}-vpc" })
}

# Secure default: the VPC's default security group allows NOTHING.
# Teams must create their own, named, security groups.
resource "aws_default_security_group" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.common_tags, { Name = "${var.name}-default-sg-locked" })
}

# Public subnets: 10.x.0.0/24, 10.x.1.0/24, ...
# Secure default: map_public_ip_on_launch = false, so nothing gets a public IP by accident
resource "aws_subnet" "public" {
  count = var.az_count

  vpc_id                  = aws_vpc.this.id
  cidr_block              = cidrsubnet(var.cidr, 8, count.index)
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = false

  tags = merge(local.common_tags, local.public_subnet_eks_tags, {
    Name = "${var.name}-public-${local.azs[count.index]}"
    tier = "public"
  })
}

# Private subnets: 10.x.10.0/24, 10.x.11.0/24, ...
resource "aws_subnet" "private" {
  count = var.az_count

  vpc_id            = aws_vpc.this.id
  cidr_block        = cidrsubnet(var.cidr, 8, count.index + 10)
  availability_zone = local.azs[count.index]

  tags = merge(local.common_tags, local.private_subnet_eks_tags, {
    Name = "${var.name}-private-${local.azs[count.index]}"
    tier = "private"
  })
}

# Internet gateway: the VPC's door to the internet (used by public subnets)
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.common_tags, { Name = "${var.name}-igw" })
}

# Public route table: send internet traffic to the internet gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.common_tags, { Name = "${var.name}-public-rt" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

# Attach every public subnet to the public route table
resource "aws_route_table_association" "public" {
  count          = var.az_count
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Static public IP(s) for the NAT gateway(s)
resource "aws_eip" "nat" {
  count  = local.nat_count
  domain = "vpc"
  tags   = merge(local.common_tags, { Name = "${var.name}-nat-eip-${count.index}" })
}

# NAT gateway(s): let private subnets reach out to the internet, but not be reached
resource "aws_nat_gateway" "this" {
  count = local.nat_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id
  tags          = merge(local.common_tags, { Name = "${var.name}-nat-${count.index}" })

  depends_on = [aws_internet_gateway.this]
}

# One private route table per AZ (so per-AZ NAT works when single_nat_gateway = false)
resource "aws_route_table" "private" {
  count  = var.az_count
  vpc_id = aws_vpc.this.id
  tags   = merge(local.common_tags, { Name = "${var.name}-private-rt-${local.azs[count.index]}" })
}

# Private subnets send internet traffic to the NAT (shared NAT index 0, or their own AZ's NAT)
resource "aws_route" "private_nat" {
  count = local.nat_count > 0 ? var.az_count : 0

  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[var.single_nat_gateway ? 0 : count.index].id
}

# Attach every private subnet to its AZ's private route table
resource "aws_route_table_association" "private" {
  count          = var.az_count
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

# ---------------- Flow logs (secure default) ----------------

# Log group that stores the flow logs
resource "aws_cloudwatch_log_group" "flow_logs" {
  count             = var.enable_flow_logs ? 1 : 0
  name              = "/vpc/${var.name}/flow-logs"
  retention_in_days = var.flow_log_retention_days
  tags              = local.common_tags
}

# IAM role that lets the VPC Flow Logs service write into CloudWatch
resource "aws_iam_role" "flow_logs" {
  count = var.enable_flow_logs ? 1 : 0
  name  = "${var.name}-vpc-flow-logs"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "vpc-flow-logs.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = local.common_tags
}

# Least-privilege permissions: write logs to THIS log group only
resource "aws_iam_role_policy" "flow_logs" {
  count = var.enable_flow_logs ? 1 : 0
  name  = "write-flow-logs"
  role  = aws_iam_role.flow_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogStreams"]
      Resource = "${aws_cloudwatch_log_group.flow_logs[0].arn}:*"
    }]
  })
}

# Turn on flow logs for the whole VPC
resource "aws_flow_log" "this" {
  count = var.enable_flow_logs ? 1 : 0

  vpc_id          = aws_vpc.this.id
  traffic_type    = "ALL"
  log_destination = aws_cloudwatch_log_group.flow_logs[0].arn
  iam_role_arn    = aws_iam_role.flow_logs[0].arn
  tags            = merge(local.common_tags, { Name = "${var.name}-flow-log" })
}
