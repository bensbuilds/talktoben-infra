# Metadata only — secret string values are never stored in Terraform or git.
# App tasks read OPENAI_API_KEY via the JSON key on this secret.

resource "aws_secretsmanager_secret" "openai" {
  name        = local.openai_secret_name
  description = "TalkToBen OpenAI credentials for the API container"

  lifecycle {
    prevent_destroy = true
  }
}
