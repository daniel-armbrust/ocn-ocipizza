# artifact-registry/artifacts.tf

# Remove os manifestos publicados pelo pipeline antes de excluir o repositório
# Generic do Artifact Registry durante um terraform destroy.
resource "terraform_data" "kubernetes_manifest_artifacts" {
  input = {
    compartment_id = var.compartment_id
    region         = var.region_key == "gru" ? "sa-saopaulo-1" : "sa-vinhedo-1"
    repository_id  = oci_artifacts_repository.kubernetes_manifests.id
    script         = "${path.module}/scripts/delete-artifacts.sh"
  }

  provisioner "local-exec" {
    when    = destroy
    command = "${self.input.script} ${self.input.repository_id}"

    environment = {
      OCI_COMPARTMENT_ID = self.input.compartment_id
      OCI_REGION         = self.input.region
    }
  }
}
