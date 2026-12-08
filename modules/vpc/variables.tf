# ---------------------------------------------------------------------------
# Inputs: the only "knobs" a consuming team can turn.
# Everything else (DNS on, default SG locked, flow logs on) is a safe default.
# ---------------------------------------------------------------------------

# Name prefix used for every resource (e.g. "plat-dev")
variable "name" {
  description = "Name prefix for all VPC resources"
  type        = string
}

# The VPC address range. Must be a valid /16 to /20 so subnets can be carved out.
variable "cidr" {
  description = "VPC CIDR block, e.g. 10.20.0.0/16"
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+/(1[6-9]|20)$", var.cidr)) && can(cidrhost(var.cidr, 0))
    error_message = "cidr must be a valid IPv4 CIDR between /16 and /20."
  }
}

# How many Availability Zones to spread subnets across (EKS needs at least 2)
variable "az_count" {
  description = "Number of AZs (2 or 3)"
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3 (EKS needs at least 2 AZs)."
  }
}

# NAT lets private subnets reach the internet (needed for EKS nodes to pull images)
variable "enable_nat_gateway" {
  description = "Create NAT gateway(s) for private subnets"
  type        = bool
  default     = true
}

# true = one NAT for all AZs (cheap, good for dev); false = one NAT per AZ (resilient, prod)
variable "single_nat_gateway" {
  description = "Use one shared NAT gateway instead of one per AZ"
  type        = bool
  default     = true
}

# Secure default: record network traffic metadata for audit / investigations
variable "enable_flow_logs" {
  description = "Send VPC flow logs to CloudWatch"
  type        = bool
  default     = true
}

# How long to keep flow logs
variable "flow_log_retention_days" {
  description = "CloudWatch retention for flow logs"
  type        = number
  default     = 30
}

# If set, subnets get the tags EKS needs to place load balancers correctly
variable "eks_cluster_name" {
  description = "Optional EKS cluster name to tag subnets for load balancers"
  type        = string
  default     = null
}

# Extra tags (owner, cost centre, env) added to every resource
variable "tags" {
  description = "Extra tags for all resources"
  type        = map(string)
  default     = {}
}
