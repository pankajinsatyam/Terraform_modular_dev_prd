# ROOT MODULE: prod EKS cluster.
# Reads the network stack's outputs from ITS state (read-only), so a mistake here
# can never change or delete the network.
data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket = "pankaj-terra-state-bucket1"
    key    = "platform-live/prod/network.tfstate"
    region = "us-east-1"
  }
}

module "eks" {
  source = "git::https://github.com/pankajinsatyam/Terraform_modular_dev_prd.git//modules/eks-cluster?ref=eks-cluster-v1.0.0"

  name       = "plat-prod-eks"
  subnet_ids = data.terraform_remote_state.network.outputs.private_subnet_ids

  # Leave null to get the current EKS default Kubernetes version; pin it (e.g. "1.33") to control upgrades
  kubernetes_version = null

  # prod: ON_DEMAND nodes for stability
  node_capacity_type  = "ON_DEMAND"
  node_instance_types = ["t3.medium"]
  node_min_size       = 3
  node_desired_size   = 3
  node_max_size       = 6

  # Add your own IAM user/role ARN here to run kubectl, e.g. "arn:aws:iam::<account-id>:user/pankaj"
  admin_principal_arns = []

  tags = {
    owner = "platform-team"
  }
}
