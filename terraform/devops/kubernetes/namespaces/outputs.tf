#
# devops/kubernetes/namespaces/outputs.tf
#

output "stage_ids" {
  description = "OCIDs dos Managed Builds de namespace indexados por ambiente."
  value = {
    for environment, stage in oci_devops_build_pipeline_stage.create_namespaces : environment => stage.id
  }
}
