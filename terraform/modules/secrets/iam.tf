# ------------------------------------------------------------------------------
# SECRETS MODULE - IAM
# Grants access to secrets for service accounts
# ------------------------------------------------------------------------------

# Grant access to MongoDB URI secret
resource "google_secret_manager_secret_iam_member" "mongodb_uri_access" {
  for_each = toset(var.secret_accessors)

  secret_id = google_secret_manager_secret.mongodb_uri.id
  role      = "roles/secretmanager.secretAccessor"
  member    = each.value
  project   = var.project_id
}

# Grant access to JWT secret
resource "google_secret_manager_secret_iam_member" "jwt_secret_access" {
  for_each = var.create_jwt_secret ? toset(var.secret_accessors) : []

  secret_id = google_secret_manager_secret.jwt_secret[0].id
  role      = "roles/secretmanager.secretAccessor"
  member    = each.value
  project   = var.project_id
}

# Grant access to API Keys secret
resource "google_secret_manager_secret_iam_member" "api_keys_access" {
  for_each = var.create_api_keys_secret ? toset(var.secret_accessors) : []

  secret_id = google_secret_manager_secret.api_keys[0].id
  role      = "roles/secretmanager.secretAccessor"
  member    = each.value
  project   = var.project_id
}

# Grant access to Encryption Key secret
resource "google_secret_manager_secret_iam_member" "encryption_key_access" {
  for_each = var.create_encryption_key_secret ? toset(var.secret_accessors) : []

  secret_id = google_secret_manager_secret.encryption_key[0].id
  role      = "roles/secretmanager.secretAccessor"
  member    = each.value
  project   = var.project_id
}

# Grant access to custom secrets
resource "google_secret_manager_secret_iam_member" "custom_secrets_access" {
  for_each = {
    for pair in setproduct(keys(google_secret_manager_secret.custom_secrets), var.secret_accessors) :
    "${pair[0]}-${pair[1]}" => {
      secret_key = pair[0]
      member     = pair[1]
    }
  }

  secret_id = google_secret_manager_secret.custom_secrets[each.value.secret_key].id
  role      = "roles/secretmanager.secretAccessor"
  member    = each.value.member
  project   = var.project_id
}
