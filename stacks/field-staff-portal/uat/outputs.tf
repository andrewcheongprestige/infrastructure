output "alb_dns_name" {
  description = "Create a CNAME from uat.field.prestigeinhomecare.com.au to this."
  value       = module.field_staff_portal.alb_dns_name
}

output "certificate_arn" {
  value = module.field_staff_portal.certificate_arn
}

output "certificate_validation_records" {
  description = "Send these to the infrastructure manager, who adds the CNAME at the DNS host. Keep it in place for renewals."
  value       = module.field_staff_portal.certificate_validation_records
}

output "ssm_parameter_path" {
  value = module.field_staff_portal.ssm_parameter_path
}

output "eb_application_name" {
  value = module.field_staff_portal.eb_application_name
}

output "eb_environment_name" {
  value = module.field_staff_portal.eb_environment_name
}
