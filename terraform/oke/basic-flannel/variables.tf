#
# oke/basic-flannel/variables.tf
#

variable "compartment_id" {
  description = "OCID do compartment que receberá o cluster OKE."
  type        = string
}

variable "region_key" {
  description = "Chave da região do cluster: gru ou vcp."
  type        = string

  validation {
    condition     = contains(["gru", "vcp"], var.region_key)
    error_message = "region_key deve ser gru ou vcp."
  }
}

variable "vcn_id" {
  description = "OCID da VCN-OKE onde o cluster será criado."
  type        = string
}

variable "load_balancer_subnet_id" {
  description = "OCID da sub-rede pública destinada aos Load Balancers do OKE."
  type        = string
}

variable "kube_api_subnet_id" {
  description = "OCID da sub-rede privada do endpoint do Kubernetes API."
  type        = string
}

variable "worker_subnet_id" {
  description = "OCID da sub-rede privada dos worker nodes."
  type        = string
}

variable "kubernetes_version" {
  description = <<-EOT
    Versão do Kubernetes usada pelo control plane e pelos worker nodes.
    O padrão acompanha duas versões menores atrás da linha estável atual
    documentada para este exemplo didático.
  EOT
  type        = string
  default     = "v1.34.10"
}

variable "worker_image_id" {
  description = "OCID opcional da imagem x86_64 dos worker nodes; se nulo, o OKE escolhe uma imagem compatível."
  type        = string
  default     = null
}

variable "ssh_public_key" {
  description = "Conteúdo da chave pública SSH instalada nos worker nodes."
  type        = string
}

variable "node_shape" {
  description = "Shape OCI usado pelos worker nodes do cluster."
  type        = string
  default     = "VM.Standard.E4.Flex"
}

variable "node_ocpus" {
  description = "Quantidade de OCPUs atribuída a cada worker node."
  type        = number
  default     = 2

  validation {
    condition     = var.node_ocpus > 0
    error_message = "node_ocpus deve ser maior que zero."
  }
}

variable "node_memory_gb" {
  description = "Quantidade de memória, em GB, atribuída a cada worker node."
  type        = number
  default     = 4

  validation {
    condition     = var.node_memory_gb > 0
    error_message = "node_memory_gb deve ser maior que zero."
  }
}

variable "node_pool_size" {
  description = "Quantidade de worker nodes no node pool."
  type        = number
  default     = 3

  validation {
    condition     = var.node_pool_size > 0 && floor(var.node_pool_size) == var.node_pool_size
    error_message = "node_pool_size deve ser um número inteiro maior que zero."
  }
}
