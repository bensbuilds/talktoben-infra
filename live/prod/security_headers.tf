# Baseline response headers for the static CloudFront sites.
# /embed stays frameable so whoisben.dev and other parents can embed the chat.
# The full page and the API reference stay self-framed.

locals {
  security_permissions_policy = "camera=(), microphone=(), geolocation=()"
}

resource "aws_cloudfront_response_headers_policy" "angular" {
  name    = "talktoben-angular-baseline"
  comment = "HSTS and framing policy for the Angular full page"

  security_headers_config {
    strict_transport_security {
      access_control_max_age_sec = 31536000
      include_subdomains         = true
      preload                    = false
      override                   = true
    }

    content_type_options {
      override = true
    }

    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }

    content_security_policy {
      content_security_policy = "frame-ancestors 'self'"
      override                = true
    }
  }

  custom_headers_config {
    items {
      header   = "Permissions-Policy"
      override = true
      value    = local.security_permissions_policy
    }
  }
}

resource "aws_cloudfront_response_headers_policy" "angular_embed" {
  name    = "talktoben-angular-embed"
  comment = "Same baseline headers, with framing open for the embed route"

  security_headers_config {
    strict_transport_security {
      access_control_max_age_sec = 31536000
      include_subdomains         = true
      preload                    = false
      override                   = true
    }

    content_type_options {
      override = true
    }

    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }

    content_security_policy {
      content_security_policy = "frame-ancestors *"
      override                = true
    }
  }

  custom_headers_config {
    items {
      header   = "Permissions-Policy"
      override = true
      value    = local.security_permissions_policy
    }
  }
}

resource "aws_cloudfront_response_headers_policy" "docs" {
  name    = "talktoben-docs-baseline"
  comment = "HSTS and self-framing for the API reference"

  security_headers_config {
    strict_transport_security {
      access_control_max_age_sec = 31536000
      include_subdomains         = true
      preload                    = false
      override                   = true
    }

    content_type_options {
      override = true
    }

    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }

    content_security_policy {
      content_security_policy = "frame-ancestors 'self'"
      override                = true
    }
  }

  custom_headers_config {
    items {
      header   = "Permissions-Policy"
      override = true
      value    = local.security_permissions_policy
    }
  }
}
