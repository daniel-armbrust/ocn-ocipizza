#
# dns/public-zone/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que hospeda a zona DNS pública."
  type        = string
}

variable "load_balancer_public_ips" {
  description = "Endereços IPv4 reservados para os load balancers regionais."
  type        = map(string)

  validation {
    condition = (
      length(var.load_balancer_public_ips) == 4
      && contains(keys(var.load_balancer_public_ips), "gru")
      && contains(keys(var.load_balancer_public_ips), "homol_gru")
      && contains(keys(var.load_balancer_public_ips), "vcp")
      && contains(keys(var.load_balancer_public_ips), "homol_vcp")
    )
    error_message = "load_balancer_public_ips deve conter as chaves gru, homol_gru, vcp e homol_vcp."
  }
}

variable "email_dkim_records" {
  description = "Registros CNAME DKIM gerados pelo Email Delivery regional."
  type = map(object({
    domain = string
    value  = string
  }))
}
