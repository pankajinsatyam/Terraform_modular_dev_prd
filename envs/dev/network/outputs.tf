# Outputs published in this stack's state, so other stacks (eks) can read them

# VPC ID
output "vpc_id" {
  value = module.vpc.vpc_id
}

# Private subnets, used by the EKS stack for nodes
output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

# Public subnets, used by internet-facing load balancers
output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}
