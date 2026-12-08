# Map of short name -> repository URL (what you use in 'docker push')
output "repository_urls" {
  description = "Repository URLs keyed by short name"
  value       = { for k, r in aws_ecr_repository.this : k => r.repository_url }
}

# Map of short name -> repository ARN (for IAM policies)
output "repository_arns" {
  description = "Repository ARNs keyed by short name"
  value       = { for k, r in aws_ecr_repository.this : k => r.arn }
}
