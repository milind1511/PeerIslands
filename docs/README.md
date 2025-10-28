# Operations Guide

This guide walks through provisioning the infrastructure, understanding the CI/CD automation, accessing the running workloads, and interpreting security scans.

## 1. Terraform provisioning

### Prerequisites

- Terraform 1.6.x or later
- Azure CLI 2.58+ with access to the target subscription
- An Azure Storage account and container for remote state (update `infra/terraform/envs/prod/backend.tf` accordingly)
- A service principal or managed identity with `Contributor` on the target resource group and `Storage Blob Data Contributor` on the state account

### Bootstrap steps

1. Create a copy of `infra/terraform/envs/prod/terraform.tfvars.example` and supply environment-specific values (CIDR ranges, AAD group IDs, etc.).
1. Log in to Azure: `az login` and set the desired subscription: `az account set --subscription <SUBSCRIPTION_ID>`.
1. Export credentials for Terraform if you run it locally as a service principal:

  ```powershell
  $Env:ARM_CLIENT_ID="<appId>"
  $Env:ARM_CLIENT_SECRET="<password>"
  $Env:ARM_TENANT_ID="<tenantId>"
  $Env:ARM_SUBSCRIPTION_ID="<subscriptionId>"
  ```

1. Initialise and validate the configuration:

  ```powershell
  cd infra/terraform/envs/prod
  terraform init
  terraform fmt -check
  terraform validate
  ```

1. Review and apply:

  ```powershell
  terraform plan -out=tfplan
  terraform apply tfplan
  ```

### What the Terraform stack creates

- Virtual network with dedicated system, workload, and ingress subnets plus an AKS-focused NSG
- Log Analytics workspace used for cluster telemetry
- Azure Container Registry (ACR) with diagnostics streaming to Log Analytics and public network access disabled by default
- Azure Key Vault with RBAC enabled, purge protection enforced, and network ACLs set to deny by default
- AKS cluster configured as a private cluster, Azure RBAC enabled, OIDC/workload identity enabled, and kubelet identity granted pull access to ACR and Key Vault secrets
- Platform tags applied everywhere for governance and cost tracking

Security-focused defaults include private control plane, restricted NSGs, Azure Policy enforcement on the cluster, diagnostics on critical services, and secrets managed through Key Vault.

## 2. GitHub Actions automation

### Terraform workflow (`terraform-infra.yml`)

- Triggers on pull requests and commits that touch `infra/terraform/**`
- Performs `terraform fmt`, `terraform init`, and `terraform validate`
- Runs Checkov with the policy in `.checkov.yml`, uploads results as SARIF, and blocks the pipeline on high findings
- Produces a Terraform plan artifact for reviewers; merges to `main` trigger an `apply` step gated behind the `production` environment approval
- Optional secret `PROD_TFVARS_B64` can store a base64-encoded tfvars file rendered during the pipeline run

Required GitHub secrets:

- `AZURE_CREDENTIALS` &mdash; JSON from `az ad sp create-for-rbac`
- `PROD_TFVARS_B64` (optional) &mdash; base64 of `terraform.auto.tfvars`

### Application workflow (`app-cicd.yml`)

- Builds both microservice images on every push/PR (no push on PRs)
- On `main`, logs into ACR, pushes versioned (`<sha7>`) and `latest` tags, and deploys to AKS using Kustomize manifests
- Applies monitoring stack via Helm, creates Grafana admin/reporting secrets from GitHub secrets, and ensures the CronJob is scheduled
- Runs smoke checks against intra-cluster service endpoints after rollout

Additional secrets:

- `ACR_NAME`, `ACR_LOGIN_SERVER`
- `AKS_RESOURCE_GROUP`, `AKS_CLUSTER_NAME`
- `GRAFANA_ADMIN_USER`, `GRAFANA_ADMIN_PASSWORD`
- `GRAFANA_BASIC_AUTH_USER`, `GRAFANA_BASIC_AUTH_PASSWORD`
- `REPORT_STORAGE_ACCOUNT`, `REPORT_STORAGE_CONTAINER`, `REPORT_STORAGE_SAS_TOKEN`

## 3. Accessing the environment

### AKS

- Retrieve credentials (admin or RBAC-enabled user):

  ```powershell
  az aks get-credentials -g <resource-group> -n <cluster-name> --admin
  kubectl get nodes -o wide
  ```

- Namespaces: application workloads deploy into `pi-platform`; monitoring components live in `monitoring`.

### Sample application

- Internal service testing:

  ```powershell
  kubectl run tester --rm -i --restart=Never -n pi-platform --image=curlimages/curl -- \
    curl -s http://catalog-service/api/v1/catalog | jq '.items'
  ```

- If an ingress controller is available, update `app/k8s/overlays/prod/ingress.yaml` with your DNS name and TLS secret, then access `https://<host>/catalog` and `/orders`.

### Grafana dashboards

- Forward locally for quick access:

  ```powershell
  kubectl port-forward svc/monitoring-grafana -n monitoring 3000:80
  ```

  Visit `http://localhost:3000`, log in with the credentials stored in the `grafana-admin` secret, and open the **Microservices Observability** dashboard.

### Daily performance report

- The CronJob `grafana-daily-report` runs at 01:00 UTC, renders the dashboard panel via Grafana's image renderer, and uploads the PNG to the container specified in the `grafana-reporting` secret.
- Download the latest report:

  ```powershell
  az storage blob download \
    --account-name <storage_account> \
    --container-name <storage_container> \
    --name service-report-<timestamp>.png \
    --sas-token "<sas_token>" \
    --file ./service-report.png
  ```

- Logs for troubleshooting: `kubectl logs job/<job-name> -n monitoring`.

## 4. Terraform security scanning summary

- Checkov is enforced in CI via `.github/workflows/terraform-infra.yml`; failed policies surface in the GitHub Security tab through SARIF uploads.
- Run locally with `python -m pip install checkov` followed by `checkov -d infra/terraform`.
- Key controls covered: private AKS control plane, ACR anonymous access disabled, Key Vault purge protection enforced, diagnostic settings enabled, Azure Policy enabled on AKS.
- Any deviations introduced in future changes will surface as new Checkov findings; adjust `infra/terraform` or explicitly document justifications in `.checkov.yml` if an exception is required.

## 5. Operational tips

- The kubeconfig output produced by Terraform (`output.aks_kube_config`) is sensitive; store it in Key Vault and rotate local admin credentials afterwards using `az aks rotate-certs`.
- Review Grafana `grafana.ini` in `monitoring/helm/kube-prometheus-stack-values.yaml` to align domain, TLS, and SSO with your environment.
- Update the CronJob schedule or reporting target as needed; all credentials are managed through Kubernetes secrets sourced from pipeline-managed GitHub secrets.
- Use `kubectl top pods -n pi-platform` and the built-in Grafana dashboard for on-demand performance investigations between daily reports.
