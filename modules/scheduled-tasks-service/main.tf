data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

# Where the container's output goes (console output of the app, which includes the Quartz job logs).
resource "aws_cloudwatch_log_group" "task" {
  name              = "/ecs/${var.name}"
  retention_in_days = var.log_retention_days
}

# The role the app itself runs as (not the one that starts the container). The app reads its configuration from SSM when
# it starts, so the role can read parameters and decrypt them.
resource "aws_iam_role" "task" {
  name        = "ecsTaskRole-${var.name}"
  description = "Allows ECS tasks to call AWS services on your behalf."

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = ""
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy" "ssm_read" {
  name = "${var.name}-ssm-read"
  role = aws_iam_role.task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ssm:GetParametersByPath", "ssm:GetParameters", "ssm:GetParameter"]
        Resource = var.ssm_parameter_arns
      },
      {
        Effect   = "Allow"
        Action   = "kms:Decrypt"
        Resource = "*"
      }
    ]
  })
}

# Outbound only: the task makes calls (SQL Server, SSM, third parties) but nothing connects to it.
resource "aws_security_group" "task" {
  name        = "${var.name}-sg"
  description = "ScheduledTasks Fargate worker - outbound only"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# The VPC has an interface endpoint for SSM with private DNS on, so the task's calls to SSM go to it, and the endpoint's
# security group only accepts HTTPS from approved groups. This adds the task's group to that list. It does not change the
# endpoint itself.
data "aws_vpc_endpoint" "ssm" {
  count = var.create_ssm_endpoint_rule ? 1 : 0

  vpc_id       = var.vpc_id
  service_name = "com.amazonaws.${data.aws_region.current.region}.ssm"
}

resource "aws_vpc_security_group_ingress_rule" "ssm_endpoint_from_task" {
  for_each = var.create_ssm_endpoint_rule ? data.aws_vpc_endpoint.ssm[0].security_group_ids : toset([])

  security_group_id            = each.value
  description                  = "HTTPS from the ${var.name} task"
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  referenced_security_group_id = aws_security_group.task.id
}

# The recipe for the container: image, size, the one plain environment variable, and where its logs go. Any change here
# registers a new revision, and the service is updated to use it (which restarts the task). A release does not change it:
# the build overwrites the image tag and restarts the service.
resource "aws_ecs_task_definition" "this" {
  family                   = var.name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = aws_iam_role.task.arn

  container_definitions = jsonencode([
    {
      name         = "scheduledtasks"
      image        = var.image
      cpu          = 0
      essential    = true
      portMappings = []

      # NON-SECRET values only: they are stored in the Terraform state and shown in the console. The app reads its real
      # settings from SSM itself.
      environment = [
        { name = "ASPNETCORE_ENVIRONMENT", value = var.aspnetcore_environment }
      ]

      mountPoints    = []
      volumesFrom    = []
      systemControls = []

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.task.name
          "awslogs-region"        = data.aws_region.current.region
          "awslogs-stream-prefix" = "ecs"
        }
        secretOptions = []
      }
    }
  ])
}

# Keeps the right number of copies of the task running and replaces one that stops. The scheduler (Quartz) runs inside
# the container, so a restart pauses the jobs until the new task is up.
resource "aws_ecs_service" "this" {
  name            = var.name
  cluster         = var.cluster_arn
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count

  launch_type         = "FARGATE"
  platform_version    = "LATEST"
  scheduling_strategy = "REPLICA"

  # Start the new task before stopping the old one.
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  deployment_circuit_breaker {
    enable   = false
    rollback = false
  }

  enable_ecs_managed_tags = false
  enable_execute_command  = false
  propagate_tags          = "NONE"

  availability_zone_rebalancing = "ENABLED"

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [aws_security_group.task.id]
    assign_public_ip = var.assign_public_ip
  }

  # Stopping the service stops every scheduled job, so Terraform is told never to destroy it.
  lifecycle {
    prevent_destroy = true
  }
}
