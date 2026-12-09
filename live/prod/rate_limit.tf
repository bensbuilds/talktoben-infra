# Shared per-address counter for both API tasks.
# The key is ip#route#seconds#windowStart. expires is the DynamoDB TTL.
# Chat: 10 per 60s and 30 per 300s. Ask Ben: 3 per 3600s.
# Apply this table and the task-role policy before the API workflows set RATE_LIMIT_TABLE.

resource "aws_dynamodb_table" "rate_limit" {
  name         = "talktoben-rate-limit"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "pk"

  attribute {
    name = "pk"
    type = "S"
  }

  ttl {
    attribute_name = "expires"
    enabled        = true
  }
}

resource "aws_iam_role_policy" "api_task_rate_limit" {
  name = "talktoben-api-rate-limit"
  role = data.aws_iam_role.api_task.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "UpdateRateLimitCounter"
        Effect   = "Allow"
        Action   = ["dynamodb:UpdateItem"]
        Resource = aws_dynamodb_table.rate_limit.arn
      }
    ]
  })
}
