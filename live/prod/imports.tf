# Phase 1 — adopt existing production resources. Run `terraform plan` after
# `aws login` and resolve any drift before `apply`.

import {
  to = aws_ecr_repository.apps["talktoben-web"]
  id = "talktoben-web"
}

import {
  to = aws_ecr_repository.apps["talktoben-api"]
  id = "talktoben-api"
}

import {
  to = aws_ecr_repository.apps["talktoben-api-python"]
  id = "talktoben-api-python"
}

import {
  to = aws_acm_certificate.talktoben
  id = "arn:aws:acm:us-east-2:513594860898:certificate/448f0bae-9501-4acb-9540-12a7253c230e"
}

import {
  to = aws_route53_zone.talktoben
  id = "Z02048591LE9N97QRWHMU"
}

import {
  to = aws_secretsmanager_secret.openai
  id = "talktoben/openai"
}

import {
  to = aws_s3_bucket.knowledge
  id = "talktoben-knowledge-513594860898-us-east-2"
}

import {
  to = aws_s3_bucket_public_access_block.knowledge
  id = "talktoben-knowledge-513594860898-us-east-2"
}

import {
  to = aws_s3_bucket_server_side_encryption_configuration.knowledge
  id = "talktoben-knowledge-513594860898-us-east-2"
}

import {
  to = aws_s3_bucket_versioning.knowledge
  id = "talktoben-knowledge-513594860898-us-east-2"
}

import {
  to = aws_iam_role.github_actions_ecr
  id = "talktoben-github-actions-ecr"
}
