# Unit tests for the ecr module using a MOCK AWS provider (no AWS calls, no cost).
# Run with: terraform test   (from modules/ecr)

mock_provider "aws" {}

variables {
  name_prefix  = "test"
  repositories = ["backend", "frontend"]
}

# Test 1: one repo per name, all with the secure defaults
run "secure_defaults" {
  command = apply

  assert {
    condition     = length(aws_ecr_repository.this) == 2
    error_message = "Expected one repository per name."
  }

  assert {
    condition     = alltrue([for r in aws_ecr_repository.this : r.image_tag_mutability == "IMMUTABLE"])
    error_message = "Tags must be immutable."
  }

  assert {
    condition     = alltrue([for r in aws_ecr_repository.this : r.image_scanning_configuration[0].scan_on_push])
    error_message = "Scan on push must be enabled."
  }

  assert {
    condition     = aws_ecr_repository.this["backend"].name == "test/backend"
    error_message = "Repository names must be <prefix>/<name>."
  }
}

# Test 2: an empty list is rejected
run "rejects_empty_list" {
  command = plan

  variables {
    repositories = []
  }

  expect_failures = [var.repositories]
}
