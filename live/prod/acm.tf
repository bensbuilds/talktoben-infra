# Existing certificate for the Express ALB (us-east-2).
# Angular/CloudFront may use a separate us-east-1 cert — not managed here yet.
# After first `terraform plan`, adjust SANs if AWS shows drift.

resource "aws_acm_certificate" "talktoben" {
  domain_name = "talktoben.ai"

  subject_alternative_names = [
    "api.talktoben.ai",
    "www.talktoben.ai",
  ]

  validation_method = "DNS"

  tags = {
    project = "talktoben"
  }

  lifecycle {
    prevent_destroy = true
  }
}
