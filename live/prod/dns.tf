# Hosted zone for talktoben.ai. Alias/CNAME records that point at the Express ALB
# or CloudFront are imported in a follow-up once we confirm live values with AWS CLI.
# Managing only the zone first avoids fighting Express-owned listener rules.

resource "aws_route53_zone" "talktoben" {
  name = "talktoben.ai"

  lifecycle {
    prevent_destroy = true
  }
}
