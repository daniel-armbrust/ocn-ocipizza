#
# devops/kubernetes/ingress-controllers/outputs.tf
#

output "stage_ids" {
  description = "OCIDs dos Managed Build stages de Ingress por ambiente."
  value = {
    for environment, stage in oci_devops_build_pipeline_stage.install_oci_native_ingress : environment => stage.id
  }
}
