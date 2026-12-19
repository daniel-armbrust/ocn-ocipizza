#
# certificates/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que hospedará os certificados importados pela Function."
  type        = string
}

variable "region" {
  description = "Região OCI em que os certificados serão administrados."
  type        = string
}

variable "region_key" {
  description = "Chave curta da região usada nos nomes dos certificados."
  type        = string

  validation {
    condition     = contains(["gru", "vcp"], var.region_key)
    error_message = "region_key deve ser gru ou vcp."
  }
}
