# The ECS cluster that runs the ScheduledTasks Fargate services. A cluster is only a named group: it has no servers of
# its own, because Fargate supplies the compute. Production runs its service here, and UAT's service will too.
# Imported as it was: Container Insights off, no capacity providers (the services name Fargate as their launch type).
resource "aws_ecs_cluster" "this" {
  name = "prestige-scheduled-tasks"

  setting {
    name  = "containerInsights"
    value = "disabled"
  }

  lifecycle {
    prevent_destroy = true
  }
}
