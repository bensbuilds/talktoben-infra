# Remote state — enable after bootstrap/ apply succeeds by replacing this
# file's contents with:
#
# terraform {
#   backend "s3" {
#     bucket         = "talktoben-terraform-state-513594860898-us-east-2"
#     key            = "prod/terraform.tfstate"
#     region         = "us-east-2"
#     dynamodb_table = "talktoben-terraform-locks"
#     encrypt        = true
#   }
# }
#
# Then from this directory: terraform init -migrate-state
#
# Until then, Terraform uses local state (gitignored *.tfstate).
