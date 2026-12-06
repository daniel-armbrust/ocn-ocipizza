# Cleanup Kubernetes

Este diretório contém o Build Spec da pipeline destrutiva de cleanup dos
recursos Kubernetes da OCI Pizza.

A pipeline OCI DevOps correspondente é criada em
`terraform/devops/kubernetes-cleanup/` e se chama `kubernetes-cleanup`.

```text
cleanup/
├── build_spec.yaml
├── namespaces/
│   └── remove-namespaces.sh
└── oci-native-ingress/
    └── remove-oci-native-ingress.sh
```

O fluxo remove, nesta ordem:

1. Ingresses, `IngressClass` e `IngressClassParameters` de GRU e VCP;
2. OCI Native Ingress Controller e seu namespace técnico;
3. Namespaces da aplicação em GRU e VCP.

A pipeline remove os dois ambientes (`homol` e `prod`) em GRU e VCP na mesma
execução. Não existe seleção de apenas um ambiente: o objetivo é eliminar os
recursos criados pela pipeline `kubernetes`.
O Build Spec possui um step explícito para cada recurso. Cada recurso possui
seu próprio diretório e entrypoint de cleanup, permitindo adicionar novos
Ingress Controllers sem misturar seus scripts. Os entrypoints reutilizam os
scripts operacionais específicos de cada componente.

O cleanup também remove o `cert-manager` instalado pelo pipeline do OCI Native
Ingress, incluindo seus recursos cluster-scoped (CRDs, RBAC e webhooks).

Os Load Balancers têm a remoção solicitada pelo OCI Native Ingress Controller
durante a exclusão dos objetos `Ingress`. Os IPs públicos reservados permanecem
gerenciados pelo Terraform e não são excluídos por esta pipeline.

As exclusões aguardam a confirmação do Kubernetes, mas possuem timeout padrão
de 60 segundos (`DELETE_TIMEOUT`). Se um finalizer ou Load Balancer não for
removido nesse período, a pipeline falha explicitamente para permitir análise e
uma nova execução, sem permanecer bloqueada indefinidamente.
