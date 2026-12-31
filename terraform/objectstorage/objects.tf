# objectstorage/objects.tf
#

# Esvazia o bucket principal e aguarda a remoção assíncrona dos objetos na
# réplica de VCP antes que o Terraform remova a policy de replicação e os buckets.
resource "terraform_data" "pizza_images_objects" {
  input = {
    bucket_name    = oci_objectstorage_bucket.pizza_images.name
    namespace      = var.objectstorage_namespace
    region         = "sa-saopaulo-1"
    replica_region = local.destination_region
    script         = "${path.module}/scripts/delete-objects.sh"
  }

  depends_on = [oci_objectstorage_replication_policy.pizza_images]

  provisioner "local-exec" {
    when    = destroy
    command = "${self.input.script} ${self.input.bucket_name}"

    environment = {
      OCI_OBJECTSTORAGE_NAMESPACE = self.input.namespace
      OCI_REGION                  = self.input.region
      OCI_REPLICA_REGION          = try(self.input.replica_region, "sa-vinhedo-1")
    }
  }
}
