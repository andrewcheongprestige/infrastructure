terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Its own state, separate from the Production and UAT stacks'. The resources in this stack are used by both
  # environments' services, so they are owned here once.
  backend "s3" {
    bucket       = "prestige-terraform-state-421089614203"
    key          = "scheduled-tasks/shared/terraform.tfstate"
    region       = "ap-southeast-2"
    encrypt      = true
    use_lockfile = true
  }
}
