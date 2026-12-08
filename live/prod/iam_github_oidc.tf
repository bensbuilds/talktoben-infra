# GitHub Actions OIDC roles used by app deploy workflows.
#
# This GitHub org's Actions tokens present node-id `sub` claims
# (`repo:org@ownerId/name@repoId:...`) in addition to — or instead of — the
# human-readable `repo:org/name:...` form. Trust both so assumes keep working.
# Angular and the API reference stay main-only.

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  github_owner_id = "340799675"

  # repo name => GitHub repository numeric id (for node-id OIDC subjects)
  github_ecr_deploy_repo_ids = {
    "talktoben.ai"         = "1475042147"
    "talktoben-api-go"     = "1475042239"
    "talktoben-api-python" = "1475058693"
    "talktoben-knowledge"  = "1474995948"
    "talktoben-infra"      = "1487430605"
  }

  github_angular_repo_id = "1484894665"
  github_docs_repo_id    = "1475103227"

  github_ecr_repo_subs = concat(
    [
      for repo in var.github_ecr_deploy_repos :
      "repo:${var.github_org}/${repo}:*"
    ],
    [
      for repo in var.github_ecr_deploy_repos :
      "repo:${var.github_org}@${local.github_owner_id}/${repo}@${local.github_ecr_deploy_repo_ids[repo]}:*"
    ],
  )

  github_actions_angular_role_name = "GitHubActions-TalkToBenAngular-Deploy"

  github_angular_main_subs = [
    "repo:${var.github_org}/${var.github_angular_deploy_repo}:ref:refs/heads/main",
    "repo:${var.github_org}@${local.github_owner_id}/${var.github_angular_deploy_repo}@${local.github_angular_repo_id}:ref:refs/heads/main",
  ]

  github_actions_docs_role_name = "GitHubActions-TalkToBenDocs-Deploy"

  github_docs_main_subs = [
    "repo:${var.github_org}/${var.github_docs_deploy_repo}:ref:refs/heads/main",
    "repo:${var.github_org}@${local.github_owner_id}/${var.github_docs_deploy_repo}@${local.github_docs_repo_id}:ref:refs/heads/main",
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
            "token.actions.githubusercontent.com:sub" = local.github_ecr_repo_subs
          }
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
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
            "token.actions.githubusercontent.com:sub" = local.github_angular_main_subs
          }
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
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

resource "aws_iam_role" "github_actions_docs" {
  name = local.github_actions_docs_role_name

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
            "token.actions.githubusercontent.com:sub" = local.github_docs_main_subs
          }
        }
      }
    ]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy" "github_actions_docs" {
  name = "TalkToBenDocs-Website-Deploy"
  role = aws_iam_role.github_actions_docs.id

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
        Resource = aws_s3_bucket.docs.arn
      },
      {
        Sid    = "DeployWebsiteFiles"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
        ]
        Resource = "${aws_s3_bucket.docs.arn}/*"
      },
      {
        Sid    = "RefreshWebsiteCache"
        Effect = "Allow"
        Action = [
          "cloudfront:CreateInvalidation",
          "cloudfront:GetInvalidation",
        ]
        Resource = aws_cloudfront_distribution.docs.arn
      },
    ]
  })
}
