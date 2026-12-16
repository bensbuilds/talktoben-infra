---
name: talktoben-infra
description: >-
  Standards and workflows for TalkToBen Terraform (talktoben-infra). Use when
  editing live/prod or bootstrap Terraform, ECR, GitHub OIDC IAM, Route 53/ACM,
  Secrets Manager metadata, the knowledge bucket, ECS Express services, CI for
  terraform fmt/validate/plan, or the infra README.
---

# TalkToBen infra skill

## Hard rules

1. **Long-lived only** — this repo owns state backend, ECR, deploy IAM, DNS/TLS, secret *resources* (not values), knowledge bucket shape, and Express *service identity*. App image digests and per-deploy env stay in each service repo’s GitHub Actions.
2. **Never commit** secret values, knowledge Markdown, or `.tfstate` / plan binaries.
3. **Existing prod** — prefer `terraform import` + a clean `plan` before `apply`.
4. **No Express destroy** — do not `terraform destroy` ECS Express services. Deletion drains and removes Express-managed edge infra. Keep `lifecycle.prevent_destroy = true` on those resources.
5. **Provider pin** — `hashicorp/aws` must stay `>= 6.23.0, < 7.0.0` when touching `aws_ecs_express_gateway_service`.
6. **Docs** — when ownership of a resource moves into this repo (or hosts/deploy facts change), update visitor/operator docs in the same effort. Follow the `portfolio-docs` skill.

## Layout and phases

| Path | Purpose |
| --- | --- |
| `bootstrap/` | Phase 0: S3 remote state bucket (apply once, local state) |
| `live/prod/` | Phase 1+: production resources and imports |

1. **Phase 0** — remote state (`bootstrap/`).
2. **Phase 1** — ECR, GitHub Actions OIDC role, ACM, Route 53 zone, OpenAI secret resource, knowledge bucket.
3. **Phase 2** — ECS Express services with `lifecycle.ignore_changes` on `primary_container` so Actions keep rolling images.
4. **Phase 3** — Route 53 aliases; Angular S3 + CloudFront + OAC + SPA function + us-east-1 ACM. `docs.talktoben.ai` uses that same static shape (no SPA function) and is applied: bucket `talktoben-docs-site-prod`, CloudFront `EEK1QAGF60WM6`, OAC, us-east-1 cert, A/AAAA aliases, bucket policy, and the main-only deploy role.
5. **Phase 4** — GitHub Actions OIDC inline policies (ECR/Express + Angular).
6. **Phase 5** — OIDC trust subjects (plain + node-id; Angular and the API reference stay main-only).
7. **Phase 6** — CI plan role + `terraform plan` on PRs; ALB custom-domain overlays; S3 `use_lockfile`.
8. **Phase 7** — Approved apply workflow (Environment `production`, `environment:production` OIDC apply role); drop DynamoDB locks.
9. **Rate limits** — applied: DynamoDB table `talktoben-rate-limit`, task-role `dynamodb:UpdateItem`, and a regional WAF web ACL on the Express ALB. API deploys set `RATE_LIMIT_TABLE`. The OpenAI project hard cap stays in the OpenAI dashboard.
10. **DNS hardening** — CAA allows Amazon CAs. DNSSEC signing uses a us-east-1 ECC P-256 key. Publishing the DS record at the registrar is a separate step. Express AAAA aliases stay off while the shared ALB is `ipv4`.

Account `513594860898`, region `us-east-2`.

## Ownership split

| Owner | Responsibilities |
| --- | --- |
| **This repo** | ECR repos, OIDC deploy role, DNS/ACM, secret ARNs, bucket existence/policy shape, Express service identity (roles, CPU/memory, health path, network, scaling baselines) |
| **App deploy workflows** | Build/push image, `update-express-gateway-service` / S3 sync, `CONTENT_REVISION` |
| **ECS Express** | Shared ALB, target groups, Express-managed security groups and scaling |

Changing `infrastructure_role_arn` or `service_name` on an Express service forces replacement — never against production without a cutover plan.

## Local checks

From each touched root (`bootstrap` and/or `live/prod`):

```powershell
terraform fmt -check -recursive
terraform init -backend=false   # CI; use full init with backend for plan
terraform validate
```

For real plans (needs AWS creds; use `signing-in-to-aws` if missing):

```powershell
Set-Location live\prod
terraform init
terraform plan
```

Review the plan for unexpected destroys before any `apply`. Apply is manual (or a later approved workflow) — CI does not apply.

## CI

`.github/workflows/terraform.yml` runs `fmt -check`, `validate`, and AWS `plan` on PRs (Terraform 1.17.x, plan-only OIDC role). `.github/workflows/terraform-apply.yml` runs environment-gated apply on `workflow_dispatch` (`environment:production` apply role; confirm `apply-prod`). Do not auto-apply on every push to `main`.

## Which AWS skill to load

| Touching | Also load |
| --- | --- |
| ECR / ECS Express | `aws-containers` |
| GitHub OIDC role, task/infra roles, policies | `aws-iam` |
| Route 53, ACM, later CloudFront | `aws-networking` |
| Knowledge or state buckets | `aws-storage` |
| Auth failures on plan/apply | `signing-in-to-aws` |

Do not use `aws-cdk` or `aws-cloudformation` as the primary guide here — this stack is Terraform.

## PRs and docs

- Use `.github/pull_request_template.md`. Tick a test box only after running that check.
- In Notes: say when merge implies a manual `apply`, import order, or Express cutover risk.
- Cross-repo map and PR conventions: `talktoben` skill.
- Operator facts for this repo live in `README.md`. When infra ownership changes what Under the Hood or app deploy docs say, update those owning files per `portfolio-docs`.

## Related

- Rule: `.cursor/rules/talktoben-infra.mdc`
- Cross-repo: `talktoben`, `portfolio-docs`
- Apps: `talktoben.ai`, `talktoben-ui-angular`, `talktoben-api-go`, `talktoben-api-python`, private `talktoben-knowledge`
