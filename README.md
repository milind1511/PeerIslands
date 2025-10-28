# PeerIslands AKS Reference Stack

This repository provisions a production-like Azure Kubernetes Service (AKS) environment with Terraform, deploys a sample microservice application, and wires in observability and daily reporting. It is designed as a secure baseline that you can tailor to your organisation.

## Repository layout

- `infra/terraform` &mdash; reusable Terraform modules and the production environment definition
- `app/services` &mdash; sample Node.js catalog and orders microservices with Prometheus metrics
- `app/k8s` &mdash; Kustomize manifests for AKS deployments, ingress, autoscaling, and network policies
- `monitoring` &mdash; Helm values for kube-prometheus-stack and a CronJob that exports Grafana reports
- `.github/workflows` &mdash; GitHub Actions pipelines for Terraform governance and application delivery
- `docs` &mdash; operational guidance, pipeline notes, and access instructions

See `docs/README.md` for detailed setup and operations guidance.

## Setup steps

1. Clone the repository and change into the workspace directory.
2. Prepare Azure remote state (resource group, storage account, container) and update `infra/terraform/envs/prod/backend.tf`.
3. Copy `infra/terraform/envs/prod/terraform.tfvars.example` to `terraform.tfvars` and populate environment-specific values (CIDRs, AAD object IDs, SKUs).
4. Run `terraform init`, `terraform validate`, and `terraform plan` inside `infra/terraform/envs/prod`; apply when satisfied with the plan.
5. Provision GitHub secrets described in `docs/README.md`, then allow the `terraform-infra` and `app-cicd` workflows to manage ongoing infrastructure and application releases.

## Assumptions

- You have contributor-level access to the target Azure subscription and can create service principals if needed.
- An Azure Container Registry, AKS cluster, and supporting resources may be created in a single resource group managed by Terraform.
- Private control plane networking, managed identities, and Azure RBAC are acceptable defaults for the organisation.
- GitHub Actions is the CI/CD platform of choice; other systems would require equivalent pipeline adaptations.

## Design decisions

- Split Terraform into composable modules (networking, AKS, ACR, Key Vault, Log Analytics) to simplify reuse across environments.
- Enable AKS private cluster mode, Azure Policy, OIDC/workload identity, and managed identities to minimise credential sprawl.
- Enforce security scanning with Checkov in CI, failing builds on violations and uploading SARIF findings for visibility.
- Package the sample microservices as lightweight Node.js applications with Prometheus metrics, deployed through Kustomize overlays to keep environment-specific changes isolated.
- Install kube-prometheus-stack via Helm with a baked-in dashboard and scheduled Grafana report exports to provide daily CPU/memory/latency insights without manual intervention.
