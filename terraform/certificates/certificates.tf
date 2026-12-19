#
# certificates/certificates.tf
#

# Registra no grafo do Terraform o ciclo de limpeza dos certificados que serão
# criados e renovados externamente pela Function certificate-renewer.
resource "terraform_data" "certificate_lifecycle" {
  for_each = local.certificate_names

  input = {
    certificate_name = each.value
    compartment_id   = var.compartment_id
    region           = var.region
    script           = "${path.module}/scripts/certificate-lifecycle.sh"
  }

  provisioner "local-exec" {
    command = "${self.input.script} apply ${self.input.certificate_name}"

    environment = {
      COMPARTMENT_ID = self.input.compartment_id
      OCI_REGION     = self.input.region
    }
  }

  provisioner "local-exec" {
    when    = destroy
    command = "${self.input.script} destroy ${self.input.certificate_name}"

    environment = {
      COMPARTMENT_ID = self.input.compartment_id
      OCI_REGION     = self.input.region
    }
  }
}
