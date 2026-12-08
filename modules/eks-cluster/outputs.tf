# Values handed back to the caller

# Cluster name, used by kubectl / aws eks update-kubeconfig
output "cluster_name" {
  description = "EKS cluster name"
  value       = aws_eks_cluster.this.name
}

# API server URL
output "cluster_endpoint" {
  description = "Kubernetes API endpoint"
  value       = aws_eks_cluster.this.endpoint
}

# Kubernetes version actually running (useful when version was left as null)
output "cluster_version" {
  description = "Kubernetes version of the cluster"
  value       = aws_eks_cluster.this.version
}

# CA certificate to talk to the API securely
output "cluster_certificate_authority_data" {
  description = "Base64 CA cert for the cluster"
  value       = try(aws_eks_cluster.this.certificate_authority[0].data, null)
}

# OIDC issuer, needed later for IAM roles for service accounts (IRSA)
output "oidc_issuer_url" {
  description = "OIDC issuer URL of the cluster"
  value       = try(aws_eks_cluster.this.identity[0].oidc[0].issuer, null)
}

# Security group EKS created for the cluster
output "cluster_security_group_id" {
  description = "Cluster security group ID"
  value       = try(aws_eks_cluster.this.vpc_config[0].cluster_security_group_id, null)
}

# Node role ARN (e.g. to grant nodes extra permissions)
output "node_role_arn" {
  description = "IAM role ARN used by worker nodes"
  value       = aws_iam_role.node.arn
}

# Installed add-ons and their versions (added in v1.1.0)
output "addon_versions" {
  description = "Map of add-on name to installed version"
  value       = { for k, a in aws_eks_addon.this : k => a.addon_version }
}
