#
# waf/policy.tf
#

# Política regional associada aos Load Balancers pelo OCI Native Ingress.
resource "oci_waf_web_app_firewall_policy" "this" {
  compartment_id = var.compartment_id
  display_name   = local.policy_name

  # Permite as requisições por padrão; regras específicas podem interrompê-las.
  actions {
    name = "allow-request"
    type = "ALLOW"
  }

  # Responde com 404 sem encaminhar chamadas públicas ao endpoint de saúde.
  actions {
    name = "block-health-endpoint"
    type = "RETURN_HTTP_RESPONSE"
    code = 404

    body {
      type = "STATIC_TEXT"
      text = "<html><body><h1>404 Not Found</h1></body></html>"
    }

    headers {
      name  = "Content-Type"
      value = "text/html; charset=utf-8"
    }
  }

  request_access_control {
    default_action_name = "allow-request"

    rules {
      type               = "ACCESS_CONTROL"
      name               = "block-health-endpoint"
      action_name        = "block-health-endpoint"
      condition          = "i_starts_with(http.request.url.path, '/health')"
      condition_language = "JMESPATH"
    }
  }
}
