#
# resource-scheduler/scheduler.tf
#

# Remove durante o terraform destroy os schedules externos criados pelo OCI
# DevOps.
resource "terraform_data" "schedule_lifecycle" {
  for_each = local.schedules

  input = {
    schedule_name  = each.value
    compartment_id = var.compartment_id
    region         = var.region
    script         = "${path.module}/scripts/delete-schedules.sh"
  }

  provisioner "local-exec" {
    when    = destroy
    command = "${self.input.script} ${self.input.schedule_name}"

    environment = {
      OCI_COMPARTMENT_ID = self.input.compartment_id
      OCI_REGION         = self.input.region
    }
  }
}
