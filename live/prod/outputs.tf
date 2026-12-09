output "ecr_repository_urls" {
  description = "ECR repository URLs for TalkToBen app images."
  value = {
    for name, repo in aws_ecr_repository.apps : name => repo.repository_url
  }
}

output "github_actions_role_arn" {
  description = "OIDC role ARN assumed by UI/API/knowledge GitHub Actions deploy workflows."
  value       = aws_iam_role.github_actions_ecr.arn
}

output "github_actions_angular_role_arn" {
  description = "OIDC role ARN assumed by talktoben-ui-angular deploy workflows."
  value       = aws_iam_role.github_actions_angular.arn
}

output "github_actions_terraform_plan_role_arn" {
  description = "OIDC role ARN used by talktoben-infra CI terraform plan."
  value       = aws_iam_role.github_actions_terraform_plan.arn
}

output "github_actions_terraform_apply_role_arn" {
  description = "OIDC role ARN used by talktoben-infra approved terraform apply (main only)."
  value       = aws_iam_role.github_actions_terraform_apply.arn
}

output "knowledge_bucket" {
  description = "Private knowledge content bucket name."
  value       = aws_s3_bucket.knowledge.bucket
}

output "route53_zone_id" {
  description = "Hosted zone ID for talktoben.ai."
  value       = aws_route53_zone.talktoben.zone_id
}

output "angular_bucket" {
  description = "S3 bucket for the Angular static site."
  value       = aws_s3_bucket.angular.bucket
}

output "angular_cloudfront_distribution_id" {
  description = "CloudFront distribution ID for angular.talktoben.ai."
  value       = aws_cloudfront_distribution.angular.id
}

output "github_actions_docs_role_arn" {
  description = "OIDC role ARN assumed by talktoben-openapi to publish docs.talktoben.ai."
  value       = aws_iam_role.github_actions_docs.arn
}

output "docs_bucket" {
  description = "S3 bucket for the API reference site."
  value       = aws_s3_bucket.docs.bucket
}

output "docs_cloudfront_distribution_id" {
  description = "CloudFront distribution ID for docs.talktoben.ai."
  value       = aws_cloudfront_distribution.docs.id
}

output "acm_certificate_arn" {
  description = "ACM certificate ARN for Express custom domains."
  value       = aws_acm_certificate.talktoben.arn
}

output "openai_secret_arn" {
  description = "Secrets Manager ARN for OpenAI credentials (value not exported)."
  value       = aws_secretsmanager_secret.openai.arn
}

output "rate_limit_table" {
  description = "DynamoDB table shared by both APIs for per-address rate limits."
  value       = aws_dynamodb_table.rate_limit.name
}

output "api_waf_web_acl_arn" {
  description = "Regional WAF web ACL associated with the Express ALB."
  value       = aws_wafv2_web_acl.api.arn
}

output "express_service_arns" {
  description = "ECS Express service ARNs managed in this root."
  value = {
    web        = aws_ecs_express_gateway_service.web.service_arn
    api        = aws_ecs_express_gateway_service.api.service_arn
    api_python = aws_ecs_express_gateway_service.api_python.service_arn
  }
}
