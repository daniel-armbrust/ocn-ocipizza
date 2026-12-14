#
# bastion/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que receberá o Bastion."
  type        = string
}

variable "target_subnet_id" {
  description = "OCID da subnet da VCN-OKE onde o Bastion terá seu endpoint privado."
  type        = string
}

variable "kubernetes_api_private_ip" {
  description = "Endereço IPv4 privado do endpoint do Kubernetes API Server."
  type        = string
}

variable "ssh_public_key" {
  description = "Conteúdo da chave pública usada pela sessão de port-forward."
  type        = string
}

variable "client_cidr_block_allow_list" {
  description = "CIDRs autorizados a iniciar sessões no Bastion; nulo usa o IP público atual do operador."
  type        = list(string)
  default     = null
  nullable    = true
}

variable "bastion_name" {
  description = "Nome do Bastion regional."
  type        = string
  default     = "ocipizza-bastion-gru"
}

variable "session_name" {
  description = "Nome da sessão de port-forward para o Kubernetes API Server."
  type        = string
  default     = "ocipizza-kube-api-port-forward-gru"
}

variable "target_port" {
  description = "Porta privada do Kubernetes API Server."
  type        = number
}

variable "session_ttl_in_seconds" {
  description = "Tempo de vida da sessão de port-forward em segundos."
  type        = number
  default     = 10800

  validation {
    condition     = var.session_ttl_in_seconds >= 1800 && var.session_ttl_in_seconds <= 10800
    error_message = "A sessão deve durar entre 30 minutos e 3 horas."
  }
}

variable "max_session_ttl_in_seconds" {
  description = "Tempo máximo de vida das sessões hospedadas pelo Bastion."
  type        = number
  default     = 10800
}
