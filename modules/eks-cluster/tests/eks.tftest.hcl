# Unit tests for the eks-cluster module using a MOCK AWS provider (no AWS calls, no cost).
# Run with: terraform test   (from modules/eks-cluster)

mock_provider "aws" {}

variables {
  name       = "test-eks"
  subnet_ids = ["subnet-aaa", "subnet-bbb"]
}

# Test 1: secure defaults are in place
run "secure_defaults" {
  command = apply

  assert {
    condition     = aws_eks_cluster.this.access_config[0].authentication_mode == "API"
    error_message = "Cluster must use EKS access entries (authentication_mode = API)."
  }

  assert {
    condition     = aws_eks_cluster.this.upgrade_policy[0].support_type == "STANDARD"
    error_message = "Cluster must stay on STANDARD support (no paid extended support)."
  }

  assert {
    condition     = contains(aws_eks_cluster.this.enabled_cluster_log_types, "audit")
    error_message = "Audit logs must be enabled."
  }

  assert {
    condition     = aws_eks_cluster.this.vpc_config[0].endpoint_private_access == true
    error_message = "Private API endpoint must be enabled."
  }

  assert {
    condition     = length(aws_iam_role_policy_attachment.node) == 3
    error_message = "Node role must have exactly the 3 standard EKS node policies."
  }
}

# Test 2: admins get an access entry + admin policy each
run "admins_get_access_entries" {
  command = apply

  variables {
    admin_principal_arns = ["arn:aws:iam::111122223333:user/alice", "arn:aws:iam::111122223333:role/ops"]
  }

  assert {
    condition     = length(aws_eks_access_entry.admin) == 2 && length(aws_eks_access_policy_association.admin) == 2
    error_message = "Each admin principal needs one access entry and one policy association."
  }
}

# Test 3: invalid capacity type is rejected
run "rejects_bad_capacity_type" {
  command = plan

  variables {
    node_capacity_type = "CHEAP"
  }

  expect_failures = [var.node_capacity_type]
}
