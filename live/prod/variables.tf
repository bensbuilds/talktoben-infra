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
  description = "GitHub org/user allowed to assume deploy roles via OIDC."
  default     = "bensbuilds"
}

variable "github_ecr_deploy_repos" {
  type        = list(string)
  description = "Repos that may assume talktoben-github-actions-ecr (ECR / Express / knowledge)."
  default = [
    "talktoben.ai",
    "talktoben-api-go",
    "talktoben-api-python",
    "talktoben-knowledge",
    "talktoben-infra",
  ]
}

variable "github_angular_deploy_repo" {
  type        = string
  description = "Repo allowed to assume the Angular website deploy role (main only)."
  default     = "talktoben-ui-angular"
}

variable "github_docs_deploy_repo" {
  type        = string
  description = "Repo allowed to assume the API reference deploy role (main only)."
  default     = "talktoben-openapi"
}
