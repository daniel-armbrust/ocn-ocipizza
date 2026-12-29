#
# waf/outputs.tf
#

output "policy_id" {
  description = "OCID da política WAF regional usada pelo OCI Native Ingress."
  value       = oci_waf_web_app_firewall_policy.this.id
}
