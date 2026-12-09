# talktoben-infra

Terraform for TalkToBen AWS infrastructure.

App image rollouts stay in each service repo’s GitHub Actions workflow (`update-express-gateway-service` / S3 sync). This repo owns **long-lived** resources: state backend, ECR, deploy IAM, DNS/TLS, Secrets Manager metadata, ECS Express service identity, and static hosting for the Angular site and the API reference (S3/CloudFront).

| Piece | Public URL / note |
| --- | --- |
| Next.js UI | [`talktoben.ai`](https://github.com/bensbuilds/talktoben.ai) → ECS Express |
| Angular UI | [`talktoben-ui-angular`](https://github.com/bensbuilds/talktoben-ui-angular) → S3/CloudFront |
| API reference | [`talktoben-openapi`](https://github.com/bensbuilds/talktoben-openapi) `site/` → `https://docs.talktoben.ai` |
| Go API | [`talktoben-api-go`](https://github.com/bensbuilds/talktoben-api-go) |
| Python API | [`talktoben-api-python`](https://github.com/bensbuilds/talktoben-api-python) |
| Knowledge | private `talktoben-knowledge` → S3 |

Account `513594860898`, region `us-east-2`.

## Layout

| Path | Purpose |
| --- | --- |
| [`bootstrap/`](bootstrap/) | Phase 0: S3 remote state bucket (apply once, local state) |
| [`live/prod/`](live/prod/) | Phase 1+: production imports and managed resources |

## Phases

1. **Phase 0** — remote state bucket (`bootstrap/`; locking is S3 `use_lockfile` in `live/prod`).
2. **Phase 1** — ECR, GitHub Actions OIDC role, ACM, Route 53 zone, OpenAI secret *resource* (not values), knowledge bucket.
3. **Phase 2** — import ECS Express services with `lifecycle.ignore_changes` so Actions can keep rolling images.
4. **Phase 3** — Route 53 aliases (Express ALB + Angular CloudFront) and Angular S3/CloudFront/OAC/SPA function.
5. **Phase 4** — GitHub Actions OIDC inline policies (ECR/Express role + Angular deploy role).
6. **Phase 5** — OIDC trust subjects (plain + GitHub node-id; Angular main-only).
7. **Phase 6** — CI `terraform plan` (plan-only OIDC role), ALB custom-domain overlays, S3 `use_lockfile` state locking.
8. **Phase 7** — Approved `terraform apply` on `main` (GitHub Environment `production`) + remove unused DynamoDB lock table.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.5 (CI uses ~> 1.17)
- AWS credentials for account `513594860898` (`aws login` or equivalent)
- Do **not** `terraform destroy` Express services in production — Express deletion drains and removes edge infrastructure

## Status

- **Phase 0** applied — state in `talktoben-terraform-state-513594860898-us-east-2` / `prod/terraform.tfstate`, locked with S3 `use_lockfile`.
- **Phase 1** applied — ECR, ACM, Route 53 zone, knowledge bucket, OpenAI secret metadata, and the GitHub OIDC deploy role are in state.
- **Phase 2** applied — `talktoben-web`, `talktoben-api`, and `talktoben-api-python` Express services are in state with `lifecycle.ignore_changes` so GitHub Actions still owns image/env rollouts.
- **Phase 3** applied — Route 53 A/AAAA aliases, Angular bucket/CloudFront/OAC/SPA function, and us-east-1 Angular ACM are in state.
- **Phase 4** applied — `talktoben-gha-ecr` and Angular website deploy inline policies are in state.
- **Phase 5** applied — OIDC trust allows plain `repo:bensbuilds/…` **and** GitHub node-id subjects. Angular stays main-only. Smoke: `.github/workflows/oidc-assume-smoke.yml`.
- **Phase 6** applied — plan-only role `talktoben-github-actions-terraform-plan`; ALB listener cert + host rules (forward `action` ignored for Express canaries); state locking via S3 `use_lockfile`.
- **Phase 7** applied — apply role `talktoben-github-actions-terraform-apply` (OIDC `environment:production` subjects) + workflow `terraform-apply.yml` gated by Environment `production` and confirm `apply-prod`. Legacy DynamoDB lock table removed.
- **Rate limits** applied — DynamoDB table `talktoben-rate-limit`, `dynamodb:UpdateItem` on `talktoben-api-task-role`, and regional WAF web ACL `talktoben-api` on the Express ALB. API deploys set `RATE_LIMIT_TABLE` to that table name. Set a monthly hard limit on the OpenAI project in the OpenAI dashboard. Terraform does not manage that cap.
- **API reference** (`docs.talktoben.ai`) is defined beside the Angular site: private bucket, CloudFront, us-east-1 ACM with DNS validation, A/AAAA aliases, and a main-only deploy role for `talktoben-openapi`. The approved apply created the rate-limit resources, then stopped on `aws_cloudfront_distribution.docs`: AWS refused a new CloudFront distribution until the account is verified (Support request, error `AccessDenied` / “account must be verified before you can add new CloudFront resources”). The distribution, `docs` A/AAAA records, docs bucket policy, and docs deploy role policy are still not applied. After a later apply succeeds, set `AWS_ROLE_ARN`, `S3_BUCKET`, `CLOUDFRONT_DISTRIBUTION_ID`, and `AWS_REGION` on that repo from the new outputs.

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
| **This repo** | ECR repos, OIDC roles, DNS/ACM, secret ARNs, knowledge + Angular + API reference bucket shape, Express *service* identity, CloudFront distribution identity, ALB custom-domain overlays |
| **App deploy workflows** | Build/push image, `update-express-gateway-service` / Angular and docs S3 sync + invalidation, `CONTENT_REVISION` |
| **ECS Express** | Shared ALB, target groups, Express-managed security groups and scaling |

## CI

PRs run `terraform fmt -check`, `validate`, and AWS `terraform plan` on `live/prod` (OIDC role `talktoben-github-actions-terraform-plan`). Plan output is commented on the PR.

Approved apply: workflow **Terraform apply** (`workflow_dispatch`, confirm `apply-prod`) uses Environment `production` and OIDC role `talktoben-github-actions-terraform-apply` (trusts `environment:production` subjects). For a solo maintainer, the `apply-prod` confirm is enough of a gate; required Environment reviewers are optional.
