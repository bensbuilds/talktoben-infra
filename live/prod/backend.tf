terraform {
  backend "s3" {
    bucket       = "talktoben-terraform-state-513594860898-us-east-2"
    key          = "prod/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
