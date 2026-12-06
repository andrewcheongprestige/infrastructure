# The Production ScheduledTasks service, imported from the console-made one as it was. The cluster and the image repository
# belong to the shared stack (stacks/scheduled-tasks/shared) and are looked up here.
#
# What it runs: the Quartz scheduler in a .NET container (prestige/ScheduledTasks). It fires the DCS onboarding survey
# (Thursday 9:00 Melbourne time) and the shift request update notification (every 5 minutes), so any change here that
# restarts the task pauses those jobs for a minute or two. Apply outside Thursday 9:00 Melbourne time.

data "aws_ecs_cluster" "shared" {
  cluster_name = "prestige-scheduled-tasks"
}

data "aws_ecr_repository" "shared" {
  name = "scheduledtasks"
}

module "scheduled_tasks" {
  source = "../../../modules/scheduled-tasks-service"

  name                   = "scheduledtasks"
  cluster_arn            = data.aws_ecs_cluster.shared.arn
  image                  = "${data.aws_ecr_repository.shared.repository_url}:latest"
  aspnetcore_environment = "Production"

  # The smallest Fargate size (a quarter of a vCPU and half a GB).
  cpu    = "256"
  memory = "512"

  # The existing shared execution role, kept by ARN.
  execution_role_arn = "arn:aws:iam::421089614203:role/ecsTaskExecutionRole"

  # Existing Prestige VPC. The task runs in private2 (2b). private3 (2c) is listed too, as it was set up, but it has no
  # route to the internet, so a task placed there could not pull its image or read SSM. Availability zone rebalancing is
  # on. Recorded as it is; to be decided.
  vpc_id     = "vpc-0fb4846013ab42265"
  subnet_ids = ["subnet-0bb55669233793b0e", "subnet-088e28214639d0993"]

  # On, as it was set up, though in private subnets it gives the task no usable public address. To be decided.
  assign_public_ip = true

  # The app loads every SSM parameter when it starts (Program.cs: AddSystemsManager on path "/"), so the role may read
  # them all. Broad; narrowing it is a separate decision.
  ssm_parameter_arns = ["arn:aws:ssm:ap-southeast-2:421089614203:parameter/*"]

  # The VPC's SSM endpoint already accepts this task's security group through a rule that was made by hand.
  create_ssm_endpoint_rule = false
}
