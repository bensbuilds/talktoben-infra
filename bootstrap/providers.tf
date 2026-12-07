provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "talktoben"
      ManagedBy = "terraform"
      Stack     = "bootstrap"
    }
  }
}
