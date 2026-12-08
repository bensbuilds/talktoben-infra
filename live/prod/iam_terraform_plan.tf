# Least-privilege role for CI `terraform plan` (talktoben-infra only).
# ReadOnlyAccess covers refresh; state bucket writes are required for S3 lockfiles.

locals {
  github_infra_repo_subs = [
    "repo:${var.github_org}/talktoben-infra:*",
    "repo:${var.github_org}@${local.github_owner_id}/talktoben-infra@${local.github_ecr_deploy_repo_ids["talktoben-infra"]}:*",
  ]

  terraform_state_bucket = "talktoben-terraform-state-513594860898-us-east-2"
  terraform_state_key    = "prod/terraform.tfstate"
}

resource "aws_iam_role" "github_actions_terraform_plan" {
  name = "talktoben-github-actions-terraform-plan"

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
            "token.actions.githubusercontent.com:sub" = local.github_infra_repo_subs
          }
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy_attachment" "github_actions_terraform_plan_readonly" {
  role       = aws_iam_role.github_actions_terraform_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

resource "aws_iam_role_policy" "github_actions_terraform_plan_state" {
  name = "talktoben-terraform-state-lock"
  role = aws_iam_role.github_actions_terraform_plan.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ListStateBucket"
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = "arn:aws:s3:::${local.terraform_state_bucket}"
      },
      {
        Sid    = "StateObjectRW"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
        ]
        Resource = "arn:aws:s3:::${local.terraform_state_bucket}/${local.terraform_state_key}"
      },
      {
        Sid    = "StateLockfile"
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
        ]
        Resource = "arn:aws:s3:::${local.terraform_state_bucket}/${local.terraform_state_key}.tflock"
      },
    ]
  })
}
