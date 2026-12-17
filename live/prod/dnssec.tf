# DNSSEC signing for talktoben.ai.
# The KMS key must live in us-east-1. Signing the zone does not protect
# resolvers until the DS record from `aws_route53_key_signing_key` is published
# at the registrar.

data "aws_caller_identity" "current" {}

resource "aws_kms_key" "dnssec" {
  provider = aws.us_east_1

  description              = "Route 53 DNSSEC signing key for talktoben.ai"
  customer_master_key_spec = "ECC_NIST_P256"
  key_usage                = "SIGN_VERIFY"
  deletion_window_in_days  = 7

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow Route 53 DNSSEC Service"
        Effect = "Allow"
        Principal = {
          Service = "dnssec-route53.amazonaws.com"
        }
        Action = [
          "kms:DescribeKey",
          "kms:GetPublicKey",
          "kms:Sign",
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
          ArnLike = {
            "aws:SourceArn" = "arn:aws:route53:::hostedzone/*"
          }
        }
      },
      {
        Sid    = "Allow Route 53 DNSSEC to CreateGrant"
        Effect = "Allow"
        Principal = {
          Service = "dnssec-route53.amazonaws.com"
        }
        Action   = "kms:CreateGrant"
        Resource = "*"
        Condition = {
          Bool = {
            "kms:GrantIsForAWSResource" = "true"
          }
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      },
    ]
  })
}

resource "aws_kms_alias" "dnssec" {
  provider = aws.us_east_1

  name          = "alias/talktoben-dnssec"
  target_key_id = aws_kms_key.dnssec.key_id
}

resource "aws_route53_key_signing_key" "talktoben" {
  hosted_zone_id             = aws_route53_zone.talktoben.id
  key_management_service_arn = aws_kms_key.dnssec.arn
  name                       = "talktoben"
}

resource "aws_route53_hosted_zone_dnssec" "talktoben" {
  hosted_zone_id = aws_route53_key_signing_key.talktoben.hosted_zone_id

  depends_on = [aws_route53_key_signing_key.talktoben]
}
