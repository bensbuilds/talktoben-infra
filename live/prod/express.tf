# ECS Express Mode services. App GitHub Actions workflows own image digests and
# per-deploy env (CONTENT_REVISION, etc.). Terraform owns service identity:
# roles, CPU/memory, health path, network, and scaling baselines.
#
# Changing infrastructure_role_arn or service_name forces replacement — never
# do that against production without a cutover plan.

data "aws_iam_role" "ecs_task_execution" {
  name = "ecsTaskExecutionRole"
}

data "aws_iam_role" "ecs_express_infrastructure" {
  name = "ecsInfrastructureRoleForExpressServices"
}

data "aws_iam_role" "api_task" {
  name = "talktoben-api-task-role"
}

locals {
  express_subnets = [
    "subnet-0de764fff14b4ab39",
    "subnet-0e07b1ec99fa146d0",
    "subnet-05af776426ae17152",
  ]

  # Placeholder images for config; lifecycle ignore_changes keeps Actions in charge.
  express_images = {
    web        = "${aws_ecr_repository.apps["talktoben-web"].repository_url}:latest"
    api        = "${aws_ecr_repository.apps["talktoben-api"].repository_url}:latest"
    api_python = "${aws_ecr_repository.apps["talktoben-api-python"].repository_url}:latest"
  }
}

resource "aws_ecs_express_gateway_service" "web" {
  provider = aws.express

  service_name            = "talktoben-web"
  cluster                 = "default"
  execution_role_arn      = data.aws_iam_role.ecs_task_execution.arn
  infrastructure_role_arn = data.aws_iam_role.ecs_express_infrastructure.arn
  cpu                     = "256"
  memory                  = "512"
  cpu_architecture        = "X86_64"
  health_check_path       = "/health"

  primary_container {
    image          = local.express_images.web
    container_port = 3000
  }

  network_configuration {
    security_groups = ["sg-0a1cce284f28a92c6"]
    subnets         = local.express_subnets
  }

  scaling_target {
    min_task_count            = 1
    max_task_count            = 2
    auto_scaling_metric       = "AVERAGE_CPU"
    auto_scaling_target_value = 60
  }

  lifecycle {
    prevent_destroy = true
    # Image/env: Actions. Network/scaling/tags: avoid import-time canaries.
    ignore_changes = [
      primary_container,
      network_configuration,
      scaling_target,
      tags,
      wait_for_steady_state,
    ]
  }
}

resource "aws_ecs_express_gateway_service" "api" {
  provider = aws.express

  service_name            = "talktoben-api"
  cluster                 = "default"
  execution_role_arn      = data.aws_iam_role.ecs_task_execution.arn
  infrastructure_role_arn = data.aws_iam_role.ecs_express_infrastructure.arn
  task_role_arn           = data.aws_iam_role.api_task.arn
  cpu                     = "256"
  memory                  = "512"
  cpu_architecture        = "X86_64"
  health_check_path       = "/health"

  primary_container {
    image          = local.express_images.api
    container_port = 8080
  }

  network_configuration {
    security_groups = ["sg-0bc264a2dedcd95bf"]
    subnets         = local.express_subnets
  }

  scaling_target {
    min_task_count            = 1
    max_task_count            = 2
    auto_scaling_metric       = "AVERAGE_CPU"
    auto_scaling_target_value = 60
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      primary_container,
      network_configuration,
      scaling_target,
      tags,
      wait_for_steady_state,
    ]
  }
}

resource "aws_ecs_express_gateway_service" "api_python" {
  provider = aws.express

  service_name            = "talktoben-api-python"
  cluster                 = "default"
  execution_role_arn      = data.aws_iam_role.ecs_task_execution.arn
  infrastructure_role_arn = data.aws_iam_role.ecs_express_infrastructure.arn
  task_role_arn           = data.aws_iam_role.api_task.arn
  cpu                     = "256"
  memory                  = "512"
  cpu_architecture        = "X86_64"
  health_check_path       = "/health"

  primary_container {
    image          = local.express_images.api_python
    container_port = 8080
  }

  network_configuration {
    security_groups = [
      "sg-0bc264a2dedcd95bf",
      "sg-01e047127b7f14ff4",
    ]
    subnets = local.express_subnets
  }

  scaling_target {
    min_task_count            = 1
    max_task_count            = 3
    auto_scaling_metric       = "AVERAGE_CPU"
    auto_scaling_target_value = 60
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes = [
      primary_container,
      network_configuration,
      scaling_target,
      tags,
      wait_for_steady_state,
    ]
  }
}
