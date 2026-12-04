#
# public-ip/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que receberá o endereço IP reservado."
  type        = string
}

variable "region_key" {
  description = "Chave curta da região usada no nome administrativo do IP."
  type        = string

  validation {
    condition     = contains(["gru", "vcp"], var.region_key)
    error_message = "region_key deve ser gru ou vcp."
  }
}

variable "environment" {
  description = "Ambiente que utilizará o endereço reservado."
  type        = string
  default     = "prod"

  validation {
    condition     = contains(["homol", "prod"], var.environment)
    error_message = "environment deve ser homol ou prod."
  }
}
