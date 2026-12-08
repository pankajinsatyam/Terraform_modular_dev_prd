# Terraform + provider versions for this stack, and where its state lives.
# Each stack (folder) has its OWN state file = its own blast radius.
terraform {
  required_version = "~> 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }

  # Remote state in S3. use_lockfile = native S3 locking, so two runs cannot apply at once.
  backend "s3" {
    bucket       = "pankaj-terra-state-bucket1"
    key          = "platform-live/prod/network.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

# AWS provider. default_tags puts these tags on EVERY resource this stack creates.
provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      environment = "prod"
      stack       = "network"
      managed_by  = "terraform"
      repo        = "Terraform_modular_dev_prd"
    }
  }
}
