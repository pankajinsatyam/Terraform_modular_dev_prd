# ---------------------------------------------------------------------------
# ECR module: one private registry repository per name, with safe defaults.
# ---------------------------------------------------------------------------

locals {
  common_tags = merge(var.tags, {
    module = "terraform-modules/ecr"
  })
}

# One repository per requested name
resource "aws_ecr_repository" "this" {
  for_each = var.repositories

  # IMMUTABLE: a tag like v1.2.0 can never be overwritten (supply-chain safety)
  name                 = "${var.name_prefix}/${each.key}"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = var.force_delete

  # Scan every pushed image for known vulnerabilities (CVEs)
  image_scanning_configuration {
    scan_on_push = true
  }

  # Encrypt images at rest
  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = local.common_tags
}

# Housekeeping: delete untagged images after 7 days and keep only the newest N images
resource "aws_ecr_lifecycle_policy" "this" {
  for_each   = aws_ecr_repository.this
  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images after 7 days"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 7
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep only the newest ${var.max_image_count} images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.max_image_count
        }
        action = { type = "expire" }
      }
    ]
  })
}
