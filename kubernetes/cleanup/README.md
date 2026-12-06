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

O ambiente é definido por `CLEANUP_ENVIRONMENT`, que aceita `homol` ou `prod`.
O valor padrão da pipeline é `homol`, para que a execução sem substituição
explícita remova o ambiente de homologação. Para remover produção, informe
`CLEANUP_ENVIRONMENT=prod` na execução manual.
O Build Spec possui um step explícito para cada recurso. Cada recurso possui
seu próprio diretório e entrypoint de cleanup, permitindo adicionar novos
Ingress Controllers sem misturar seus scripts. Os entrypoints reutilizam os
scripts operacionais específicos de cada componente.

O `cert-manager` não é removido, pois pode ser utilizado por outros
componentes do cluster.
