# Minimum Terraform and AWS provider versions this module needs.
# A module sets only a MINIMUM; the root module (platform-live) pins the exact version.
terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.70, < 7.0"
    }
  }
}
