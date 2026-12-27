# objectstorage/objects.tf
#

# Esvazia o bucket principal antes que o Terraform tente removê-lo.
resource "terraform_data" "pizza_images_objects" {
  input = {
    bucket_name = oci_objectstorage_bucket.pizza_images.name
    namespace   = var.objectstorage_namespace
    region      = "sa-saopaulo-1"
    script      = "${path.module}/scripts/delete-objects.sh"
  }

  provisioner "local-exec" {
    when    = destroy
    command = "${self.input.script} ${self.input.bucket_name}"

    environment = {
      OCI_OBJECTSTORAGE_NAMESPACE = self.input.namespace
      OCI_REGION                  = self.input.region
    }
  }
}
