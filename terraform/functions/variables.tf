#
# functions/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que hospeda a Application do OCI Functions."
  type        = string
}

variable "region_key" {
  description = "Chave curta da região usada nos nomes dos recursos."
  type        = string

  validation {
    condition     = contains(["gru", "vcp"], var.region_key)
    error_message = "region_key deve ser gru ou vcp."
  }
}

variable "subnet_ids" {
  description = "OCIDs das subnets privadas da VCN-SERVICES usadas pela Application."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) > 0 && alltrue([for subnet_id in var.subnet_ids : length(trimspace(subnet_id)) > 0])
    error_message = "subnet_ids deve conter ao menos um OCID de subnet válido."
  }
}
