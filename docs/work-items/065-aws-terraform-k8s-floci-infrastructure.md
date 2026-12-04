---
id: aws-terraform-k8s-floci-infrastructure
aliases: []
tags:
  - work-items
  - infrastructure
  - terraform
  - kubernetes
  - aws
  - floci
depends_on:
  - order-processor-rebranding-and-sanitization
order: 65
phase: work-items
status: pending
title: Cloud Infrastructure Migration (Render -> Terraform + Kubernetes + AWS/Floci)
---

# Cloud Infrastructure Migration (Render -> Terraform + Kubernetes + AWS/Floci)

## Goal

- [ ] Replace `ops/infra/render/` and all Render-specific infrastructure/CI references with **Terraform on AWS** (`ops/infra/aws/`) and **Kubernetes manifests/Kustomize** (`ops/k8s/`).
- [ ] Integrate **Floci** (`floci.io`, port `4566`) into Docker Compose and Terraform local/CI workflows to emulate AWS services (S3, RDS, Secrets Manager/SSM, SQS) locally without real AWS credentials.
- [ ] Mark legacy Render work-items (`006`–`010`) as superseded/obsolete in `docs/work-items/`.

## Scope

- `ops/infra/render/**` (remove/replace)
- `ops/infra/aws/**` (new Terraform modules and environment stacks: `qa`, `staging`, `prod`, plus `local-floci`)
- `ops/k8s/**` (base + environment overlays for `web`, `worker`, `db-migrate` job, `configmap`, `ingress`)
- `ops/compose/compose.yml`, `ops/scripts/*`, `Makefile`
- `config/storage.yml`, `config/environments/*`
- `docs/work-items/006-*` through `010-*`

## Affected Docs

- `docs/work-items/065-aws-terraform-k8s-floci-infrastructure.md`
- `docs/work-items/index.md`
- `ops/README.md`, `ops/infra/README.md`

## Checklist

- [ ] Remove `ops/infra/render/` and mark `docs/work-items/006` through `010` as `superseded` by `065`.
- [ ] Create `ops/infra/aws/` with Terraform modules for VPC, EKS/Kubernetes cluster, RDS PostgreSQL, S3 (Active Storage), and Secrets Manager / SSM, plus environment roots (`local-floci`, `qa`, `staging`, `prod`).
- [ ] Create `ops/k8s/` with Kustomize base and overlays (`dev`, `qa`, `staging`, `prod`) for Rails `web`, Solid Queue `worker`, migration Jobs, and Ingress/TLS.
- [ ] Add `floci` (`floci/floci:latest`, port `4566`) to `ops/compose/compose.yml` and wire `AWS_ENDPOINT_URL` for local Active Storage S3 + Terraform `tflocal`/provider endpoint testing.
- [ ] Add `make infra/*` and `make k8s/*` targets in `Makefile` (e.g., `infra/init`, `infra/plan`, `infra/apply` against Floci, `k8s/render`).

## Validation

- [ ] `terraform fmt -check -recursive ops/infra/aws` and `terraform validate` pass cleanly across all modules and environments.
- [ ] `terraform apply` against local `floci` provisions emulated AWS resources (S3 bucket, Secrets/SSM, etc.) end-to-end.
- [ ] `kubectl kustomize ops/k8s/overlays/qa` (and `staging`/`prod`) renders valid Kubernetes manifests without errors.
- [ ] Active Storage uploads/downloads work against Floci S3 in local Compose.
