# ==============================================================================
# Terraform Makefile for sync-service Infrastructure
# ==============================================================================

.PHONY: help init plan apply destroy fmt validate

# Default environment
ENV ?= qa

# Terraform directory
TF_DIR = environments/$(ENV)

help:
	@echo "Sync-Service Infrastructure Management"
	@echo ""
	@echo "Usage: make <target> ENV=<environment>"
	@echo ""
	@echo "Environments: qa, staging, prod"
	@echo ""
	@echo "Targets:"
	@echo "  init       Initialize Terraform"
	@echo "  plan       Create execution plan"
	@echo "  apply      Apply changes"
	@echo "  destroy    Destroy infrastructure"
	@echo "  fmt        Format Terraform files"
	@echo "  validate   Validate configuration"
	@echo "  output     Show outputs"
	@echo ""
	@echo "Examples:"
	@echo "  make plan ENV=qa"
	@echo "  make apply ENV=prod"

init:
	@echo "Initializing Terraform for $(ENV)..."
	cd $(TF_DIR) && terraform init

plan:
	@echo "Planning changes for $(ENV)..."
	cd $(TF_DIR) && terraform plan -out=tfplan

apply:
	@echo "Applying changes to $(ENV)..."
	cd $(TF_DIR) && terraform apply tfplan

apply-auto:
	@echo "Auto-applying changes to $(ENV)..."
	cd $(TF_DIR) && terraform apply -auto-approve

destroy:
	@echo "WARNING: Destroying $(ENV) infrastructure!"
	@read -p "Are you sure? [y/N] " confirm && [ "$$confirm" = "y" ]
	cd $(TF_DIR) && terraform destroy

fmt:
	@echo "Formatting Terraform files..."
	terraform fmt -recursive

validate:
	@echo "Validating Terraform configuration for $(ENV)..."
	cd $(TF_DIR) && terraform validate

output:
	@echo "Showing outputs for $(ENV)..."
	cd $(TF_DIR) && terraform output

# ==============================================================================
# CI/CD Targets
# ==============================================================================

ci-init:
	cd $(TF_DIR) && terraform init -input=false

ci-plan:
	cd $(TF_DIR) && terraform plan -input=false -out=tfplan

ci-apply:
	cd $(TF_DIR) && terraform apply -input=false -auto-approve tfplan

# ==============================================================================
# Utility Targets
# ==============================================================================

state-list:
	cd $(TF_DIR) && terraform state list

state-show:
	@read -p "Resource name: " resource && \
	cd $(TF_DIR) && terraform state show "$$resource"

refresh:
	cd $(TF_DIR) && terraform refresh

# Create state bucket (run once)
create-state-bucket:
	@echo "Creating Terraform state bucket..."
	gcloud storage buckets create gs://sync-service-terraform-state \
		--location=US \
		--uniform-bucket-level-access
	gcloud storage buckets update gs://sync-service-terraform-state \
		--versioning
