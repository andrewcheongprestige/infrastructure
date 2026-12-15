# The field staff portal (HUB-721). Its module is a copy of the client portal's, kept separate on purpose so a change for one cannot
# touch the other: the same hosting (a single Elastic Beanstalk Docker instance behind the shared Hub 1.0 load balancer, selected by
# hostname), with its own names, secrets and application.
module "field_staff_portal" {
  source = "../../../modules/field-staff-portal"

  environment = "UAT"
  hostname    = "uat.field.prestigeinhomecare.com.au"

  # Existing Prestige VPC. Private subnets for the instances (private1 in 2a, private2 in 2b;
  # private3 has no route to the internet, so it is not used).
  vpc_id             = "vpc-0fb4846013ab42265"
  private_subnet_ids = ["subnet-09c611b599e257a5b", "subnet-0bb55669233793b0e"]

  # The Hub 1.0 UAT load balancer (also carries uat.recruitment and uat.client).
  shared_alb_name = "awseb--AWSEB-pJ8SZGoYPqFo"

  # Must not clash with an existing rule on the listener. 100 is the client portal; check the others first with
  # aws elbv2 describe-rules --listener-arn <the 443 listener>.
  listener_rule_priority = 110

  # UAT creates the Elastic Beanstalk application (Production will not).
  eb_application_name   = "paf-fieldstaffportal-reactapp"
  eb_environment_name   = "paf-fieldstaffportal-reactapp-uat"
  create_eb_application = true

  # The module's default is t3.micro (1 GiB, no swap). On 15 Dec 2026 a deploy stalled there: the build ran one core flat out
  # for 20 minutes, the instance stopped answering Beanstalk and SSM, and the deploy timed out. One change at a time, so this is
  # only a size increase. Revert to the default if it turns out not to be memory.
  instance_type = "t3.small"

  # Plain configuration. Not secret, so it lives here where changes are reviewed in git.
  # Each backend address must end with a slash (the portal's API client depends on it).
  environment_properties = {
    # The environment's name, the way the Hub and the other portals use NODE_ENV: "UAT" here and "Production" in Production.
    # The portal reads it in app/helpers/environment.server.ts (case-insensitive) to decide, for example, that session
    # cookies are Secure and when syslog logging may be switched on.
    NODE_ENV                 = "UAT"
    AUTH_API_BASE_URI        = "https://uat.thehub.prestigeinhomecare.com.au/auth/"
    INTEGRATION_API_BASE_URI = "https://uat.thehub.prestigeinhomecare.com.au/integration/"
  }

  # Secrets: Elastic Beanstalk reads these from SSM when the instance starts, so the values never appear
  # in the console, the bundle, the build log or the Terraform state. Create each one by hand first:
  # aws ssm put-parameter --type SecureString ... (see the SESSION_SECRET command in the runbook).
  environment_secrets = {
    SESSION_SECRET = "arn:aws:ssm:ap-southeast-2:421089614203:parameter/UAT/FieldStaffPortal/SESSION_SECRET"
  }
}
