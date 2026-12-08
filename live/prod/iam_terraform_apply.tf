# OIDC role for approved CI `terraform apply` on talktoben-infra main only.
# AdministratorAccess matches solo-portfolio scope (same blast radius as local aws login).

locals {
  github_infra_main_subs = [
    "repo:${var.github_org}/talktoben-infra:ref:refs/heads/main",
    "repo:${var.github_org}@${local.github_owner_id}/talktoben-infra@${local.github_ecr_deploy_repo_ids["talktoben-infra"]}:ref:refs/heads/main",
  ]
}

resource "aws_iam_role" "github_actions_terraform_apply" {
  name = "talktoben-github-actions-terraform-apply"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = data.aws_iam_openid_connect_provider.github.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = local.github_infra_main_subs
          }
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy_attachment" "github_actions_terraform_apply_admin" {
  role       = aws_iam_role.github_actions_terraform_apply.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
