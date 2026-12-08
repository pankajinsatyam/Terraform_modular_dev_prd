# ROOT MODULE: prod network.
# No resource logic here - only "use module X at version Y with prod settings".
module "vpc" {
  # Pinned version from the module library. prod moves to a new version only when we change this line.
  source = "git::https://github.com/pankajinsatyam/Terraform_modular_dev_prd.git//modules/vpc?ref=vpc-v1.0.0"

  name     = "plat-prod"
  cidr     = "10.30.0.0/16"
  az_count = 3

  # prod: one NAT gateway per AZ so losing an AZ does not cut internet access
  single_nat_gateway = false

  # Tag subnets so the EKS cluster can place load balancers
  eks_cluster_name = "plat-prod-eks"

  tags = {
    owner = "platform-team"
  }
}
