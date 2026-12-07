# Metadata only — secret string values are never stored in Terraform or git.
# App tasks read OPENAI_API_KEY via the JSON key on this secret.

resource "aws_secretsmanager_secret" "openai" {
  name        = local.openai_secret_name
  description = "OpenAI API credentials for TalkToBen chat APIs"

  lifecycle {
    prevent_destroy = true
  }
}
