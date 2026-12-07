output "state_bucket" {
  description = "S3 bucket for Terraform state (use in live/prod backend)."
  value       = aws_s3_bucket.terraform_state.bucket
}

output "lock_table" {
  description = "DynamoDB table for Terraform state locking."
  value       = aws_dynamodb_table.terraform_locks.name
}

output "aws_region" {
  description = "Region where the backend resources live."
  value       = var.aws_region
}
