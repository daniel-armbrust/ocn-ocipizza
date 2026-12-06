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

1. Namespace da aplicação em GRU e VCP;
2. OCI Native Ingress Controller e seu namespace técnico.

A pipeline remove os dois ambientes (`homol` e `prod`) em GRU e VCP na mesma
execução. Não existe seleção de apenas um ambiente: o objetivo é eliminar os
recursos criados pela pipeline `kubernetes`.
O Build Spec possui um step explícito para cada recurso. Cada recurso possui
seu próprio diretório e entrypoint de cleanup, permitindo adicionar novos
Ingress Controllers sem misturar seus scripts. Os entrypoints reutilizam os
scripts operacionais específicos de cada componente.

O cleanup também remove o `cert-manager` instalado pelo pipeline do OCI Native
Ingress, incluindo seus recursos cluster-scoped (CRDs, RBAC e webhooks).
