#
# devops/ocipizza-pipeline/bootstrap/build-pipeline.tf
#

# Configura a replicação assíncrona do MySQL antes dos bootstraps dependentes.
resource "oci_devops_build_pipeline_stage" "mysql" {
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "bootstrap-mysql"
  description               = "Configura e valida a replicação MySQL de GRU para VCP."

  build_pipeline_stage_predecessor_collection {
    items {
      id = var.build_pipeline_id
    }
  }

  build_source_collection {
    items {
      branch          = var.repository_branch
      connection_type = "DEVOPS_CODE_REPOSITORY"
      name            = "ocipizza-source"
      repository_id   = var.repository_id
      repository_url  = var.repository_url
    }
  }

  primary_build_source = "ocipizza-source"
  build_spec_file      = "terraform/mysql/bootstrap/bootstrap_spec.yaml"
  image                = var.build_runner_image

  build_runner_shape_config {
    build_runner_type = "CUSTOM"
    ocpus             = var.build_runner_ocpus
    memory_in_gbs     = var.build_runner_memory_in_gbs
  }

  private_access_config {
    network_channel_type = "SERVICE_VNIC_CHANNEL"
    subnet_id            = var.private_subnet_id
  }

  # A conexão inicial do canal pode levar até uma hora entre as regiões.
  stage_execution_timeout_in_seconds = 3600
}

# Prepara o schema, o usuário e as migrations do user-service após o MySQL.
resource "oci_devops_build_pipeline_stage" "user_service" {
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "bootstrap-user-service"
  description               = "Prepara o banco e executa as migrations do user-service."

  build_pipeline_stage_predecessor_collection {
    items {
      id = oci_devops_build_pipeline_stage.mysql.id
    }
  }

  build_source_collection {
    items {
      branch          = var.repository_branch
      connection_type = "DEVOPS_CODE_REPOSITORY"
      name            = "ocipizza-source"
      repository_id   = var.repository_id
      repository_url  = var.repository_url
    }
  }

  primary_build_source = "ocipizza-source"
  build_spec_file      = "services/user-service/bootstrap_spec.yaml"
  image                = var.build_runner_image

  build_runner_shape_config {
    build_runner_type = "CUSTOM"
    ocpus             = var.build_runner_ocpus
    memory_in_gbs     = var.build_runner_memory_in_gbs
  }

  private_access_config {
    network_channel_type = "SERVICE_VNIC_CHANNEL"
    subnet_id            = var.private_subnet_id
  }

  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}

# Inicializa os dados do pizza-service nos recursos OCI previamente criados.
resource "oci_devops_build_pipeline_stage" "pizza_service" {
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "bootstrap-pizza-service"
  description               = "Inicializa os dados do pizza-service nos recursos OCI."

  build_pipeline_stage_predecessor_collection {
    items {
      id = var.build_pipeline_id
    }
  }

  build_source_collection {
    items {
      branch          = var.repository_branch
      connection_type = "DEVOPS_CODE_REPOSITORY"
      name            = "ocipizza-source"
      repository_id   = var.repository_id
      repository_url  = var.repository_url
    }
  }

  primary_build_source = "ocipizza-source"
  build_spec_file      = "services/pizza-service/bootstrap_spec.yaml"
  image                = var.build_runner_image

  build_runner_shape_config {
    build_runner_type = "CUSTOM"
    ocpus             = var.build_runner_ocpus
    memory_in_gbs     = var.build_runner_memory_in_gbs
  }

  private_access_config {
    network_channel_type = "SERVICE_VNIC_CHANNEL"
    subnet_id            = var.private_subnet_id
  }

  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}

# Inicializa as áreas de entrega do delivery-service nos recursos OCI.
resource "oci_devops_build_pipeline_stage" "delivery_service" {
  build_pipeline_id         = var.build_pipeline_id
  build_pipeline_stage_type = "BUILD"
  display_name              = "bootstrap-delivery-service"
  description               = "Inicializa as áreas de entrega do delivery-service."

  build_pipeline_stage_predecessor_collection {
    items {
      id = var.build_pipeline_id
    }
  }

  build_source_collection {
    items {
      branch          = var.repository_branch
      connection_type = "DEVOPS_CODE_REPOSITORY"
      name            = "ocipizza-source"
      repository_id   = var.repository_id
      repository_url  = var.repository_url
    }
  }

  primary_build_source = "ocipizza-source"
  build_spec_file      = "services/delivery-service/bootstrap_spec.yaml"
  image                = var.build_runner_image

  build_runner_shape_config {
    build_runner_type = "CUSTOM"
    ocpus             = var.build_runner_ocpus
    memory_in_gbs     = var.build_runner_memory_in_gbs
  }

  private_access_config {
    network_channel_type = "SERVICE_VNIC_CHANNEL"
    subnet_id            = var.private_subnet_id
  }

  stage_execution_timeout_in_seconds = var.stage_execution_timeout_in_seconds
}
