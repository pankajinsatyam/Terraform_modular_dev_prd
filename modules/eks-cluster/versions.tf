# Minimum Terraform and AWS provider versions this module needs.
# (upgrade_policy on aws_eks_cluster needs AWS provider >= 5.70)
terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.70, < 7.0"
    }
  }
}
