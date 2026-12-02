# The field staff portal (HUB-721) in Production. See stacks/field-staff-portal/uat/main.tf.
module "field_staff_portal" {
  source = "../../../modules/field-staff-portal"

  environment = "Production"
  hostname    = "field.prestigeinhomecare.com.au"

  # Existing Prestige VPC. Private subnets for the instances (private1 in 2a, private2 in 2b;
  # private3 has no route to the internet, so it is not used).
  vpc_id             = "vpc-0fb4846013ab42265"
  private_subnet_ids = ["subnet-09c611b599e257a5b", "subnet-0bb55669233793b0e"]

  # The Hub 1.0 Production load balancer (paf-adminhub-env), which also carries recruitment (priority 10) and the client portal (100).
  shared_alb_name = "awseb--AWSEB-y2FDmgJ8MYiy"

  # Must not clash with an existing rule on the listener. Check with aws elbv2 describe-rules first.
  listener_rule_priority = 110

  # The Elastic Beanstalk application is shared with UAT, which creates it (stacks/field-staff-portal/uat).
  eb_application_name   = "paf-fieldstaffportal-reactapp"
  eb_environment_name   = "paf-fieldstaffportal-reactapp-env"
  create_eb_application = false

  # Plain configuration. Not secret, so it lives here where changes are reviewed in git.
  # Each backend address must end with a slash (the portal's API client depends on it).
  environment_properties = {
    NODE_ENV                 = "Production"
    AUTH_API_BASE_URI        = "https://thehub.prestigeinhomecare.com.au/auth/"
    INTEGRATION_API_BASE_URI = "https://thehub.prestigeinhomecare.com.au/integration/"
  }

  # Create the parameter by hand first (aws ssm put-parameter --type SecureString ...), before the environment is applied.
  environment_secrets = {
    SESSION_SECRET = "arn:aws:ssm:ap-southeast-2:421089614203:parameter/Production/FieldStaffPortal/SESSION_SECRET"
  }
}
