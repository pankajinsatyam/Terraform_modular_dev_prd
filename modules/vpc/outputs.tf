# Values this module hands back to the caller (and, via remote state, to other stacks)

# VPC ID, used by EKS, security groups, endpoints
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.this.id
}

# VPC CIDR, handy for security group rules
output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.this.cidr_block
}

# Public subnet IDs (load balancers)
output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

# Private subnet IDs (EKS nodes, internal services)
output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = aws_subnet.private[*].id
}

# AZs actually used
output "azs" {
  description = "Availability Zones used"
  value       = local.azs
}
