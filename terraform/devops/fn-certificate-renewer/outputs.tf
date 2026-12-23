# devops/fn-certificate-renewer/outputs.tf
#

output "build_pipeline_id" {
  description = "OCID do Build Pipeline da Function fn-certificate-renewer."
  value       = oci_devops_build_pipeline.this.id
}

output "image_artifact_id" {
  description = "OCID do artefato Docker da Function fn-certificate-renewer."
  value       = oci_devops_deploy_artifact.image.id
}

output "image_delivery_stage_id" {
  description = "OCID do estágio que publica a imagem no OCIR."
  value       = oci_devops_build_pipeline_stage.deliver_image.id
}

output "function_provision_stage_id" {
  description = "OCID do estágio que cria ou atualiza as Functions após a publicação da imagem."
  value       = oci_devops_build_pipeline_stage.provision_functions.id
}
