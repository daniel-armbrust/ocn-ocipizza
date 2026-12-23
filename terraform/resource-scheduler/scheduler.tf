#
# resource-scheduler/scheduler.tf
#

# Registra no grafo do Terraform os schedules criados pelo pipeline do OCI
# DevOps e remove esses recursos externos durante o terraform destroy.
resource "terraform_data" "schedule_lifecycle" {
  for_each = local.schedules

  input = {
    schedule_name  = each.value
    compartment_id = var.compartment_id
    region         = var.region
    script         = "${path.module}/scripts/schedule-lifecycle.sh"
  }

  provisioner "local-exec" {
    command = "${self.input.script} apply ${self.input.schedule_name}"

    environment = {
      OCI_COMPARTMENT_ID = self.input.compartment_id
      OCI_REGION         = self.input.region
    }
  }

  provisioner "local-exec" {
    when    = destroy
    command = "${self.input.script} destroy ${self.input.schedule_name}"

    environment = {
      OCI_COMPARTMENT_ID = self.input.compartment_id
      OCI_REGION         = self.input.region
    }
  }
}
