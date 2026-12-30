#
# iam.tf
#

# Inclui as instâncias Compute e os Container Instances do compartment que
# utilizam Instance Principals ou Resource Principals.
resource "oci_identity_dynamic_group" "ocipizza_instances" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = var.iam_dynamic_group_name
  description    = "Workloads do OCI Pizza autorizados a utilizar os serviços gerenciados da aplicação."
  matching_rule  = "ANY {ALL {instance.compartment.id = '${var.compartment_id}'}, ALL {resource.type = 'computecontainerinstance', resource.compartment.id = '${var.compartment_id}'}}"
}

# Autoriza os workloads a consumir os serviços gerenciados sem conceder
# permissão para alterar seus recursos de controle.
resource "oci_identity_policy" "ocipizza_instance_principals" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = var.iam_policy_name
  description    = "Permissões dos Instance Principals utilizados pelos workloads do OCI Pizza."

  statements = [
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to read nosql-tables in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to manage nosql-rows in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to read buckets in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to manage objects in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to read queues in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to use queue-push in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to use queue-pull in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to use email-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to read secret-bundles in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to use log-content in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_instances.id} to read repos in compartment id ${var.compartment_id}",
  ]
}

# Agrupa as OCI Functions que executarão a emissão e a renovação dos
# certificados públicos do OCI Pizza por meio de Resource Principal.
resource "oci_identity_dynamic_group" "certificate_renewer" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = "ocipizza-certificate-renewer"
  description    = "Resource Principals das Functions responsáveis pelos certificados Let's Encrypt."
  matching_rule  = "ALL {resource.type = 'fnfunc', resource.compartment.id = '${var.compartment_id}'}"
}

# Permite à Function de GRU obter a conta ACME, publicar o challenge DNS-01 e
# criar ou renovar os certificados importados em GRU e VCP.
resource "oci_identity_policy" "certificate_renewer" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = "ocipizza-certificate-renewer"
  description    = "Permissões para administrar os certificados Let's Encrypt nas duas regiões."

  statements = [
    "Allow dynamic-group id ${oci_identity_dynamic_group.certificate_renewer.id} to read secret-bundles in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.certificate_renewer.id} to use dns-zones in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.certificate_renewer.id} to manage dns-records in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.certificate_renewer.id} to manage leaf-certificates in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.certificate_renewer.id} to manage leaf-certificate-versions in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.certificate_renewer.id} to read leaf-certificate-bundles in compartment id ${var.compartment_id}",
  ]
}

# Identifica os schedules que executam as Functions de renovação e autoriza o
# Resource Scheduler a invocá-las no compartment da aplicação.
resource "oci_identity_dynamic_group" "certificate_renewer_scheduler" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = "ocipizza-certificate-renewer-scheduler"
  description    = "Schedules que invocam as Functions de renovação de certificados."
  matching_rule  = "ALL {resource.type = 'resourceschedule', resource.compartment.id = '${var.compartment_id}'}"
}

resource "oci_identity_policy" "certificate_renewer_scheduler" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = "ocipizza-certificate-renewer-scheduler"
  description    = "Permissões do Resource Scheduler para invocar as Functions de certificados."

  statements = [
    "Allow dynamic-group id ${oci_identity_dynamic_group.certificate_renewer_scheduler.id} to manage functions-family in compartment id ${var.compartment_id}",
  ]
}

# Dynamic Group usado pelo OCI Native Ingress Controller com Instance Principal.
# O grupo contempla os worker nodes que executam o controlador no OKE.
resource "oci_identity_dynamic_group" "oke_native_ingress_controller" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = "${var.iam_dynamic_group_name}-native-ingress"
  description    = "Worker nodes que executam o OCI Native Ingress Controller."
  matching_rule  = "ALL {instance.compartment.id = '${var.compartment_id}'}"
}

# Permissões necessárias para o controlador criar Load Balancers, configurar a
# rede e gerenciar certificados TLS usados pelos recursos de Ingress.
resource "oci_identity_policy" "oke_native_ingress_controller" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = "${var.iam_policy_name}-native-ingress"
  description    = "Permissões do OCI Native Ingress Controller no compartment da aplicação."

  statements = [
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage load-balancers in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to use virtual-network-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage cabundles in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage cabundle-associations in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage leaf-certificates in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to read leaf-certificate-bundles in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage leaf-certificate-versions in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage certificate-associations in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to read certificate-authorities in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage certificate-authority-associations in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to read certificate-authority-bundles in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to read public-ips in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage floating-ips in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to manage waf-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to read cluster-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.oke_native_ingress_controller.id} to use tag-namespaces in compartment id ${var.compartment_id}",
  ]
}

# Agrupa os resource principals usados pelas conexões e pipelines do OCI
# DevOps dentro do compartment da aplicação.
resource "oci_identity_dynamic_group" "ocipizza_devops" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = var.devops_dynamic_group_name
  description    = "Resource Principals utilizados pelo OCI DevOps do OCI Pizza."
  matching_rule = join(" ", [
    "ANY {",
    "ALL {resource.type = 'devopsdeploypipeline', resource.compartment.id = '${var.compartment_id}'},",
    "ALL {resource.type = 'devopsbuildpipeline', resource.compartment.id = '${var.compartment_id}'},",
    "ALL {resource.type = 'devopsrepository', resource.compartment.id = '${var.compartment_id}'},",
    "ALL {resource.type = 'devopsconnection', resource.compartment.id = '${var.compartment_id}'}",
    "}",
  ])
}

# Permissões usadas para obter o código do GitHub, construir e publicar imagens
# no OCIR e realizar deployments nos clusters OKE. As permissões de Container
# Instances antecipam os deployments desses workloads pela pipeline.
resource "oci_identity_policy" "ocipizza_devops" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = var.devops_policy_name
  description    = "Permissões das pipelines do OCI DevOps do OCI Pizza."

  statements = [
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage devops-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage functions-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage resource-schedule-family in compartment id ${var.compartment_id}",
    # Permite ao Build Pipeline localizar a policy WAF regional pelo nome antes
    # de renderizar os manifests do OCI Native Ingress.
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to read waf-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage repos in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage generic-artifacts in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to read all-artifacts in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to read secret-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to use ons-topics in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to use cabundles in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to use subnets in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to use vnics in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to use dhcp-options in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to use network-security-groups in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage cluster in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage compute-container-instances in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage compute-containers in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage nosql-tables in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage nosql-rows in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage mysql-family in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to read buckets in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to manage objects in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to use log-content in compartment id ${var.compartment_id}",
    "Allow dynamic-group id ${oci_identity_dynamic_group.ocipizza_devops.id} to use fn-invocation in compartment id ${var.compartment_id}",
  ]
}

# Autoriza os serviços gerenciados da OCI a operar os recursos necessários ao
# OKE, ao acesso do FaaS às redes das Applications do OCI Functions e à
# replicação regional do Object Storage.
resource "oci_identity_policy" "ocipizza_service_principals" {
  provider = oci.gru

  compartment_id = var.tenancy_id
  name           = var.service_principals_policy_name
  description    = "Permissões dos serviços gerenciados utilizados pelo OCI Pizza."

  statements = [
    "Allow service oke to manage private-ips in compartment id ${var.compartment_id}",
    "Allow service FaaS to use virtual-network-family in compartment id ${var.compartment_id}",
    "Allow service objectstorage-sa-saopaulo-1 to manage object-family in compartment id ${var.compartment_id}",
    "Allow service objectstorage-sa-vinhedo-1 to manage object-family in compartment id ${var.compartment_id}",
  ]
}
