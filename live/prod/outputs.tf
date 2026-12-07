output "ecr_repository_urls" {
  description = "ECR repository URLs for TalkToBen app images."
  value = {
    for name, repo in aws_ecr_repository.apps : name => repo.repository_url
  }
}

output "github_actions_role_arn" {
  description = "OIDC role ARN assumed by GitHub Actions deploy workflows."
  value       = aws_iam_role.github_actions_ecr.arn
}

output "knowledge_bucket" {
  description = "Private knowledge content bucket name."
  value       = aws_s3_bucket.knowledge.bucket
}

output "route53_zone_id" {
  description = "Hosted zone ID for talktoben.ai."
  value       = aws_route53_zone.talktoben.zone_id
}

output "acm_certificate_arn" {
  description = "ACM certificate ARN for Express custom domains."
  value       = aws_acm_certificate.talktoben.arn
}

output "openai_secret_arn" {
  description = "Secrets Manager ARN for OpenAI credentials (value not exported)."
  value       = aws_secretsmanager_secret.openai.arn
}
