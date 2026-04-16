# Sync-Service Infrastructure

Production-ready, startup-cost-conscious infrastructure for a Spring Boot backend service on GCP.

## Architecture Overview

```
                                    Internet
                                        |
                              Global HTTP(S) LB
                              (Cloud Armor WAF)
                                        |
                                  Cloud Run
                               (sync-service)
                                        |
                              VPC Connector
                                        |
                         VPC Peering (Private)
                                        |
                              MongoDB Atlas
```

## Quick Start

### Prerequisites

- GCP Project with billing enabled
- gcloud CLI installed and configured
- Terraform 1.5+
- Docker (for local builds)

### 1. Initialize Infrastructure

```bash
# Create Terraform state bucket (one-time)
cd terraform
make create-state-bucket

# Initialize and deploy QA environment
make init ENV=qa
make plan ENV=qa
make apply ENV=qa
```

### 2. Set Up Secrets

```bash
# Add MongoDB URI to Secret Manager
gcloud secrets versions add sync-service-qa-mongodb-uri \
  --data-file=- <<< "mongodb+srv://user:pass@cluster.mongodb.net/syncdb"
```

### 3. Deploy Application

```bash
# Build and deploy to QA
gcloud builds submit --config=cloudbuild-qa.yaml

# Deploy to production (with canary)
gcloud builds submit --config=cloudbuild-prod.yaml
```

## Project Structure

```
.
|-- Dockerfile                    # Optimized Docker image
|-- cloudbuild.yaml              # Base CI/CD pipeline
|-- cloudbuild-qa.yaml           # QA deployment
|-- cloudbuild-prod.yaml         # Production deployment (canary)
|-- src/
|   |-- main/
|       |-- resources/
|           |-- application.yaml       # Base config
|           |-- application-qa.yaml    # QA overrides
|           |-- application-prod.yaml  # Prod overrides
|-- terraform/
    |-- modules/
    |   |-- cloud-run/           # Cloud Run service
    |   |-- load-balancer/       # HTTP(S) LB + Cloud Armor
    |   |-- monitoring/          # Alerts + dashboards
    |   |-- networking/          # VPC + connectors
    |   |-- secrets/             # Secret Manager
    |-- environments/
    |   |-- qa/                  # QA configuration
    |   |-- staging/             # Staging configuration
    |   |-- prod/                # Production configuration
    |-- Makefile                 # Common commands
```

## Environments

| Environment | Cloud Run | MongoDB | Load Balancer | Cost/Month |
|-------------|-----------|---------|---------------|------------|
| QA          | Scale-to-zero | M0/M10 | Optional | ~$20-80 |
| Staging     | Scale-to-zero | M10 | Yes | ~$100 |
| Production  | Min 1 instance | M10/M20 | Yes + WAF | ~$140-200 |

## Configuration

### Environment Variables

| Variable | Description | Source |
|----------|-------------|--------|
| `SPRING_PROFILES_ACTIVE` | Active profile (qa/staging/prod) | Cloud Run env |
| `SPRING_DATA_MONGODB_URI` | MongoDB connection string | Secret Manager |
| `JWT_SECRET` | JWT signing key | Secret Manager |

### Terraform Variables

Edit `terraform/environments/<env>/terraform.tfvars`:

```hcl
project_id     = "your-gcp-project"
region         = "us-central1"
ssl_domains    = ["api.example.com"]
service_domain = "api.example.com"
```

## Operations

### View Logs

```bash
gcloud logging read "resource.type=cloud_run_revision AND \
  resource.labels.service_name=sync-service" --limit=50
```

### Scale Service

```bash
# Update max instances
gcloud run services update sync-service \
  --max-instances=20 \
  --region=us-central1
```

### Rollback

```bash
# List revisions
gcloud run revisions list --service=sync-service --region=us-central1

# Route traffic to previous revision
gcloud run services update-traffic sync-service \
  --to-revisions=sync-service-xxxxx=100 \
  --region=us-central1
```

### Rotate Secrets

```bash
# Add new secret version
gcloud secrets versions add sync-service-prod-mongodb-uri \
  --data-file=new-credentials.txt

# Redeploy to pick up new secret
gcloud run services update sync-service \
  --region=us-central1 \
  --update-secrets=SPRING_DATA_MONGODB_URI=sync-service-prod-mongodb-uri:latest
```

## Monitoring

### Key Metrics

- Request latency (p50, p95, p99)
- Error rate
- Instance count
- MongoDB connection pool usage

### Alerts

| Alert | Threshold | Severity |
|-------|-----------|----------|
| Uptime Check Failed | 2 consecutive | Critical |
| Error Rate | > 5% (QA) / > 1% (Prod) | Critical |
| High Latency | P95 > 2s (QA) / > 1.5s (Prod) | Warning |
| High Instance Count | > 8 for 15 min | Info |

### Dashboard

Access the Cloud Monitoring dashboard:
```
https://console.cloud.google.com/monitoring/dashboards?project=YOUR_PROJECT
```

## Security

### Network

- Cloud Run ingress: Internal + Load Balancer only (prod)
- MongoDB: Private VPC peering, no public access
- Cloud Armor: OWASP top 10 protection + rate limiting

### IAM

| Role | Service Account | Purpose |
|------|-----------------|---------|
| Secret Accessor | sync-service-sa | Read secrets |
| Log Writer | sync-service-sa | Write logs |
| Trace Agent | sync-service-sa | Send traces |

### Secrets

All secrets stored in Secret Manager:
- `sync-service-<env>-mongodb-uri`
- `sync-service-<env>-jwt-secret`
- `sync-service-<env>-api-keys`

## Cost Optimization

1. **QA/Staging**: Scale-to-zero enabled
2. **MongoDB**: Use M10 shared tier for startups
3. **VPC Connector**: e2-micro instances
4. **Logging**: 7-day retention for non-prod

### Monthly Cost Estimate (Production)

| Service | Cost |
|---------|------|
| Cloud Run (moderate traffic) | $30-50 |
| MongoDB Atlas M10 | $60 |
| Load Balancer | $20 |
| VPC Connector | $7 |
| Other (logging, monitoring) | $5 |
| **Total** | **~$120-140** |

## Troubleshooting

### Cold Start Issues

If experiencing slow cold starts:
1. Increase `min-instances` to 1 for production
2. Enable `startup-cpu-boost` in Cloud Run
3. Consider GraalVM native image for sub-second startup

### MongoDB Connection Errors

1. Verify VPC peering is active
2. Check Atlas IP access list includes VPC CIDR
3. Validate connection string in Secret Manager
4. Review Cloud Run VPC connector configuration

### Deployment Failures

1. Check Cloud Build logs
2. Verify container healthcheck passes
3. Review Cloud Run revision logs
4. Ensure secrets are accessible

## Support

For issues or questions:
1. Check Cloud Logging for errors
2. Review monitoring alerts
3. Consult architecture document: [INFRASTRUCTURE_DESIGN.md](INFRASTRUCTURE_DESIGN.md)
