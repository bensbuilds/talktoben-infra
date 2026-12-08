# Bootstrap (Phase 0)

Creates the S3 bucket (and legacy DynamoDB lock table) used by `live/prod`.

`live/prod` now locks with S3 `use_lockfile`. The DynamoDB table remains for rollback only — do not destroy the state bucket.

This directory keeps **local** state on purpose (chicken-and-egg). After the first successful apply, do not destroy these resources.

```powershell
terraform init
terraform plan
terraform apply
```

Then uncomment the `backend "s3"` block in [`../live/prod/backend.tf`](../live/prod/backend.tf) and run `terraform init -migrate-state` there.
