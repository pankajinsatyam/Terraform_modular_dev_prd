# ROOT MODULE: dev network.
# No resource logic here - only "use module X at version Y with dev settings".
module "vpc" {
  # Pinned version from the module library. dev moves to a new version only when we change this line.
  source = "git::https://github.com/pankajinsatyam/Terraform_modular_dev_prd.git//modules/vpc?ref=vpc-v1.0.0"

  name     = "plat-dev"
  cidr     = "10.20.0.0/16"
  az_count = 2

  # dev: one shared NAT gateway to save cost
  single_nat_gateway = true

  # Tag subnets so the EKS cluster can place load balancers
  eks_cluster_name = "plat-dev-eks"

  tags = {
    owner = "platform-team"
  }
}
