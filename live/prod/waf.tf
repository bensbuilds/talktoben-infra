# Flood shedder on the shared Express ALB. The app counter is the exact quota.
# WAF cannot count fewer than 10 requests, so Ask Ben's 3-per-hour cap stays in DynamoDB.
# These rules only match POST to the API hosts. The site hosts are not counted.

locals {
  api_rate_limit_hosts = [
    "api.talktoben.ai",
    "api.python.talktoben.ai",
    local.express_api_host,
    local.express_api_python_host,
  ]

  api_rate_rules = {
    chat-burst = {
      priority = 10
      limit    = 10
      window   = 60
      path     = "/api/chat"
    }
    chat-session = {
      priority = 20
      limit    = 30
      window   = 300
      path     = "/api/chat"
    }
    ask-ben = {
      priority = 30
      limit    = 10
      window   = 600
      path     = "/api/ask-ben"
    }
  }
}

resource "aws_wafv2_web_acl" "api" {
  name  = "talktoben-api"
  scope = "REGIONAL"

  default_action {
    allow {}
  }

  custom_response_body {
    key          = "rate-limited"
    content      = "{\"error\":\"too many requests\"}"
    content_type = "APPLICATION_JSON"
  }

  dynamic "rule" {
    for_each = local.api_rate_rules
    content {
      name     = rule.key
      priority = rule.value.priority

      action {
        block {
          custom_response {
            response_code            = 429
            custom_response_body_key = "rate-limited"
          }
        }
      }

      statement {
        rate_based_statement {
          limit                 = rule.value.limit
          evaluation_window_sec = rule.value.window
          aggregate_key_type    = "IP"

          scope_down_statement {
            and_statement {
              statement {
                byte_match_statement {
                  search_string         = "POST"
                  positional_constraint = "EXACTLY"
                  field_to_match {
                    method {}
                  }
                  text_transformation {
                    priority = 0
                    type     = "NONE"
                  }
                }
              }
              statement {
                byte_match_statement {
                  search_string         = rule.value.path
                  positional_constraint = "EXACTLY"
                  field_to_match {
                    uri_path {}
                  }
                  text_transformation {
                    priority = 0
                    type     = "NONE"
                  }
                }
              }
              statement {
                or_statement {
                  dynamic "statement" {
                    for_each = local.api_rate_limit_hosts
                    content {
                      byte_match_statement {
                        search_string         = statement.value
                        positional_constraint = "EXACTLY"
                        field_to_match {
                          single_header {
                            name = "host"
                          }
                        }
                        text_transformation {
                          priority = 0
                          type     = "LOWERCASE"
                        }
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }

      visibility_config {
        cloudwatch_metrics_enabled = true
        metric_name                = rule.key
        sampled_requests_enabled   = true
      }
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "talktoben-api"
    sampled_requests_enabled   = true
  }
}

resource "aws_wafv2_web_acl_association" "express_alb" {
  resource_arn = local.express_alb_arn
  web_acl_arn  = aws_wafv2_web_acl.api.arn
}
