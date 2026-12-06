# The Production pipeline, imported from the console-made one as it was. A pushed Git tag that matches
# scheduled-tasks-production-* (a GitHub release) starts a run. It has no Deploy stage: the build project's buildspec
# pushes the image to ECR and then restarts the ECS service itself, so a release is live once the Build stage ends.
#
# Its service role (AWSCodePipelineServiceRole-...) and its artifact bucket (codepipeline-ap-southeast-2-...) are the
# console-made ones, referred to by name. The build project (ScheduledTasks) belongs to the shared stack.
resource "aws_codepipeline" "production" {
  name           = "ScheduledTasks-PROD"
  role_arn       = "arn:aws:iam::421089614203:role/service-role/AWSCodePipelineServiceRole-ap-southeast-2-ScheduledTasks-PROD"
  pipeline_type  = "V2"
  execution_mode = "QUEUED"

  artifact_store {
    type     = "S3"
    location = "codepipeline-ap-southeast-2-2428601742"
  }

  trigger {
    provider_type = "CodeStarSourceConnection"

    git_configuration {
      source_action_name = "Source"

      push {
        tags {
          includes = ["scheduled-tasks-production-*"]
        }
      }
    }
  }

  stage {
    name = "Source"

    action {
      name             = "Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      namespace        = "SourceVariables"
      output_artifacts = ["SourceArtifact"]

      configuration = {
        ConnectionArn        = "arn:aws:codeconnections:ap-southeast-2:421089614203:connection/977bfeb1-6c7b-470c-ab55-b70939019ef1"
        FullRepositoryId     = "Prestige-Inhome-Care/prestige"
        BranchName           = "production"
        DetectChanges        = "true"
        OutputArtifactFormat = "CODE_ZIP"
      }
    }

    on_failure {
      result = "RETRY"

      retry_configuration {
        retry_mode = "ALL_ACTIONS"
      }
    }
  }

  stage {
    name = "Build"

    action {
      name             = "Build"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      namespace        = "BuildVariables"
      input_artifacts  = ["SourceArtifact"]
      output_artifacts = ["BuildArtifact"]

      configuration = {
        ProjectName = "ScheduledTasks"
      }
    }
  }

  # A release depends on it: Terraform must never delete it.
  lifecycle {
    prevent_destroy = true
  }
}
