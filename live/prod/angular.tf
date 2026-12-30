# Angular static site: private S3 origin + CloudFront (OAC) + SPA viewer-request function.
# GitHub Actions in talktoben-ui-angular still owns object sync and invalidations.

locals {
  angular_bucket_name = "talktoben-angular-site-prod"
  # AWS managed CachingOptimized
  cloudfront_caching_optimized_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6"
}

resource "aws_acm_certificate" "angular" {
  provider = aws.us_east_1

  domain_name       = "angular.talktoben.ai"
  validation_method = "DNS"

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket" "angular" {
  bucket = local.angular_bucket_name

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_public_access_block" "angular" {
  bucket = aws_s3_bucket.angular.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "angular" {
  bucket = aws_s3_bucket.angular.id

  rule {
    bucket_key_enabled       = true
    blocked_encryption_types = ["SSE-C"]

    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_policy" "angular" {
  bucket = aws_s3_bucket.angular.id

  policy = jsonencode({
    Version = "2008-10-17"
    Id      = "PolicyForCloudFrontPrivateContent"
    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipal"
        Effect = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action   = "s3:GetObject"
        Resource = "${aws_s3_bucket.angular.arn}/*"
        Condition = {
          ArnLike = {
            "AWS:SourceArn" = aws_cloudfront_distribution.angular.arn
          }
        }
      }
    ]
  })
}

resource "aws_cloudfront_origin_access_control" "angular" {
  name                              = "talktoben-angular-site-prod"
  description                       = "Angular TalkToBen static site"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_function" "angular_spa_routing" {
  name    = "talktoben-angular-spa-routing"
  runtime = "cloudfront-js-2.0"
  comment = "Rewrite /embed to embed.html and other extensionless paths to index.html"
  publish = true
  code    = file("${path.module}/files/talktoben-angular-spa-routing.js")
}

resource "aws_cloudfront_distribution" "angular" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "Angular TalkToBen static site"
  default_root_object = "index.html"
  price_class         = "PriceClass_100"
  http_version        = "http2and3"
  aliases             = ["angular.talktoben.ai"]

  origin {
    domain_name              = aws_s3_bucket.angular.bucket_regional_domain_name
    origin_id                = local.angular_bucket_name
    origin_access_control_id = aws_cloudfront_origin_access_control.angular.id
  }

  ordered_cache_behavior {
    path_pattern               = "/embed"
    target_origin_id           = local.angular_bucket_name
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    cache_policy_id            = local.cloudfront_caching_optimized_policy_id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.angular_embed.id

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.angular_spa_routing.arn
    }
  }

  ordered_cache_behavior {
    path_pattern               = "/embed.html"
    target_origin_id           = local.angular_bucket_name
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    cache_policy_id            = local.cloudfront_caching_optimized_policy_id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.angular_embed.id

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.angular_spa_routing.arn
    }
  }

  ordered_cache_behavior {
    path_pattern               = "/embed/*"
    target_origin_id           = local.angular_bucket_name
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    cache_policy_id            = local.cloudfront_caching_optimized_policy_id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.angular_embed.id

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.angular_spa_routing.arn
    }
  }

  default_cache_behavior {
    target_origin_id           = local.angular_bucket_name
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    cache_policy_id            = local.cloudfront_caching_optimized_policy_id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.angular.id

    function_association {
      event_type   = "viewer-request"
      function_arn = aws_cloudfront_function.angular_spa_routing.arn
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate.angular.arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  lifecycle {
    prevent_destroy = true
  }
}
