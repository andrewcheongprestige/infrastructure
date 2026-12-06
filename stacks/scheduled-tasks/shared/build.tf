# The CodeBuild project that builds and publishes ScheduledTasks. The pipeline ScheduledTasks-PROD runs it. Its buildspec
# (ScheduledTasks/ScheduledTasks/buildspec.yml in the prestige repository) publishes the app, builds the Docker image,
# pushes it to ECR and then restarts the ECS service. Privileged mode is what lets the build run Docker.
# Imported from the console-made project as it was.
#
# NOTE: the project's own source is the personal GitHub repository matthewcosier/prestige, through a CodeConnections
# connection (5dc5d04e-...) that is not the shared one the pipelines use. Inside a pipeline run that source is replaced
# by the pipeline's own (Prestige-Inhome-Care/prestige), so it has no effect there. Recorded as it is; to be decided.
resource "aws_codebuild_project" "this" {
  name               = "ScheduledTasks"
  project_visibility = "PRIVATE"
  queued_timeout     = 480
  build_timeout      = 60

  # The existing console-made role, kept by ARN. Importing the role is a later, separate step.
  service_role = "arn:aws:iam::421089614203:role/codebuild-scheduledtasks-service-role"

  artifacts {
    type = "NO_ARTIFACTS"
  }

  cache {
    type = "NO_CACHE"
  }

  environment {
    type                        = "LINUX_CONTAINER"
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    image_pull_credentials_type = "CODEBUILD"
    privileged_mode             = true
  }

  # Logs go to CodeBuild's default group, /aws/codebuild/ScheduledTasks (the group resource below).
  logs_config {
    cloudwatch_logs {
      status = "ENABLED"
    }
  }

  source {
    type                = "GITHUB"
    location            = "https://github.com/matthewcosier/prestige"
    buildspec           = "ScheduledTasks/ScheduledTasks/buildspec.yml"
    git_clone_depth     = 1
    report_build_status = false

    auth {
      type     = "CODECONNECTIONS"
      resource = "arn:aws:codeconnections:ap-southeast-2:421089614203:connection/5dc5d04e-88b0-409c-a94d-b4987b806fd8"
    }

    git_submodules_config {
      fetch_submodules = false
    }
  }

  # Production deploys use it: Terraform must never delete it.
  lifecycle {
    prevent_destroy = true
  }
}

# CodeBuild's default log group for the project. Retention is as it was (kept forever); changing it is a separate
# decision.
resource "aws_cloudwatch_log_group" "build" {
  name              = "/aws/codebuild/ScheduledTasks"
  retention_in_days = 0

  lifecycle {
    prevent_destroy = true
  }
}
