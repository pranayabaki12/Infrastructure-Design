# ------------------------------------------------------------------------------
# SECRETS MODULE - OUTPUTS
# ------------------------------------------------------------------------------

output "mongodb_uri_secret_id" {
  description = "MongoDB URI secret ID"
  value       = google_secret_manager_secret.mongodb_uri.id
}

output "mongodb_uri_secret_name" {
  description = "MongoDB URI secret name"
  value       = google_secret_manager_secret.mongodb_uri.secret_id
}

output "jwt_secret_id" {
  description = "JWT secret ID"
  value       = var.create_jwt_secret ? google_secret_manager_secret.jwt_secret[0].id : null
}

output "jwt_secret_name" {
  description = "JWT secret name"
  value       = var.create_jwt_secret ? google_secret_manager_secret.jwt_secret[0].secret_id : null
}

output "api_keys_secret_id" {
  description = "API keys secret ID"
  value       = var.create_api_keys_secret ? google_secret_manager_secret.api_keys[0].id : null
}

output "api_keys_secret_name" {
  description = "API keys secret name"
  value       = var.create_api_keys_secret ? google_secret_manager_secret.api_keys[0].secret_id : null
}

output "encryption_key_secret_id" {
  description = "Encryption key secret ID"
  value       = var.create_encryption_key_secret ? google_secret_manager_secret.encryption_key[0].id : null
}

output "encryption_key_secret_name" {
  description = "Encryption key secret name"
  value       = var.create_encryption_key_secret ? google_secret_manager_secret.encryption_key[0].secret_id : null
}

output "custom_secret_ids" {
  description = "Map of custom secret names to IDs"
  value       = { for k, v in google_secret_manager_secret.custom_secrets : k => v.id }
}

output "custom_secret_names" {
  description = "Map of custom secret names"
  value       = { for k, v in google_secret_manager_secret.custom_secrets : k => v.secret_id }
}

# Output for Cloud Run secret environment variable configuration
output "cloud_run_secret_env_vars" {
  description = "Formatted list for Cloud Run secret environment variables"
  value = concat(
    [{
      name      = "SPRING_DATA_MONGODB_URI"
      secret_id = google_secret_manager_secret.mongodb_uri.secret_id
      version   = "latest"
    }],
    var.create_jwt_secret ? [{
      name      = "JWT_SECRET"
      secret_id = google_secret_manager_secret.jwt_secret[0].secret_id
      version   = "latest"
    }] : [],
    var.create_api_keys_secret ? [{
      name      = "API_KEYS"
      secret_id = google_secret_manager_secret.api_keys[0].secret_id
      version   = "latest"
    }] : []
  )
}
