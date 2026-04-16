# Sync-Service Infrastructure Design

## Production-Ready, Startup-Cost-Conscious Architecture on GCP

**Service:** sync-service (Spring Boot Backend)  
**Database:** MongoDB  
**Environments:** qa, staging, prod  
**Cloud Provider:** GCP

---

## 1. COMPUTE CHOICE

### Recommendation: Cloud Run

**Cloud Run is the recommended compute platform for this Spring Boot service.**

### Comparison Table

| Criteria | Cloud Run | Compute Engine | GKE |
|----------|-----------|----------------|-----|
| **Autoscaling** | Built-in, instant, scale-to-zero | Manual setup required | Built-in but complex config |
| **Operational Overhead** | Minimal (serverless) | High (OS patches, updates) | Medium-High (cluster mgmt) |
| **Security** | Sandboxed containers, managed | Full control but self-managed | Good but complex RBAC |
| **Cost (Startup)** | Pay-per-request, scale-to-zero | Fixed VM costs 24/7 | Cluster overhead + nodes |
| **Deployment Simplicity** | Container push, done | Scripts, agents, config | Helm/manifests, kubectl |
| **Spring Boot Fit** | Excellent with optimizations | Excellent | Excellent |
| **Cold Start** | 2-10s (mitigated with min instances) | None | None |
| **Monthly Cost (low traffic)** | $10-50 | $50-150 | $150-300+ |

### Detailed Justification

**Why Cloud Run wins for a startup:**

1. **Scale-to-Zero Economics**
   - QA and staging environments cost nearly nothing when idle
   - Production scales automatically based on traffic
   - No paying for idle VMs during low-traffic hours

2. **Zero Infrastructure Management**
   - No OS patching, no kernel updates
   - No load balancer configuration
   - Automatic TLS certificate provisioning and renewal

3. **Built-in Production Features**
   - Automatic request-based autoscaling (0 to 1000 instances)
   - Traffic splitting for canary deployments
   - Revisions for instant rollback
   - Integrated with Cloud Build for CI/CD

4. **Spring Boot Considerations**
   - Use GraalVM native image OR set min-instances=1 for prod to avoid cold starts
   - Configure memory: 512MB-1GB for typical Spring Boot apps
   - Set concurrency: 80-100 requests per instance (Spring handles threading)

**When NOT to use Cloud Run:**
- Sustained high-traffic (10M+ requests/day) where Compute Engine becomes cheaper
- Need for GPU, custom kernel, or specific OS features
- Websocket connections longer than 60 minutes

### Cloud Run Configuration for Spring Boot

```yaml
# Recommended service configuration
spec:
  template:
    metadata:
      annotations:
        autoscaling.knative.dev/minScale: "0"      # qa/staging
        autoscaling.knative.dev/maxScale: "10"     # adjust per env
        run.googleapis.com/cpu-throttling: "false" # keep CPU during request
    spec:
      containerConcurrency: 80
      timeoutSeconds: 300
      containers:
        - image: gcr.io/PROJECT/sync-service:latest
          resources:
            limits:
              memory: "1Gi"
              cpu: "1"
          ports:
            - containerPort: 8080
```

**Production-specific settings:**
- `minScale: "1"` for production to eliminate cold starts
- Consider `cpu-boost` annotation for faster startups

---

## 2. MONGODB HOSTING APPROACH

### Recommendation: MongoDB Atlas on GCP

**MongoDB Atlas is the recommended database hosting solution.**

### Comparison Table

| Criteria | MongoDB Atlas | Self-Managed on Compute Engine |
|----------|---------------|-------------------------------|
| **Operational Overhead** | None (fully managed) | High (backups, updates, HA) |
| **High Availability** | Built-in replica sets | Manual configuration |
| **Backups** | Automated, point-in-time | Self-managed scripts |
| **Security** | TLS, encryption at rest, audit | Self-configured |
| **Private Connectivity** | VPC peering / Private Link | Same VPC |
| **Cost (M10 cluster)** | ~$60/month | ~$100/month (3x VMs for HA) |
| **Scaling** | Click to scale | Manual migration |
| **Maintenance** | Zero-downtime upgrades | Planned downtime |

### Why Atlas Wins

1. **Operational Simplicity**
   - No DBA required for day-to-day operations
   - Automated backups with point-in-time recovery
   - Zero-downtime upgrades and patches

2. **Cost Efficiency for Startups**
   - M10 shared tier: ~$60/month (sufficient for most startups)
   - No need to run 3 VMs for replica set
   - Free tier (M0) available for development

3. **Enterprise Security Out-of-Box**
   - TLS encryption in transit
   - Encryption at rest (AES-256)
   - IP allowlisting and VPC peering
   - Audit logging on higher tiers

### Atlas Tier Recommendations by Environment

| Environment | Tier | Estimated Cost | Notes |
|-------------|------|----------------|-------|
| qa | M0 (Free) or M10 | $0-60/month | Free tier for dev/test |
| staging | M10 | ~$60/month | Mirrors prod config |
| prod | M10/M20 | $60-140/month | Scale as needed |

### Private Connectivity Setup

```
GCP VPC <---> VPC Peering <---> Atlas VPC (GCP Region)
```

**Steps:**
1. Create VPC peering between your GCP VPC and Atlas project
2. Configure Atlas IP Access List to allow peered VPC CIDR
3. Use private connection string (no public internet)

**Connection String Pattern:**
```
mongodb+srv://sync-service:<password>@cluster0.xxxxx.mongodb.net/syncdb?retryWrites=true&w=majority
```

### Backup and HA Strategy

- **Automated Backups:** Daily snapshots, 7-day retention (included)
- **Point-in-Time Recovery:** Enable for production (additional cost)
- **Replica Set:** 3-node replica set by default (automatic failover)
- **Cross-Region:** Consider for disaster recovery on higher tiers

---

## 3. NETWORKING DESIGN

### Recommendation: Private Cloud Run with Serverless VPC Connector

### VPC Layout

```
+------------------------------------------------------------------+
|                        GCP Project                                |
|  +------------------------------------------------------------+  |
|  |                    sync-service-vpc                         |  |
|  |  CIDR: 10.0.0.0/16                                         |  |
|  |                                                             |  |
|  |  +------------------+  +------------------+                 |  |
|  |  | serverless-subnet |  | connector-subnet |                |  |
|  |  | 10.0.1.0/24      |  | 10.0.2.0/28      |                |  |
|  |  | (Cloud Run)      |  | (VPC Connector)  |                |  |
|  |  +------------------+  +------------------+                 |  |
|  |                                                             |  |
|  +------------------------------------------------------------+  |
|                              |                                    |
|                     VPC Peering                                   |
|                              |                                    |
|  +------------------------------------------------------------+  |
|  |                 MongoDB Atlas VPC                           |  |
|  |                 (GCP us-central1)                          |  |
|  +------------------------------------------------------------+  |
+------------------------------------------------------------------+
```

### Network Configuration Table

| Component | Network Access | Justification |
|-----------|---------------|---------------|
| Cloud Run Service | Private (internal + load balancer) | No direct public access |
| Cloud Load Balancer | Public (HTTPS only) | Single entry point |
| MongoDB Atlas | Private (VPC peering) | No public internet exposure |
| Secret Manager | Private (Google APIs) | Accessed via service account |

### Ingress Path (Request Flow)

```
Client Request
      |
      v
+---------------------+
| Cloud Load Balancer |  <-- Public IP, HTTPS, SSL cert
| (Global HTTP(S) LB) |  <-- Cloud Armor (WAF)
+---------------------+
      |
      v (internal)
+---------------------+
| Cloud Run Service   |  <-- Ingress: internal-and-cloud-load-balancing
| (sync-service)      |
+---------------------+
      |
      v (VPC Connector)
+---------------------+
| MongoDB Atlas       |  <-- Private endpoint via VPC peering
+---------------------+
```

### Firewall Rules

| Rule | Direction | Source | Target | Ports | Action |
|------|-----------|--------|--------|-------|--------|
| allow-lb-to-cloudrun | Ingress | 130.211.0.0/22, 35.191.0.0/16 | Cloud Run | 443 | Allow |
| allow-cloudrun-to-atlas | Egress | VPC Connector | Atlas CIDR | 27017 | Allow |
| deny-all-ingress | Ingress | 0.0.0.0/0 | All | All | Deny |

### Cloud Run Ingress Configuration

```yaml
# Service should only accept traffic from Load Balancer
metadata:
  annotations:
    run.googleapis.com/ingress: internal-and-cloud-load-balancing
```

### VPC Connector Setup

```hcl
# Terraform example
resource "google_vpc_access_connector" "connector" {
  name          = "sync-vpc-connector"
  region        = "us-central1"
  ip_cidr_range = "10.0.2.0/28"
  network       = google_compute_network.vpc.id
}
```

### Load Balancer Configuration

- **Type:** Global External HTTP(S) Load Balancer
- **SSL:** Managed certificate (auto-renewal)
- **Backend:** Serverless NEG pointing to Cloud Run
- **Cloud Armor:** Enable basic WAF rules (OWASP top 10)

---

## 4. SECRETS AND IAM DESIGN

### Recommendation: Google Secret Manager + Workload Identity

### Secrets Architecture

```
+-------------------+     +----------------------+
| Secret Manager    |     | Cloud Run Service    |
|                   |     |                      |
| - mongodb-uri     | <-- | sync-service SA      |
| - api-keys        |     | (secretAccessor)     |
| - jwt-secret      |     |                      |
+-------------------+     +----------------------+
```

### Secrets Inventory

| Secret Name | Description | Rotation Frequency |
|-------------|-------------|-------------------|
| `mongodb-uri` | MongoDB connection string with credentials | 90 days |
| `api-key-external` | Third-party API keys | On demand |
| `jwt-signing-key` | JWT token signing secret | 180 days |
| `encryption-key` | Data encryption key | Yearly |

### Service Account Design (Least Privilege)

| Service Account | Purpose | Roles |
|-----------------|---------|-------|
| `sync-service@project.iam` | Cloud Run runtime | `roles/secretmanager.secretAccessor`, `roles/logging.logWriter`, `roles/cloudtrace.agent` |
| `sync-deployer@project.iam` | CI/CD deployments | `roles/run.developer`, `roles/secretmanager.viewer` |
| `sync-admin@project.iam` | Operations team | `roles/run.admin`, `roles/secretmanager.admin` |

### IAM Bindings (Terraform)

```hcl
# Runtime service account
resource "google_service_account" "sync_service" {
  account_id   = "sync-service"
  display_name = "Sync Service Runtime"
}

# Grant secret access
resource "google_secret_manager_secret_iam_member" "mongodb_access" {
  secret_id = google_secret_manager_secret.mongodb_uri.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.sync_service.email}"
}
```

### Spring Boot Secret Integration

**Option 1: Environment Variable Injection (Recommended)**

```yaml
# Cloud Run service.yaml
spec:
  template:
    spec:
      containers:
        - name: sync-service
          env:
            - name: SPRING_DATA_MONGODB_URI
              valueFrom:
                secretKeyRef:
                  key: latest
                  name: mongodb-uri
```

**Option 2: Spring Cloud GCP Secret Manager**

```yaml
# application.yaml
spring:
  cloud:
    gcp:
      secretmanager:
        enabled: true
  data:
    mongodb:
      uri: ${sm://mongodb-uri}  # Secret Manager reference
```

```xml
<!-- pom.xml dependency -->
<dependency>
  <groupId>com.google.cloud</groupId>
  <artifactId>spring-cloud-gcp-starter-secretmanager</artifactId>
</dependency>
```

### Secret Rotation Strategy

1. **Automated Rotation (Recommended for mongodb-uri)**
   - Use Secret Manager versions
   - Deploy new version, update Cloud Run
   - Keep previous version as fallback
   - Delete old version after validation

2. **Rotation Workflow**
   ```
   1. Create new secret version in Secret Manager
   2. Update MongoDB Atlas user password
   3. Redeploy Cloud Run service (picks up new secret)
   4. Verify connectivity
   5. Disable old secret version
   ```

---

## 5. LOGGING AND MONITORING

### Recommendation: GCP-Native Observability Stack

### Observability Components

| Component | GCP Service | Purpose |
|-----------|-------------|---------|
| Application Logs | Cloud Logging | Centralized log storage and search |
| Metrics | Cloud Monitoring | Infrastructure and custom metrics |
| Traces | Cloud Trace | Distributed tracing |
| Errors | Error Reporting | Exception aggregation |
| Uptime | Uptime Checks | External availability monitoring |
| Alerts | Cloud Monitoring Alerting | Incident notification |

### Logging Configuration

**Spring Boot Logging Setup:**

```yaml
# application.yaml
logging:
  level:
    root: INFO
    com.yourcompany.sync: DEBUG
  pattern:
    console: '{"timestamp":"%d","level":"%p","logger":"%c","message":"%m"}%n'

# Enable structured logging for Cloud Logging
spring:
  cloud:
    gcp:
      logging:
        enabled: true
```

**Log-Based Metrics (Create in Cloud Logging):**

| Metric Name | Filter | Use Case |
|-------------|--------|----------|
| `sync-service/errors` | `severity>=ERROR` | Error rate tracking |
| `sync-service/latency-warnings` | `jsonPayload.latency_ms > 1000` | Slow request detection |
| `sync-service/auth-failures` | `jsonPayload.event="auth_failed"` | Security monitoring |

### Monitoring Dashboard Widgets

1. **Request Metrics**
   - Request count by status code
   - Request latency (p50, p95, p99)
   - Error rate percentage

2. **Resource Metrics**
   - CPU utilization
   - Memory utilization
   - Instance count

3. **Database Metrics**
   - MongoDB query latency (from Atlas)
   - Connection pool utilization
   - Operation counts

4. **Business Metrics**
   - Sync operations per minute
   - Failed syncs
   - Data volume processed

### Health Check Configuration

**Cloud Run Health Checks:**

```yaml
spec:
  template:
    spec:
      containers:
        - name: sync-service
          startupProbe:
            httpGet:
              path: /actuator/health/liveness
              port: 8080
            initialDelaySeconds: 10
            periodSeconds: 5
            failureThreshold: 10
          livenessProbe:
            httpGet:
              path: /actuator/health/liveness
              port: 8080
            periodSeconds: 10
```

**Spring Boot Actuator Configuration:**

```yaml
# application.yaml
management:
  endpoints:
    web:
      exposure:
        include: health,info,metrics,prometheus
  endpoint:
    health:
      probes:
        enabled: true
      show-details: when_authorized
  health:
    mongo:
      enabled: true
```

### Uptime Checks

| Check Name | URL | Frequency | Timeout |
|------------|-----|-----------|---------|
| sync-service-prod-health | https://api.example.com/actuator/health | 1 min | 10s |
| sync-service-prod-api | https://api.example.com/api/v1/ping | 1 min | 10s |

### Alerting Policies

| Alert | Condition | Severity | Notification |
|-------|-----------|----------|--------------|
| High Error Rate | Error rate > 5% for 5 min | Critical | PagerDuty/Slack |
| High Latency | P95 latency > 2s for 10 min | Warning | Slack |
| Instance Scaling | Instances > 8 for 15 min | Info | Email |
| Uptime Failure | 2 consecutive failures | Critical | PagerDuty/Slack |
| MongoDB Connectivity | Connection errors > 0 | Critical | PagerDuty/Slack |

### Tracing Setup

```yaml
# application.yaml
spring:
  cloud:
    gcp:
      trace:
        enabled: true

management:
  tracing:
    sampling:
      probability: 0.1  # 10% sampling in prod
```

---

## 6. FINAL RECOMMENDED ARCHITECTURE

### Component List

| Component | Service | Configuration |
|-----------|---------|---------------|
| Compute | Cloud Run | 1 CPU, 1GB RAM, autoscale 0-10 |
| Database | MongoDB Atlas M10 | 3-node replica set, GCP us-central1 |
| Load Balancer | Global HTTP(S) LB | Managed SSL, Cloud Armor |
| Networking | VPC + Serverless Connector | 10.0.0.0/16 CIDR |
| Secrets | Secret Manager | 4-5 secrets per environment |
| Logging | Cloud Logging | 30-day retention |
| Monitoring | Cloud Monitoring | Custom dashboard + alerts |
| CI/CD | Cloud Build | Container build and deploy |
| Container Registry | Artifact Registry | Docker images |

### Request Flow (Production)

```
1. Client sends HTTPS request to api.example.com
2. DNS resolves to Cloud Load Balancer IP
3. Load Balancer terminates SSL, applies Cloud Armor rules
4. Request forwarded to Cloud Run (internal network)
5. Cloud Run instance authenticates with Secret Manager
6. Service retrieves MongoDB URI from secret
7. Request processed, MongoDB queried via VPC peering
8. Response returned through same path
9. Metrics/logs automatically sent to Cloud Monitoring/Logging
```

### Security Controls Summary

| Control | Implementation |
|---------|----------------|
| Network Isolation | VPC + private ingress |
| TLS Everywhere | Managed certificates, Atlas TLS |
| Secret Management | Secret Manager + IAM |
| Identity | Service accounts, least privilege |
| WAF | Cloud Armor on load balancer |
| Audit | Cloud Audit Logs enabled |
| Data Encryption | At rest (GCP/Atlas default) |

### Scaling Behavior

| Traffic Level | Cloud Run Instances | MongoDB Tier | Monthly Cost Est. |
|--------------|---------------------|--------------|-------------------|
| Development | 0-1 | M0 (Free) | ~$20 |
| Low (1K req/day) | 0-2 | M10 | ~$100 |
| Medium (100K req/day) | 1-5 | M10 | ~$150 |
| High (1M req/day) | 3-10 | M20 | ~$300 |

### Cost Breakdown (Production - Medium Traffic)

| Service | Monthly Cost |
|---------|--------------|
| Cloud Run | $30-50 |
| MongoDB Atlas M10 | $60 |
| Load Balancer | $20 |
| VPC Connector | $7 |
| Secret Manager | $1 |
| Cloud Logging (5GB) | $2.50 |
| Cloud Monitoring | Free tier |
| Artifact Registry | $1 |
| **Total** | **~$120-140/month** |

---

## 7. BONUS MATERIALS

### ASCII Architecture Diagram

```
                                   PRODUCTION ARCHITECTURE
    
                                    +------------------+
                                    |    Internet      |
                                    +--------+---------+
                                             |
                                    +--------v---------+
                                    |   Cloud DNS      |
                                    | api.example.com  |
                                    +--------+---------+
                                             |
                              +--------------v---------------+
                              |   Global HTTP(S) Load       |
                              |   Balancer                  |
                              |   - Managed SSL Cert        |
                              |   - Cloud Armor (WAF)       |
                              +--------------+---------------+
                                             |
    +------------------------------------------------------ GCP Project --------+
    |                                        |                                   |
    |                           +------------v-------------+                     |
    |                           |      sync-service-vpc    |                     |
    |                           |      (10.0.0.0/16)       |                     |
    |                           +------------+-------------+                     |
    |                                        |                                   |
    |      +----------------+    +-----------v------------+    +-------------+   |
    |      |                |    |                        |    |             |   |
    |      | Secret Manager |<---+    Cloud Run           +<-->| Cloud       |   |
    |      | - mongodb-uri  |    |    sync-service        |    | Logging     |   |
    |      | - api-keys     |    |    (0-10 instances)    |    | Monitoring  |   |
    |      |                |    |                        |    | Trace       |   |
    |      +----------------+    +-----------+------------+    +-------------+   |
    |                                        |                                   |
    |                           +------------v-------------+                     |
    |                           |   Serverless VPC         |                     |
    |                           |   Connector              |                     |
    |                           +------------+-------------+                     |
    |                                        |                                   |
    +----------------------------------------|-----------------------------------+
                                             |
                                    VPC Peering (Private)
                                             |
                              +--------------v---------------+
                              |      MongoDB Atlas           |
                              |      M10 Replica Set         |
                              |      (GCP us-central1)       |
                              +------------------------------+
```

### Terraform Module/Folder Structure

```
terraform/
|-- modules/
|   |-- cloud-run/
|   |   |-- main.tf          # Cloud Run service resource
|   |   |-- variables.tf     # Input variables
|   |   |-- outputs.tf       # Service URL, etc.
|   |   |-- iam.tf           # Service account bindings
|   |
|   |-- networking/
|   |   |-- main.tf          # VPC, subnets, VPC connector
|   |   |-- firewall.tf      # Firewall rules
|   |   |-- outputs.tf       # VPC ID, connector ID
|   |
|   |-- load-balancer/
|   |   |-- main.tf          # LB, NEG, backend service
|   |   |-- ssl.tf           # Managed certificate
|   |   |-- cloud-armor.tf   # WAF policies
|   |   |-- outputs.tf       # External IP
|   |
|   |-- secrets/
|   |   |-- main.tf          # Secret Manager secrets
|   |   |-- iam.tf           # Access policies
|   |   |-- outputs.tf       # Secret IDs
|   |
|   |-- monitoring/
|       |-- main.tf          # Dashboard, uptime checks
|       |-- alerts.tf        # Alerting policies
|       |-- log-metrics.tf   # Log-based metrics
|
|-- environments/
|   |-- qa/
|   |   |-- main.tf          # Module calls with qa values
|   |   |-- terraform.tfvars # QA-specific variables
|   |   |-- backend.tf       # QA state backend
|   |
|   |-- staging/
|   |   |-- main.tf
|   |   |-- terraform.tfvars
|   |   |-- backend.tf
|   |
|   |-- prod/
|       |-- main.tf
|       |-- terraform.tfvars
|       |-- backend.tf
|
|-- shared/
|   |-- providers.tf         # GCP provider config
|   |-- versions.tf          # Terraform version constraints
|   |-- variables.tf         # Common variables
|
|-- README.md
|-- Makefile                  # Common commands
```

### Environment Separation Approach

| Aspect | QA | Staging | Prod |
|--------|-----|---------|------|
| **GCP Project** | sync-service-qa | sync-service-staging | sync-service-prod |
| **Cloud Run Min Instances** | 0 | 0 | 1 |
| **Cloud Run Max Instances** | 2 | 5 | 10 |
| **MongoDB Tier** | M0 (Free) | M10 | M10/M20 |
| **Load Balancer** | Optional (direct Cloud Run URL) | Yes | Yes |
| **Cloud Armor** | Disabled | Enabled (log only) | Enabled (block) |
| **Logging Retention** | 7 days | 14 days | 30 days |
| **Alerting** | Slack only | Slack | PagerDuty + Slack |
| **Secret Access** | Dev team | DevOps team | Prod service account only |
| **DNS** | qa.sync.internal | staging.api.example.com | api.example.com |

**Isolation Strategy:**
- Separate GCP projects per environment (recommended)
- Separate MongoDB Atlas projects (or clusters)
- Separate VPCs (no peering between envs)
- Separate service accounts
- Environment-specific Terraform state files

### Top 5 Risks and Mitigations

| # | Risk | Impact | Probability | Mitigation |
|---|------|--------|-------------|------------|
| 1 | **Cold Start Latency** | User experience degradation, timeout errors | Medium | Set min-instances=1 for prod; use Spring Boot native image or optimize startup; implement client-side retry |
| 2 | **MongoDB Connection Limits** | Service outages under load | Medium | Configure connection pooling in Spring (max 50-100 connections); monitor Atlas connection metrics; scale MongoDB tier if needed |
| 3 | **Secret Exposure** | Security breach, data leak | Low | Never log secrets; use IAM conditions; enable audit logs; rotate secrets quarterly; use Secret Manager versions |
| 4 | **Vendor Lock-in** | Migration difficulty, cost increases | Low | Use standard Docker containers; abstract MongoDB access with repositories; document infrastructure; keep Terraform modular |
| 5 | **Cost Overrun** | Budget exceeded | Medium | Set billing alerts at 50%, 80%, 100% of budget; configure Cloud Run max instances; use committed use discounts for sustained workloads; review costs weekly initially |

### Additional Operational Recommendations

**Deployment Pipeline (Cloud Build):**
```yaml
# cloudbuild.yaml
steps:
  # Build
  - name: 'gcr.io/cloud-builders/docker'
    args: ['build', '-t', 'gcr.io/$PROJECT_ID/sync-service:$COMMIT_SHA', '.']
  
  # Push
  - name: 'gcr.io/cloud-builders/docker'
    args: ['push', 'gcr.io/$PROJECT_ID/sync-service:$COMMIT_SHA']
  
  # Deploy
  - name: 'gcr.io/cloud-builders/gcloud'
    args:
      - 'run'
      - 'deploy'
      - 'sync-service'
      - '--image=gcr.io/$PROJECT_ID/sync-service:$COMMIT_SHA'
      - '--region=us-central1'
      - '--platform=managed'
```

**Recommended Startup Timeline:**
1. Week 1: Set up GCP project, VPC, basic Cloud Run deployment
2. Week 2: MongoDB Atlas setup, VPC peering, secrets
3. Week 3: Load balancer, SSL, Cloud Armor
4. Week 4: Monitoring, alerting, documentation
5. Ongoing: Optimize, add staging/prod environments

---

## Summary

This architecture provides:

- **Simplicity**: Cloud Run eliminates infrastructure management
- **Security**: Private networking, managed secrets, WAF protection
- **Cost Efficiency**: Scale-to-zero for non-prod, ~$120-140/month for production
- **Reliability**: Managed services, automatic failover, built-in HA
- **Observability**: Full GCP-native logging, monitoring, and tracing

The design prioritizes operational simplicity and cost-consciousness while maintaining production-grade security and reliability standards appropriate for a startup.
