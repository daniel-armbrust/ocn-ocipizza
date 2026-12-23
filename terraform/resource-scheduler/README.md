# Resource Scheduler

Este módulo registra no grafo do Terraform os schedules das Functions criados
externamente pelo pipeline do OCI DevOps.

Os schedules não são criados pelo Terraform. Durante o `terraform destroy`, o
script `scripts/schedule-lifecycle.sh` procura cada schedule pelo nome na
região configurada e o remove quando ele existir.

Se o schedule já tiver sido removido, a operação termina com sucesso. A
exclusão é feita antes das Applications e Functions quando o módulo é ligado a
elas com `depends_on` no módulo raiz.
