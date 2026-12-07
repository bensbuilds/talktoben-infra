# GitHub Actions OIDC deploy role (arn:...:role/talktoben-github-actions-ecr).
# Trust policy must match the live role after import — run plan and reconcile
# before apply. Inline/managed policies are intentionally not managed yet so we
# do not overwrite working deploy permissions; add them in a follow-up PR after
# `aws iam get-role-policy` / `list-attached-role-policies`.

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  github_repo_subs = [
    for repo in var.github_deploy_repos :
    "repo:${var.github_org}/${repo}:*"
  ]
}

resource "aws_iam_role" "github_actions_ecr" {
  name = local.github_actions_role_name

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
          }
          StringLike = {
            "token.actions.githubusercontent.com:sub" = local.github_repo_subs
          }
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
    # Until trust policy is verified against the live role, do not clobber it.
    ignore_changes = [assume_role_policy]
  }
}
