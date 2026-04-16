# ------------------------------------------------------------------------------
# SECRETS MODULE - VARIABLES
# ------------------------------------------------------------------------------

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "project_prefix" {
  description = "Prefix for secret names"
  type        = string
}

variable "labels" {
  description = "Labels to apply to secrets"
  type        = map(string)
  default     = {}
}

# Secret creation flags
variable "create_jwt_secret" {
  description = "Create JWT signing key secret"
  type        = bool
  default     = true
}

variable "create_api_keys_secret" {
  description = "Create API keys secret"
  type        = bool
  default     = true
}

variable "create_encryption_key_secret" {
  description = "Create encryption key secret"
  type        = bool
  default     = false
}

variable "create_initial_versions" {
  description = "Create initial secret versions with placeholder values"
  type        = bool
  default     = false
}

# Initial values (placeholders - should be replaced manually or via CI)
variable "mongodb_uri_initial_value" {
  description = "Initial MongoDB URI value (placeholder)"
  type        = string
  default     = "mongodb://placeholder:placeholder@localhost:27017/syncdb"
  sensitive   = true
}

variable "jwt_secret_initial_value" {
  description = "Initial JWT secret value (placeholder)"
  type        = string
  default     = "placeholder-jwt-secret-replace-me"
  sensitive   = true
}

variable "api_keys_initial_value" {
  description = "Initial API keys value (placeholder)"
  type        = string
  default     = "{}"
  sensitive   = true
}

variable "encryption_key_initial_value" {
  description = "Initial encryption key value (placeholder)"
  type        = string
  default     = "placeholder-encryption-key-replace-me"
  sensitive   = true
}

# Custom secrets
variable "custom_secrets" {
  description = "List of custom secrets to create"
  type = list(object({
    name          = string
    initial_value = string
    labels        = map(string)
  }))
  default   = []
  sensitive = true
}

# Access control
variable "secret_accessors" {
  description = "List of IAM members to grant secret access (e.g., serviceAccount:...)"
  type        = list(string)
  default     = []
}
