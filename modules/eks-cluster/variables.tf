# ---------------------------------------------------------------------------
# Inputs for the EKS cluster module.
# Safe settings (private node subnets, audit logs, API-based access, standard
# support only) are built in; teams choose size, name and who is admin.
# ---------------------------------------------------------------------------

# Cluster name, e.g. "plat-dev-eks"
variable "name" {
  description = "EKS cluster name"
  type        = string
}

# Kubernetes version. null = let EKS pick its current default version.
variable "kubernetes_version" {
  description = "Kubernetes version (e.g. \"1.33\"); null uses the EKS default"
  type        = string
  default     = null
}

# Subnets for the control plane network interfaces AND the worker nodes (use PRIVATE subnets)
variable "subnet_ids" {
  description = "Private subnet IDs for the cluster and nodes (at least 2 AZs)"
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "EKS needs subnets in at least 2 AZs."
  }
}

# Can the Kubernetes API be reached from the internet? (needed for kubectl from a laptop/CI)
variable "endpoint_public_access" {
  description = "Expose the Kubernetes API endpoint publicly"
  type        = bool
  default     = true
}

# If public, which IP ranges may reach it. Tighten this in real environments.
variable "public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

# Control-plane logs sent to CloudWatch (audit is the important one for compliance)
variable "enabled_log_types" {
  description = "EKS control plane log types"
  type        = list(string)
  default     = ["api", "audit", "authenticator"]
}

# IAM users/roles that get cluster-admin through EKS access entries
variable "admin_principal_arns" {
  description = "IAM principal ARNs to grant cluster admin"
  type        = list(string)
  default     = []
}

# ---------------- Worker nodes ----------------

# EC2 instance types for the managed node group
variable "node_instance_types" {
  description = "Instance types for worker nodes"
  type        = list(string)
  default     = ["t3.medium"]
}

# ON_DEMAND (stable, prod) or SPOT (up to ~70% cheaper, can be reclaimed - fine for dev)
variable "node_capacity_type" {
  description = "ON_DEMAND or SPOT"
  type        = string
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.node_capacity_type)
    error_message = "node_capacity_type must be ON_DEMAND or SPOT."
  }
}

# Node count limits
variable "node_min_size" {
  description = "Minimum nodes"
  type        = number
  default     = 1
}

variable "node_desired_size" {
  description = "Desired nodes"
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum nodes"
  type        = number
  default     = 3
}

# Extra tags added to every resource
variable "tags" {
  description = "Extra tags for all resources"
  type        = map(string)
  default     = {}
}

# ---------------- Add-ons (added in v1.1.0) ----------------

# EKS managed add-ons to install, e.g. { "coredns" = {} } or { "coredns" = { version = "v1.11.4-eksbuild.2" } }
# Optional with an empty default, so existing callers are unaffected (minor version bump).
variable "addons" {
  description = "EKS managed add-ons; key = add-on name, version = null means latest default"
  type = map(object({
    version = optional(string)
  }))
  default = {}
}
