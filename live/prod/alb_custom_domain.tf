# Express Mode owns the shared ALB and canary target-group weights.
# Terraform only overlays: TalkToBen ACM on the HTTPS listener, host-header
# conditions (custom domains), and the www→apex redirect rule.
# Forward-rule `action` blocks use ignore_changes so Express canaries stay free.

locals {
  express_https_listener_arn = "arn:aws:elasticloadbalancing:us-east-2:513594860898:listener/app/ecs-express-gateway-alb-d48a26e6/bef4428b64d89dd5/d569dc1775febec5"
  express_alb_arn            = "arn:aws:elasticloadbalancing:us-east-2:513594860898:loadbalancer/app/ecs-express-gateway-alb-d48a26e6/bef4428b64d89dd5"

  express_web_host        = "ta-db184434d1bd4364a8a4bb7221b64281.ecs.us-east-2.on.aws"
  express_api_host        = "ta-6963d15ec9a74f99817cc152ca13b4b9.ecs.us-east-2.on.aws"
  express_api_python_host = "ta-27d1d9538e1945a2a79a4d5de9c1286b.ecs.us-east-2.on.aws"
}

resource "aws_lb_listener_certificate" "talktoben" {
  provider = aws.express

  listener_arn    = local.express_https_listener_arn
  certificate_arn = aws_acm_certificate.talktoben.arn
}

resource "aws_lb_listener_rule" "www_redirect" {
  provider = aws.express

  listener_arn = local.express_https_listener_arn
  priority     = 44880

  condition {
    host_header {
      values = ["www.talktoben.ai"]
    }
  }

  action {
    type = "redirect"

    redirect {
      protocol    = "HTTPS"
      port        = "#{port}"
      host        = "talktoben.ai"
      path        = "/#{path}"
      query       = "#{query}"
      status_code = "HTTP_301"
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_lb_listener_rule" "web" {
  provider = aws.express

  listener_arn = local.express_https_listener_arn
  priority     = 44890

  tags = {
    AmazonECSManaged = "true"
  }

  condition {
    host_header {
      values = [
        local.express_web_host,
        "talktoben.ai",
        "python.talktoben.ai",
      ]
    }
  }

  # Placeholder matching current primary TG; Express updates weights — ignored.
  action {
    type             = "forward"
    target_group_arn = "arn:aws:elasticloadbalancing:us-east-2:513594860898:targetgroup/ecs-gateway-tg-aee7e030137eaca66/2a12a40c10af0a6b"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [action]
  }
}

resource "aws_lb_listener_rule" "api" {
  provider = aws.express

  listener_arn = local.express_https_listener_arn
  priority     = 44990

  tags = {
    AmazonECSManaged = "true"
  }

  condition {
    host_header {
      values = [
        local.express_api_host,
        "api.talktoben.ai",
      ]
    }
  }

  action {
    type             = "forward"
    target_group_arn = "arn:aws:elasticloadbalancing:us-east-2:513594860898:targetgroup/ecs-gateway-tg-f07deb694c4bc0dfa/87b3e6a154400eef"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [action]
  }
}

resource "aws_lb_listener_rule" "api_python" {
  provider = aws.express

  listener_arn = local.express_https_listener_arn
  priority     = 44790

  tags = {
    AmazonECSManaged = "true"
  }

  condition {
    host_header {
      values = [
        local.express_api_python_host,
        "api.python.talktoben.ai",
      ]
    }
  }

  action {
    type             = "forward"
    target_group_arn = "arn:aws:elasticloadbalancing:us-east-2:513594860898:targetgroup/ecs-gateway-tg-74d8e684a30d68ccd/e50d7f9785716edd"
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [action]
  }
}
