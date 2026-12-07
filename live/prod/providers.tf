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

# CloudFront ACM certificates must live in us-east-1.
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = {
      Project   = "talktoben"
      ManagedBy = "terraform"
      Stack     = "prod"
    }
  }
}
