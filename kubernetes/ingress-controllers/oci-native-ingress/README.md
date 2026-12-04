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

O `build_spec.yaml` executa o script, renderiza o overlay escolhido com
`kubectl kustomize`, aplica o manifesto no cluster e publica o resultado como
artefato binário. Cada execução deve tratar uma combinação de ambiente e
região (`homol/gru`, `homol/vcp`, `prod/gru` ou `prod/vcp`).

Na pipeline, `KEEP_KUBECONFIG=true` mantém o kubeconfig temporário entre os
dois steps do Build Spec. Em uma execução manual, o arquivo é removido ao
final do script por padrão.

Variáveis adicionais utilizadas pelo instalador:

```text
OKE_CLUSTER_ID=<OCID do cluster OKE>
OKE_LOAD_BALANCER_COMPARTMENT_ID=<OCID do compartment do Load Balancer>
OKE_LOAD_BALANCER_SUBNET_ID=<OCID da subnet do Load Balancer>
OCI_REGION=sa-saopaulo-1|sa-vinhedo-1
OCI_AUTH_MODE=resource_principal
OCI_NATIVE_INGRESS_AUTH_TYPE=instance
```

O script não aplica os manifests da aplicação diretamente. Essa ordem é
intencional: o controlador precisa estar pronto antes de o
`IngressClassParameters`, o `IngressClass` e o `Ingress` serem aplicados pelo
Build Spec.

## Variáveis da pipeline

Antes de executar o Kustomize, o Build Pipeline deve exportar os placeholders
do overlay escolhido:

```text
DEPLOYMENT_ENVIRONMENT=homol|prod
REGION_KEY=gru|vcp
KUBERNETES_NAMESPACE=ocipizza-homol|ocipizza-prod
INGRESS_HOST=homol.ocipizza.com.br|www.ocipizza.com.br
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
OKE_LOAD_BALANCER_COMPARTMENT_ID=<OCID do compartment>
OKE_LOAD_BALANCER_SUBNET_ID=<OCID da subnet de Load Balancer>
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
`build_spec.yaml` fornece os valores acima como padrões, mas eles podem ser
substituídos sem alterar os manifests.

O renderizador deve executar `envsubst` somente para as variáveis definidas
acima e, em seguida, executar:

```bash
kubectl kustomize kubernetes/ingress-controllers/oci-native-ingress/overlays/prod/gru
```
