locals {
  name_prefix = "talktoben"

  ecr_repositories = [
    "talktoben-web",
    "talktoben-api",
    "talktoben-api-python",
  ]

  knowledge_bucket_name = "talktoben-knowledge-${var.aws_account_id}-${var.aws_region}"

  # From docs/custom-domain-cutover.md in talktoben.ai
  route53_zone_id     = "Z02048591LE9N97QRWHMU"
  acm_certificate_arn = "arn:aws:acm:${var.aws_region}:${var.aws_account_id}:certificate/448f0bae-9501-4acb-9540-12a7253c230e"

  # Secret name (ARN random suffix is assigned by AWS)
  openai_secret_name = "talktoben/openai"

  github_actions_role_name = "talktoben-github-actions-ecr"
}
