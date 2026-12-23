#
# resource-scheduler/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que contém os schedules das Functions."
  type        = string
}

variable "region" {
  description = "Região OCI em que os schedules das Functions foram criados."
  type        = string
}

variable "schedule_names" {
  description = "Nomes dos schedules externos que devem ser removidos no destroy."
  type        = map(string)
}
