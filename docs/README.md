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

### End-to-end provisioning runbook

Follow these steps the first time you stand up the environment:

#### Step 1: Prepare remote state

- Create a control resource group: `az group create -n <state-rg> -l <location>`.
- Create the storage account and container:

  ```powershell
  az storage account create -n <stateaccount> -g <state-rg> -l <location> --sku Standard_LRS --kind StorageV2
  az storage container create -n tfstate --account-name <stateaccount> --auth-mode login
  ```

- Update `infra/terraform/envs/prod/backend.tf` with the resource group, account, and container names.

#### Step 2: Create the Terraform identity (optional when using Azure login)

```powershell
az ad sp create-for-rbac \
  --name http://pi-terraform \
  --role Contributor \
  --scopes /subscriptions/<subscriptionId>/resourceGroups/<target-rg>

az role assignment create \
  --assignee <appId> \
  --role "Storage Blob Data Contributor" \
  --scope /subscriptions/<subscriptionId>/resourceGroups/<state-rg>/providers/Microsoft.Storage/storageAccounts/<stateaccount>
```

Capture the `appId`, `password`, and `tenant`. Export them as `ARM_*` variables before running Terraform (see bootstrap steps).

#### Step 3: Populate configuration values

- Copy the example tfvars file and provide:
  - Address space and subnet CIDRs
  - Azure AD group/object IDs for AKS admin and developer access
  - SKUs for AKS node pools, Key Vault, and Log Analytics
  - Optional IP ranges for API server authorized networks
- Store secrets such as GitOps PATs or SP credentials in Azure Key Vault; reference the vault in your tfvars instead of embedding sensitive values plaintext.

#### Step 4: Execute Terraform locally or via the `terraform-infra` workflow

- Run `terraform plan` locally for the first deployment.
- After the initial apply, switch to the GitHub Action to enforce policy and approvals. Provide the base64-encoded tfvars (`PROD_TFVARS_B64`) if you want CI to render the same configuration.

#### Step 5: Seed application and monitoring secrets

- Create the GitHub secrets listed in the application workflow section.
- Generate strong credentials for Grafana; the workflow will render them into Kubernetes secrets during deploys.

#### Step 6: Trigger pipeline-backed deployment

- Merge your Terraform changes to `main`; the action applies infrastructure changes subject to required approvals.
- Push application changes to `main`; the `app-cicd` workflow builds, pushes, and deploys the microservices plus monitoring stack.

#### Step 7: Verify the environment

- Confirm AKS connectivity: `az aks get-credentials` and `kubectl get nodes -o wide`.
- Check workloads: `kubectl get pods -n pi-platform` and ensure pods reach `Running`.
- Validate monitoring: port-forward Grafana and open the Microservices Observability dashboard.
- Inspect the `grafana-daily-report` CronJob logs after the first scheduled run to confirm report uploads.

#### Step 8: Document and hand off

- Capture tenant-specific IDs in a secure runbook.
- Store Terraform state access credentials and Grafana admin credentials in Key Vault for future operators.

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
