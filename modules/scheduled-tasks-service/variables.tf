variable "name" {
  description = "Name of this environment's service, for example scheduledtasks (Production) or scheduledtasks-uat. It names the service, the task definition family, the log group (/ecs/<name>), the task role (ecsTaskRole-<name>) and the security group (<name>-sg)."
  type        = string
}

variable "cluster_arn" {
  description = "ARN of the ECS cluster the service runs in (it belongs to the shared stack)."
  type        = string
}

variable "image" {
  description = "Full image reference, including the tag, for example 421089614203.dkr.ecr.ap-southeast-2.amazonaws.com/scheduledtasks:latest."
  type        = string
}

variable "execution_role_arn" {
  description = "Existing ECS task execution role (pulls the image and writes the logs). Shared, so it is referred to by ARN and not owned here."
  type        = string
}

variable "aspnetcore_environment" {
  description = "Value of ASPNETCORE_ENVIRONMENT in the container, for example Production or UAT. The jobs pass it to the stored procedures as @environment."
  type        = string
}

variable "cpu" {
  description = "Task CPU units (1024 is one vCPU). Fargate allows only certain CPU and memory pairs."
  type        = string
  default     = "256"
}

variable "memory" {
  description = "Task memory in MiB."
  type        = string
  default     = "512"
}

variable "desired_count" {
  description = "How many copies of the task to keep running. The jobs run inside the container, so more than one would run every job more than once."
  type        = number
  default     = 1
}

variable "vpc_id" {
  description = "VPC the service runs in."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets the task may be placed in. Each must have a route to the internet or the endpoints the task needs (ECR, SSM, CloudWatch Logs)."
  type        = list(string)
}

variable "assign_public_ip" {
  description = "Whether the task's network interface gets a public IP address."
  type        = bool
  default     = false
}

variable "ssm_parameter_arns" {
  description = "SSM parameters (or paths ending in /*) the task role may read. The app loads its configuration from SSM when it starts."
  type        = list(string)
}

variable "log_retention_days" {
  description = "How long CloudWatch keeps the container logs. 0 keeps them forever."
  type        = number
  default     = 0
}

variable "create_ssm_endpoint_rule" {
  description = "Add a rule to the VPC's SSM endpoint security group so the task can reach SSM. Needed for a new service; Production's existing rule was made by hand, so it sets this to false."
  type        = bool
  default     = false
}
