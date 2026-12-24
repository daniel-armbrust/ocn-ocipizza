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

variable "function_env" {
  description = "Ambiente ACME administrado pela Application."
  type        = string

  validation {
    condition     = contains(["production", "staging"], var.function_env)
    error_message = "function_env deve ser production ou staging."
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

variable "oci_dns_zone_id" {
  description = "OCID da zona DNS pública usada nos desafios ACME DNS-01."
  type        = string

  validation {
    condition     = length(trimspace(var.oci_dns_zone_id)) > 0
    error_message = "oci_dns_zone_id deve ser informado."
  }
}

variable "acme_email" {
  description = "E-mail operacional usado no registro da conta ACME."
  type        = string

  validation {
    condition     = can(regex("^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$", var.acme_email))
    error_message = "acme_email deve conter um endereço de e-mail válido."
  }
}

variable "oci_acme_account_secret_id" {
  description = "OCID do Secret do Vault com a conta ACME usada pela Application."
  type        = string
}

variable "oci_certificate_name" {
  description = "Nome do certificado administrado no OCI Certificates."
  type        = string
}

variable "oci_secondary_certificate_name" {
  description = "Nome do certificado equivalente mantido na segunda região."
  type        = string
}

variable "oci_secondary_region" {
  description = "Região do certificado equivalente mantido pela Function."
  type        = string
}

variable "certificate_domain" {
  description = "Domínio DNS protegido pelo certificado."
  type        = string
}

variable "acme_directory_url" {
  description = "URL do diretório ACME usado pela Application."
  type        = string
}

variable "renew_before_days" {
  description = "Quantidade mínima de dias restantes para iniciar a renovação."
  type        = number
  default     = 5
}

variable "dns_ttl_seconds" {
  description = "TTL, em segundos, dos registros TXT temporários do desafio ACME."
  type        = number
  default     = 5
}

variable "dns_propagation_timeout_seconds" {
  description = "Tempo máximo, em segundos, para aguardar a propagação DNS."
  type        = number
  default     = 120
}

variable "dns_propagation_interval_seconds" {
  description = "Intervalo, em segundos, entre consultas de propagação DNS."
  type        = number
  default     = 10
}

variable "dns_resolver_nameservers" {
  description = "Resolvers DNS públicos usados para confirmar a propagação."
  type        = list(string)
  default     = ["8.8.8.8", "1.1.1.1"]
}

variable "log_level" {
  description = "Nível mínimo dos logs emitidos pela Function."
  type        = string
  default     = "INFO"
}
