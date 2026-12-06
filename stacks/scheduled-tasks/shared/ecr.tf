# The container image repository for ScheduledTasks. The build pushes the image here and the ECS services pull it from
# here. Imported as it was: tags can be overwritten (the build pushes ":latest" every time), no scan on push, default
# encryption, and no lifecycle policy, so old (untagged) images are never cleaned up. A clean-up rule is a possible
# later change.
resource "aws_ecr_repository" "this" {
  name                 = "scheduledtasks"
  image_tag_mutability = "MUTABLE"

  image_scanning_configuration {
    scan_on_push = false
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  lifecycle {
    prevent_destroy = true
  }
}
