variable "aws_region" {
  type        = string
  description = "Primary AWS region for TalkToBen production."
  default     = "us-east-2"
}

variable "aws_account_id" {
  type        = string
  description = "AWS account ID that hosts TalkToBen."
  default     = "513594860898"
}

variable "github_org" {
  type        = string
  description = "GitHub org/user allowed to assume the deploy role via OIDC."
  default     = "bensbuilds"
}

variable "github_deploy_repos" {
  type        = list(string)
  description = "Repository names (without org) that may assume the ECR/deploy OIDC role."
  default = [
    "talktoben.ai",
    "talktoben-ui-angular",
    "talktoben-api-go",
    "talktoben-api-python",
    "talktoben-knowledge",
    "talktoben-infra",
  ]
}
