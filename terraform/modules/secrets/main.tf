# ------------------------------------------------------------------------------
# SECRETS MODULE
# Manages secrets in Google Secret Manager
# ------------------------------------------------------------------------------

# MongoDB URI Secret
resource "google_secret_manager_secret" "mongodb_uri" {
  secret_id = "${var.project_prefix}-mongodb-uri"
  project   = var.project_id

  replication {
    auto {}
  }

  labels = var.labels
}

# MongoDB URI Secret Version (initial placeholder)
resource "google_secret_manager_secret_version" "mongodb_uri_initial" {
  count = var.create_initial_versions ? 1 : 0

  secret      = google_secret_manager_secret.mongodb_uri.id
  secret_data = var.mongodb_uri_initial_value

  lifecycle {
    ignore_changes = [secret_data]
  }
}

# JWT Signing Key Secret
resource "google_secret_manager_secret" "jwt_secret" {
  count = var.create_jwt_secret ? 1 : 0

  secret_id = "${var.project_prefix}-jwt-secret"
  project   = var.project_id

  replication {
    auto {}
  }

  labels = var.labels
}

resource "google_secret_manager_secret_version" "jwt_secret_initial" {
  count = var.create_jwt_secret && var.create_initial_versions ? 1 : 0

  secret      = google_secret_manager_secret.jwt_secret[0].id
  secret_data = var.jwt_secret_initial_value

  lifecycle {
    ignore_changes = [secret_data]
  }
}

# API Keys Secret
resource "google_secret_manager_secret" "api_keys" {
  count = var.create_api_keys_secret ? 1 : 0

  secret_id = "${var.project_prefix}-api-keys"
  project   = var.project_id

  replication {
    auto {}
  }

  labels = var.labels
}

resource "google_secret_manager_secret_version" "api_keys_initial" {
  count = var.create_api_keys_secret && var.create_initial_versions ? 1 : 0

  secret      = google_secret_manager_secret.api_keys[0].id
  secret_data = var.api_keys_initial_value

  lifecycle {
    ignore_changes = [secret_data]
  }
}

# Encryption Key Secret
resource "google_secret_manager_secret" "encryption_key" {
  count = var.create_encryption_key_secret ? 1 : 0

  secret_id = "${var.project_prefix}-encryption-key"
  project   = var.project_id

  replication {
    auto {}
  }

  labels = var.labels
}

resource "google_secret_manager_secret_version" "encryption_key_initial" {
  count = var.create_encryption_key_secret && var.create_initial_versions ? 1 : 0

  secret      = google_secret_manager_secret.encryption_key[0].id
  secret_data = var.encryption_key_initial_value

  lifecycle {
    ignore_changes = [secret_data]
  }
}

# Dynamic secrets from list
resource "google_secret_manager_secret" "custom_secrets" {
  for_each = { for secret in var.custom_secrets : secret.name => secret }

  secret_id = "${var.project_prefix}-${each.value.name}"
  project   = var.project_id

  replication {
    auto {}
  }

  labels = merge(var.labels, each.value.labels)
}

resource "google_secret_manager_secret_version" "custom_secrets_initial" {
  for_each = var.create_initial_versions ? { for secret in var.custom_secrets : secret.name => secret if secret.initial_value != "" } : {}

  secret      = google_secret_manager_secret.custom_secrets[each.key].id
  secret_data = each.value.initial_value

  lifecycle {
    ignore_changes = [secret_data]
  }
}
