# OIDC role for approved CI `terraform apply` on talktoben-infra.
# Jobs that set `environment: production` mint sub claims of the form
# repo:ORG/REPO:environment:production (not ref:refs/heads/main). Trust both
# plain and node-id forms. AdministratorAccess matches solo-portfolio scope.

locals {
  github_infra_apply_subs = [
    "repo:${var.github_org}/talktoben-infra:environment:production",
    "repo:${var.github_org}@${local.github_owner_id}/talktoben-infra@${local.github_ecr_deploy_repo_ids["talktoben-infra"]}:environment:production",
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
            "token.actions.githubusercontent.com:sub" = local.github_infra_apply_subs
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
