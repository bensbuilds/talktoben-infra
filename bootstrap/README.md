# Bootstrap (Phase 0)

Creates the S3 bucket used by `live/prod` remote state (`use_lockfile`).

This directory keeps **local** state on purpose (chicken-and-egg). After the first successful apply, do not destroy the state bucket.

```powershell
terraform init
terraform plan
terraform apply
```

`live/prod/backend.tf` already points at this bucket with `use_lockfile = true`.
