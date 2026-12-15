# Public DNS aliases for Express ALB hosts and the Angular CloudFront distribution.
# ACM DNS validation CNAMEs stay out of Terraform (cert lifecycle owns them).

locals {
  # Shared Express Mode ALB (us-east-2). Hosted zone ID is the regional ELB zone.
  express_alb_dns_name = "dualstack.ecs-express-gateway-alb-d48a26e6-1513392246.us-east-2.elb.amazonaws.com"
  express_alb_zone_id  = "Z3AADJGX6KTTL2"
  cloudfront_zone_id   = "Z2FDTNDATAQYW2"

  alb_alias_records = {
    apex = {
      name                   = "talktoben.ai"
      evaluate_target_health = true
    }
    www = {
      name                   = "www.talktoben.ai"
      evaluate_target_health = true
    }
    api = {
      name                   = "api.talktoben.ai"
      evaluate_target_health = true
    }
    api_python = {
      name                   = "api.python.talktoben.ai"
      evaluate_target_health = false
    }
  }
}

resource "aws_route53_record" "alb_a" {
  for_each = local.alb_alias_records

  zone_id = aws_route53_zone.talktoben.zone_id
  name    = each.value.name
  type    = "A"

  alias {
    name                   = local.express_alb_dns_name
    zone_id                = local.express_alb_zone_id
    evaluate_target_health = each.value.evaluate_target_health
  }

  lifecycle {
    # Off so this apply can delete the retired site alias.
    # Turn prevent_destroy back on after that apply.
    prevent_destroy = false
  }
}

resource "aws_route53_record" "alb_aaaa" {
  for_each = local.alb_alias_records

  zone_id = aws_route53_zone.talktoben.zone_id
  name    = each.value.name
  type    = "AAAA"

  alias {
    name                   = local.express_alb_dns_name
    zone_id                = local.express_alb_zone_id
    evaluate_target_health = each.value.evaluate_target_health
  }

  lifecycle {
    # Off so this apply can delete the retired site alias.
    # Turn prevent_destroy back on after that apply.
    prevent_destroy = false
  }
}

resource "aws_route53_record" "angular_a" {
  zone_id = aws_route53_zone.talktoben.zone_id
  name    = "angular.talktoben.ai"
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.angular.domain_name
    zone_id                = local.cloudfront_zone_id
    evaluate_target_health = false
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_route53_record" "docs_a" {
  zone_id = aws_route53_zone.talktoben.zone_id
  name    = local.docs_hostname
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.docs.domain_name
    zone_id                = local.cloudfront_zone_id
    evaluate_target_health = false
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_route53_record" "docs_aaaa" {
  zone_id = aws_route53_zone.talktoben.zone_id
  name    = local.docs_hostname
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.docs.domain_name
    zone_id                = local.cloudfront_zone_id
    evaluate_target_health = false
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_route53_record" "angular_aaaa" {
  zone_id = aws_route53_zone.talktoben.zone_id
  name    = "angular.talktoben.ai"
  type    = "AAAA"

  alias {
    name                   = aws_cloudfront_distribution.angular.domain_name
    zone_id                = local.cloudfront_zone_id
    evaluate_target_health = false
  }

  lifecycle {
    prevent_destroy = true
  }
}
