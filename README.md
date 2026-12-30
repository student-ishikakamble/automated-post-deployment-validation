# Automated Post-Deployment Validation & Monitoring

A DevOps project that automates post-deployment validation, monitors application health, checks dependencies, and collects application metrics and Docker container logs.

## Project Overview

This project demonstrates how to validate an application after deployment and monitor its performance using open-source DevOps tools.

It includes:
- FastAPI application with health and readiness endpoints.
- Docker and Docker Compose for containerization.
- PostgreSQL and Redis dependency checks.
- NGINX reverse proxy.
- Automated deployment validation and rollback scripts.
- Prometheus for metrics collection.
- Grafana for monitoring dashboards.
- Loki and Grafana Alloy for centralized Docker log collection.
- GitHub Actions for CI automation.

## Architecture

```text
                 Users
                   |
                   v
              NGINX Proxy
              Port 8080
                   |
                   v
             FastAPI App
              Port 8000
              /   |   \
             /    |    \
            v     v     v
       PostgreSQL Redis Prometheus
                       |
                       v
                    Grafana
                   Port 3000

Docker Containers
       |
       v
  Grafana Alloy
       |
       v
      Loki
       |
       v
    Grafana
```

## Technology Stack

| Category | Tools |
|---|---|
| Application | Python, FastAPI |
| Containers | Docker, Docker Compose |
| Reverse Proxy | NGINX |
| Database | PostgreSQL |
| Cache | Redis |
| CI | GitHub Actions |
| Metrics | Prometheus |
| Dashboards | Grafana |
| Logs | Loki, Grafana Alloy |
| Testing | Pytest |
| Scripting | Bash |

## Project Features

### 1. Application Health Checks

- `/` – Application information.
- `/health` – Checks application health.
- `/ready` – Checks PostgreSQL and Redis connectivity.
- `/metrics` – Exposes Prometheus metrics.
- `/test-error` – Generates a test error log entry.

### 2. Containerization

- Dockerfile for building the FastAPI application image.
- Docker Compose for managing multiple services.
- Health checks and restart policies.
- Persistent volumes for application data and monitoring services.

### 3. Post-Deployment Validation

The validation script checks:
- Container status.
- Application health.
- Container restart count.
- CPU and memory usage.
- Application logs.
- Application readiness.

### 4. Automated Rollback

A rollback script is available to restore the stable application container if deployment validation fails.

### 5. Monitoring

Prometheus collects application and system metrics.

Grafana dashboards monitor:
- Total API requests.
- API request rate.
- P95 API response time.
- Application memory usage.
- Application CPU usage.
- HTTP 5xx error rate.

### 6. Centralized Logging

Grafana Alloy discovers Docker containers and forwards their logs to Loki.

Grafana Explore is used to search and filter container logs.

### 7. CI Pipeline

GitHub Actions automates:
- Python dependency installation.
- Pytest execution.
- Docker image build validation.

## Run the Project

Clone the repository:

```bash
git clone https://github.com/student-ishikakamble/automated-post-deployment-validation.git

cd automated-post-deployment-validation
```

Start all services:

```bash
docker compose up -d --build
```

Check containers:

```bash
docker compose ps
```

Run tests:
