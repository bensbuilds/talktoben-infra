# GitHub Actions OIDC roles used by app deploy workflows.
# Trust policies use GitHub's node-id subject forms in places; keep
# ignore_changes on assume_role_policy so Terraform does not rewrite them.
# Inline policies are managed here and must stay aligned with live deploys.

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  github_repo_subs = [
    for repo in var.github_deploy_repos :
    "repo:${var.github_org}/${repo}:*"
  ]

  github_actions_angular_role_name = "GitHubActions-TalkToBenAngular-Deploy"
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
    ignore_changes  = [assume_role_policy]
  }
}

resource "aws_iam_role_policy" "github_actions_ecr" {
  name = "talktoben-gha-ecr"
  role = aws_iam_role.github_actions_ecr.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage",
          "ecr:PutImage",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:DescribeRepositories",
          "ecr:CreateRepository",
        ]
        Resource = [
          for name in local.ecr_repositories :
          aws_ecr_repository.apps[name].arn
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "ecs:CreateExpressGatewayService",
          "ecs:UpdateExpressGatewayService",
          "ecs:DescribeExpressGatewayService",
          "ecs:ListExpressGatewayServices",
          "ecs:RegisterTaskDefinition",
          "ecs:DescribeTaskDefinition",
          "ecs:DeregisterTaskDefinition",
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = ["iam:PassRole"]
        Resource = [
          data.aws_iam_role.api_task.arn,
          "arn:aws:iam::${var.aws_account_id}:role/*ecs*",
          "arn:aws:iam::${var.aws_account_id}:role/*Express*",
          "arn:aws:iam::${var.aws_account_id}:role/*express*",
        ]
      },
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = aws_s3_bucket.knowledge.arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
        ]
        Resource = "${aws_s3_bucket.knowledge.arn}/*"
      },
    ]
  })
}

resource "aws_iam_role" "github_actions_angular" {
  name = local.github_actions_angular_role_name

  # Placeholder trust; live policy is main-only with a node-id subject.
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
            "token.actions.githubusercontent.com:sub" = "repo:${var.github_org}/talktoben-ui-angular:ref:refs/heads/main"
          }
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [assume_role_policy]
  }
}

resource "aws_iam_role_policy" "github_actions_angular" {
  name = "TalkToBenAngular-Website-Deploy"
  role = aws_iam_role.github_actions_angular.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ListWebsiteBucket"
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation",
        ]
        Resource = aws_s3_bucket.angular.arn
      },
      {
        Sid    = "DeployWebsiteFiles"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
        ]
        Resource = "${aws_s3_bucket.angular.arn}/*"
      },
      {
        Sid    = "RefreshWebsiteCache"
        Effect = "Allow"
        Action = [
          "cloudfront:CreateInvalidation",
          "cloudfront:GetInvalidation",
        ]
        Resource = aws_cloudfront_distribution.angular.arn
      },
    ]
  })
}
