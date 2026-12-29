#
# waf/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que hospedará a política regional do WAF."
  type        = string
}

variable "region_key" {
  description = "Chave curta da região usada no nome da política."
  type        = string

  validation {
    condition     = contains(["gru", "vcp"], var.region_key)
    error_message = "region_key deve ser gru ou vcp."
  }
}
