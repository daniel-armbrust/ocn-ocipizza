#
# devops/ocipizza-pipeline/build-pipeline.tf
#

# Pipeline orquestrador da aplicação OCI Pizza.
resource "oci_devops_build_pipeline" "this" {
  project_id   = var.project_id
  display_name = local.pipeline_name
  description  = "Prepara o Kubernetes e realiza o deployment completo do OCI Pizza."

  build_pipeline_parameters {
    items {
      name          = "VAULT_ID"
      default_value = var.vault_id
      description   = "OCID do Vault que contém os Secrets usados pelos serviços Kubernetes."
    }

    items {
      name          = "REDIS_HOST"
      default_value = var.redis_host
      description   = "Nome DNS privado usado para acessar o OCI Cache."
    }

    items {
      name          = "OCI_AUTH_MODE"
      default_value = var.oci_auth_mode
      description   = "Modo de autenticação OCI usado na renderização dos manifestos."
    }

    dynamic "items" {
      for_each = local.kubernetes_pipeline_parameters

      content {
        name          = items.value.name
        default_value = items.value.default_value
        description   = items.value.description
      }
    }
  }
}
