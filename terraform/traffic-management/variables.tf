#
# traffic-management/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que hospeda as políticas de tráfego."
  type        = string
}

variable "public_zone_id" {
  description = "OCID da zona DNS pública da aplicação."
  type        = string
}

variable "production_gru_public_ip" {
  description = "IP público do Load Balancer de produção em GRU."
  type        = string
}

variable "staging_gru_public_ip" {
  description = "IP público do Load Balancer de homologação em GRU."
  type        = string
}

variable "production_domain" {
  description = "Domínio público usado pelo ambiente de produção."
  type        = string
}

variable "staging_domain" {
  description = "Domínio público usado pelo ambiente de homologação."
  type        = string
}
