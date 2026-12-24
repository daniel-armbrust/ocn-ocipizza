#
# traffic-management/outputs.tf
#

output "steering_policy_ids" {
  description = "OCIDs das Steering Policies por ambiente."
  value = {
    for environment, policy in oci_dns_steering_policy.this :
    environment => policy.id
  }
}

output "steering_policy_attachment_ids" {
  description = "OCIDs dos anexos das Steering Policies por ambiente."
  value = {
    for environment, attachment in oci_dns_steering_policy_attachment.this :
    environment => attachment.id
  }
}

