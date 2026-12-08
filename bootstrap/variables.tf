variable "aws_region" {
  type        = string
  description = "AWS region for the Terraform state bucket."
  default     = "us-east-2"
}

variable "state_bucket_name" {
  type        = string
  description = "Globally unique S3 bucket name for Terraform state."
  default     = "talktoben-terraform-state-513594860898-us-east-2"
}
