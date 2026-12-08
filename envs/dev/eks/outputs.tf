# Cluster name, for: aws eks update-kubeconfig --name <this> --region us-east-1
output "cluster_name" {
  value = module.eks.cluster_name
}

# Kubernetes API endpoint
output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

# Kubernetes version actually running
output "cluster_version" {
  value = module.eks.cluster_version
}
