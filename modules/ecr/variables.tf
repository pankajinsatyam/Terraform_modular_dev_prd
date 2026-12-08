# ---------------------------------------------------------------------------
# Inputs for the ECR module (private container registries).
# Secure defaults: immutable tags, scan on push, encryption, old-image cleanup.
# ---------------------------------------------------------------------------

# Prefix for repo names, e.g. "plat-dev" -> "plat-dev/backend"
variable "name_prefix" {
  description = "Prefix added to every repository name"
  type        = string
}

# Short repository names to create, e.g. ["backend", "frontend"]
variable "repositories" {
  description = "Repository names to create"
  type        = set(string)

  validation {
    condition     = length(var.repositories) > 0
    error_message = "Give at least one repository name."
  }
}

# How many images to keep per repo before old ones are deleted automatically
variable "max_image_count" {
  description = "Images to keep per repository"
  type        = number
  default     = 30
}

# Allow 'terraform destroy' to delete a repo that still has images (true for dev only)
variable "force_delete" {
  description = "Delete repositories even if they contain images"
  type        = bool
  default     = false
}

# Extra tags added to every resource
variable "tags" {
  description = "Extra tags for all resources"
  type        = map(string)
  default     = {}
}
