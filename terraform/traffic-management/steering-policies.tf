#
# traffic-management/steering-policies.tf
#

# Cria uma Steering Policy Failover para cada domínio público da aplicação.
resource "oci_dns_steering_policy" "this" {
  for_each = local.policies

  compartment_id = var.compartment_id
  display_name   = each.value.display_name
  template       = "FAILOVER"
  ttl            = 30

  # Por enquanto, o único destino elegível é o Load Balancer de GRU.
  answers {
    name  = each.value.answer_name
    pool  = each.value.pool
    rdata = each.value.rdata
    rtype = "A"
  }

  # O template FAILOVER exige FILTER, PRIORITY e LIMIT nessa ordem.
  rules {
    rule_type = "FILTER"

    default_answer_data {
      answer_condition = "answer.isDisabled != true"
      should_keep      = true
    }
  }

  rules {
    rule_type = "PRIORITY"

    default_answer_data {
      answer_condition = "answer.pool == 'gru'"
      value            = 1
    }
  }

  rules {
    rule_type     = "LIMIT"
    default_count = 1
  }
}

# Anexa cada política ao domínio correspondente da zona DNS pública.
resource "oci_dns_steering_policy_attachment" "this" {
  for_each = local.policies

  display_name       = "attachment-${each.value.display_name}"
  domain_name        = each.value.domain_name
  steering_policy_id = oci_dns_steering_policy.this[each.key].id
  zone_id            = var.public_zone_id
}

