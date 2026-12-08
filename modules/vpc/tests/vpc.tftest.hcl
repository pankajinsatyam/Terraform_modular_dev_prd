# Unit tests for the vpc module.
# They use a MOCK AWS provider: nothing is created in AWS and no credentials are needed.
# Run with: terraform test   (from modules/vpc)

mock_provider "aws" {}

# Give the mocked AZ lookup some realistic values
override_data {
  target = data.aws_availability_zones.available
  values = {
    names = ["us-east-1a", "us-east-1b", "us-east-1c"]
  }
}

variables {
  name = "test"
  cidr = "10.20.0.0/16"
}

# Test 1: default settings give 2 public + 2 private subnets and ONE shared NAT
run "defaults_dev_shape" {
  command = apply

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "Expected 2 public and 2 private subnets by default."
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1
    error_message = "Expected a single shared NAT gateway by default."
  }

  assert {
    condition     = aws_subnet.private[0].cidr_block == "10.20.10.0/24"
    error_message = "Private subnets should start at x.x.10.0/24."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == false])
    error_message = "Secure default broken: public subnets must not auto-assign public IPs."
  }

  assert {
    condition     = length(aws_flow_log.this) == 1
    error_message = "Secure default broken: flow logs must be on by default."
  }
}

# Test 2: prod-style settings give one NAT per AZ
run "prod_shape_nat_per_az" {
  command = apply

  variables {
    az_count           = 3
    single_nat_gateway = false
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 3
    error_message = "Expected one NAT gateway per AZ when single_nat_gateway = false."
  }
}

# Test 3: EKS subnet tags are added when a cluster name is given
run "eks_tags" {
  command = apply

  variables {
    eks_cluster_name = "demo"
  }

  assert {
    condition     = aws_subnet.private[0].tags["kubernetes.io/role/internal-elb"] == "1"
    error_message = "Private subnets must carry the EKS internal-elb tag."
  }
}

# Test 4: bad input is rejected by validation
run "rejects_single_az" {
  command = plan

  variables {
    az_count = 1
  }

  expect_failures = [var.az_count]
}
