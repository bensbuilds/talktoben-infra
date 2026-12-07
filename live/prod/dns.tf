# Hosted zone for talktoben.ai. Alias records live in dns_records.tf.

resource "aws_route53_zone" "talktoben" {
  name    = "talktoben.ai"
  comment = "TalkToBen public site + API"

  lifecycle {
    prevent_destroy = true
  }
}
