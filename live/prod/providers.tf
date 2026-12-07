provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "talktoben"
      ManagedBy = "terraform"
      Stack     = "prod"
    }
  }
}

# Express imports: avoid tag-only UpdateExpressGatewayService canaries from
# provider default_tags. Tag Express services explicitly later if desired.
provider "aws" {
  alias  = "express"
  region = var.aws_region
}
