# ---------------------------------------------------------------------------
# EKS cluster module: control plane + one managed node group + IAM roles.
# Secure defaults:
#   - nodes run in the private subnets you pass in
#   - control-plane audit logs on
#   - access managed through EKS access entries (no aws-auth ConfigMap edits)
#   - STANDARD support only, so the cluster never silently moves to paid extended support
# ---------------------------------------------------------------------------

locals {
  common_tags = merge(var.tags, {
    module = "terraform-modules/eks-cluster"
  })
}

# ---------------- Control plane IAM role ----------------

# Role the EKS service uses to manage AWS resources for the control plane
resource "aws_iam_role" "cluster" {
  name = "${var.name}-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })

  tags = local.common_tags
}

# AWS-managed policy the control plane needs
resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# ---------------- Control plane ----------------

# Log group created up front so we control retention (EKS would otherwise keep logs forever)
resource "aws_cloudwatch_log_group" "cluster" {
  name              = "/aws/eks/${var.name}/cluster"
  retention_in_days = 30
  tags              = local.common_tags
}

# The EKS cluster (Kubernetes control plane)
resource "aws_eks_cluster" "this" {
  name     = var.name
  version  = var.kubernetes_version
  role_arn = aws_iam_role.cluster.arn

  enabled_cluster_log_types = var.enabled_log_types

  # Nodes talk to the API privately; public access is optional and IP-restricted
  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = var.endpoint_public_access
    public_access_cidrs     = var.public_access_cidrs
  }

  # Modern access model: IAM principals are granted access via access entries
  # The CI role that creates the cluster stays admin (bootstrap_cluster_creator_admin_permissions)
  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = true
  }

  # Never drift into paid extended support; forces timely upgrades
  upgrade_policy {
    support_type = "STANDARD"
  }

  tags = local.common_tags

  depends_on = [
    aws_iam_role_policy_attachment.cluster,
    aws_cloudwatch_log_group.cluster,
  ]
}

# ---------------- Cluster admins ----------------

# Register each admin principal with the cluster
resource "aws_eks_access_entry" "admin" {
  for_each = toset(var.admin_principal_arns)

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = each.value
  type          = "STANDARD"
  tags          = local.common_tags
}

# Give each registered admin the cluster-admin access policy
resource "aws_eks_access_policy_association" "admin" {
  for_each = toset(var.admin_principal_arns)

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = each.value
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }

  depends_on = [aws_eks_access_entry.admin]
}

# ---------------- Worker nodes ----------------

# Role the EC2 worker nodes use
resource "aws_iam_role" "node" {
  name = "${var.name}-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  tags = local.common_tags
}

# The three AWS-managed policies every EKS worker node needs
resource "aws_iam_role_policy_attachment" "node" {
  for_each = toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
  ])

  role       = aws_iam_role.node.name
  policy_arn = each.value
}

# Managed node group: AWS handles node patching/replacement for us
resource "aws_eks_node_group" "default" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${var.name}-default"
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = var.subnet_ids

  ami_type       = "AL2023_x86_64_STANDARD"
  instance_types = var.node_instance_types
  capacity_type  = var.node_capacity_type

  scaling_config {
    min_size     = var.node_min_size
    desired_size = var.node_desired_size
    max_size     = var.node_max_size
  }

  # Replace at most one node at a time during upgrades
  update_config {
    max_unavailable = 1
  }

  tags = local.common_tags

  # Let a cluster autoscaler change desired size without Terraform fighting it
  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }

  depends_on = [aws_iam_role_policy_attachment.node]
}

# ---------------- Managed add-ons (added in v1.1.0) ----------------

# Install each requested add-on as an EKS managed add-on, so AWS handles its updates.
# Created after the node group because some add-ons (coredns) need nodes to run on.
resource "aws_eks_addon" "this" {
  for_each = var.addons

  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = each.key
  addon_version               = each.value.version
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"
  tags                        = local.common_tags

  depends_on = [aws_eks_node_group.default]
}
