# OCI Native Ingress Controller

Este diretório contém os recursos Kubernetes gerenciados pelo Kustomize para
o OCI Native Ingress Controller:

```text
oci-native-ingress/
├── base/
│   ├── ingress.yaml
│   ├── ingressclass.yaml
│   ├── ingressclassparameters.yaml
│   └── kustomization.yaml
└── overlays/
    ├── homol/gru/
    │   ├── ingress.yaml
    │   ├── ingressclass.yaml
    │   └── ingressclassparameters.yaml
    ├── homol/vcp/
    ├── prod/gru/
    └── prod/vcp/
```

`base/` contém somente os recursos reutilizáveis e valores neutros. Cada
overlay define a namespace, o sufixo dos nomes e os valores específicos de
ambiente/região em um arquivo próprio para cada recurso. Assim, OCIDs, host, política e
referências entre `Ingress`, `IngressClass` e `IngressClassParameters` não
ficam misturados na base.

O controlador é instalado no OKE como add-on ou pelo chart oficial. O
Kustomize gerencia o `IngressClass`, o `IngressClassParameters` e os recursos
`Ingress` que utilizam o controlador. A instalação do add-on deve ocorrer
antes da aplicação destes manifests.

## Instalação standalone pela pipeline

O arquivo `scripts/install-standalone.sh` instala o cert-manager e o chart
oficial do OCI Native Ingress Controller diretamente no cluster, sem utilizar
o add-on do OKE. O script obtém um kubeconfig temporário com
`oci ce cluster create-kubeconfig` e, por padrão, utiliza
`OCI_AUTH_MODE=resource_principal`, adequado ao OCI DevOps.

Os arquivos `build_spec_prod.yaml` e `build_spec_homol.yaml` executam o script
`scripts/apply-environment.sh`, que instala o controlador e aplica os overlays
de GRU e VCP do ambiente correspondente. Cada Managed Build publica os
manifestos renderizados como artefato binário.

O script mantém um kubeconfig temporário separado para cada cluster e remove
esses arquivos ao final da execução.

Variáveis adicionais utilizadas pelo instalador:

```text
OKE_CLUSTER_ID=<OCID do cluster OKE>
OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID=<OCID do compartment do Load Balancer>
OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID=<OCID da subnet do Load Balancer>
REGION_NAME=sa-saopaulo-1|sa-vinhedo-1
REGION_KEY=gru|vcp
# O wrapper deriva OCI_REGION de REGION_NAME antes de chamar o instalador.
OCI_REGION=<derivado internamente de REGION_NAME>
OCI_AUTH_MODE=resource_principal
OCI_NATIVE_INGRESS_AUTH_TYPE=instance
```

O script não aplica os manifests da aplicação diretamente. Essa ordem é
intencional: o controlador precisa estar pronto antes de o
`IngressClassParameters`, o `IngressClass` e o `Ingress` serem aplicados pelo
Build Spec.

## Variáveis da pipeline

A pipeline `Kubernetes` possui dois Managed Builds, um por ambiente:

```text
install-oci-native-ingress-prod
install-oci-native-ingress-homol
```

Antes desses stages, os Managed Builds `create-kubernetes-namespaces-prod` e
`create-kubernetes-namespaces-homol`, definidos em `kubernetes/namespaces/`,
aplicam os manifests `namespace.yaml` de cada ambiente nos clusters de GRU e
VCP. Dessa forma, os Kustomize dos serviços não precisam criar namespaces.

Cada Managed Build utiliza os parâmetros dos dois clusters do ambiente. O
Terraform cria conjuntos com os prefixos `OKE_INGRESS_GRU_PROD_`,
`OKE_INGRESS_VCP_PROD_`, `OKE_INGRESS_GRU_HOMOL_` e
`OKE_INGRESS_VCP_HOMOL_`.

```text
OKE_INGRESS_ENVIRONMENT=homol|prod
OCI_NATIVE_INGRESS_HOST=homol.ocipizza.com.br|www.ocipizza.com.br
OCI_NATIVE_INGRESS_CLASS_NAME=ocipizza-native-ingress-homol|ocipizza-native-ingress-prod
OCI_NATIVE_INGRESS_CLASS_PARAMETERS_NAME=ocipizza-ingress-parameters-homol|ocipizza-ingress-parameters-prod
OCI_NATIVE_INGRESS_POLICY=LEAST_CONNECTIONS
OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT=80
OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT=60
OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS=10000
OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS=3000
OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES=3
OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS=10
OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS=100
OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID=<OCID do endereço público reservado>
OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID=<OCID do compartment>
OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID=<OCID da subnet de Load Balancer>
```

`OCI_NATIVE_INGRESS_POLICY` é utilizado na annotation
`oci-native-ingress.oraclecloud.com/policy`. Já
`OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID` é aplicado ao campo
`spec.reservedPublicAddressId` de `IngressClassParameters`, conforme o
contrato do OCI Native Ingress Controller. O OCID deve ser fornecido pela
pipeline ou por uma variável segura; nunca deve ser gravado como segredo ou
valor específico de ambiente no Git.

As demais annotations do Load Balancer também são configuráveis pela pipeline:
porta do listener, timeout de conexão e parâmetros do health check. O
`build_spec_prod.yaml` e `build_spec_homol.yaml` recebem esses valores da
pipeline, permitindo substituí-los sem alterar os manifests.

O renderizador deve executar `envsubst` somente para as variáveis definidas
acima e, em seguida, executar:

```bash
kubectl kustomize kubernetes/ingress-controllers/oci-native-ingress/overlays/prod/gru
```
