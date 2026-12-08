# talktoben-infra

Terraform for TalkToBen AWS infrastructure.

App image rollouts stay in each service repo’s GitHub Actions workflow (`update-express-gateway-service` / S3 sync). This repo owns **long-lived** resources: state backend, ECR, deploy IAM, DNS/TLS, Secrets Manager metadata, ECS Express service identity, and Angular static hosting (S3/CloudFront).

| Piece | Public URL / note |
| --- | --- |
| Next.js UI | [`talktoben.ai`](https://github.com/bensbuilds/talktoben.ai) → ECS Express |
| Angular UI | [`talktoben-ui-angular`](https://github.com/bensbuilds/talktoben-ui-angular) → S3/CloudFront |
| Go API | [`talktoben-api-go`](https://github.com/bensbuilds/talktoben-api-go) |
| Python API | [`talktoben-api-python`](https://github.com/bensbuilds/talktoben-api-python) |
| Knowledge | private `talktoben-knowledge` → S3 |

Account `513594860898`, region `us-east-2`.

## Layout

| Path | Purpose |
| --- | --- |
| [`bootstrap/`](bootstrap/) | Phase 0: S3 + DynamoDB remote state (apply once, local state) |
| [`live/prod/`](live/prod/) | Phase 1+: production imports and managed resources |

## Phases

1. **Phase 0** — remote state bucket + lock table (`bootstrap/`).
2. **Phase 1** — ECR, GitHub Actions OIDC role, ACM, Route 53 zone, OpenAI secret *resource* (not values), knowledge bucket.
3. **Phase 2** — import ECS Express services with `lifecycle.ignore_changes` so Actions can keep rolling images.
4. **Phase 3** — Route 53 aliases (Express ALB + Angular CloudFront) and Angular S3/CloudFront/OAC/SPA function.
5. **Phase 4** — GitHub Actions OIDC inline policies (ECR/Express role + Angular deploy role).
6. **Phase 5** — Normalize OIDC trust to plain `repo:org/name` subjects (Angular remains main-only).
7. **Later** — optional ALB custom-domain overlays; enable CI `terraform plan` via OIDC.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.5 (CI uses ~> 1.17)
- AWS credentials for account `513594860898` (`aws login` or equivalent)
- Do **not** `terraform destroy` Express services in production — Express deletion drains and removes edge infrastructure

## Status

- **Phase 0** applied — state in `talktoben-terraform-state-513594860898-us-east-2` / `prod/terraform.tfstate`, locks via `talktoben-terraform-locks`.
- **Phase 1** applied — ECR, ACM, Route 53 zone, knowledge bucket, OpenAI secret metadata, and the GitHub OIDC deploy role are in state.
- **Phase 2** applied — `talktoben-web`, `talktoben-api`, and `talktoben-api-python` Express services are in state with `lifecycle.ignore_changes` so GitHub Actions still owns image/env rollouts.
- **Phase 3** applied — Route 53 A/AAAA aliases, Angular bucket/CloudFront/OAC/SPA function, and us-east-1 Angular ACM are in state.
- **Phase 4** applied — `talktoben-gha-ecr` and Angular website deploy inline policies are in state.
- **Phase 5** applied — OIDC trust uses plain `repo:bensbuilds/…` subjects (no node-id duplicates); Angular stays `ref:refs/heads/main`. Pre-change trusts saved under `docs/rollback-oidc-trust-*.json`. Smoke: `.github/workflows/oidc-assume-smoke.yml`.

## Bootstrap (already done for prod)

```powershell
Set-Location bootstrap
terraform init
terraform apply
```

`live/prod/backend.tf` already points at the S3 backend.

## Day-to-day (`live/prod`)

```powershell
Set-Location live\prod
terraform init
terraform plan
```

Image digests and per-deploy env stay owned by app workflows (`lifecycle.ignore_changes` on `primary_container`).

## Ownership split

| Owner | Responsibilities |
| --- | --- |
| **This repo** | ECR repos, OIDC deploy role, DNS/ACM, secret ARNs, knowledge + Angular bucket shape, Express *service* identity, CloudFront distribution identity |
| **App deploy workflows** | Build/push image, `update-express-gateway-service` / Angular S3 sync + invalidation, `CONTENT_REVISION` |
| **ECS Express** | Shared ALB, target groups, Express-managed security groups and scaling |

## CI

PRs run `terraform fmt -check` and `validate` on `bootstrap` and `live/prod` (no apply). An AWS `plan` job is prepared in the workflow but not enabled yet. Apply is manual or a later approved workflow.
