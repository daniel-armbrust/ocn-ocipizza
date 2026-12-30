# OCI Pizza

![Logo OCI Pizza](docs/img/ocipizza-logo.png)

O OCI Pizza é uma aplicação cloud native de referência criada para estudar, na
prática, conceitos de arquitetura de microsserviços e desenvolvimento de
aplicações modernas na Oracle Cloud Infrastructure (OCI).

O projeto demonstra separação de domínios, APIs REST, autenticação,
mensageria, persistência, armazenamento de objetos, containers, observabilidade,
infraestrutura como código e execução local e no OCI.

Toda a aplicação é desenvolvida em Python 3.11, utilizando FastAPI como
principal framework para as APIs REST, serviços web e integração com os
componentes da arquitetura.

A aplicação foi projetada para executar localmente com Docker Compose e para
ser implantada na OCI utilizando os mesmos serviços e contratos. O ambiente
local substitui serviços gerenciados por componentes compatíveis, permitindo
desenvolvimento sem dependência de uma conta OCI. Na OCI, endpoints,
credenciais e autenticação são trocados pelas configurações dos serviços
gerenciados, mantendo a mesma aplicação e o mesmo comportamento esperado.

## Disclaimer

Este repositório é um projeto de estudos **NÃO OFICIAL**, criado para
demonstrar conceitos de desenvolvimento de aplicações cloud-native,
microsserviços, containers, Kubernetes, Infrastructure as Code e serviços da
Oracle Cloud Infrastructure (OCI).

O conteúdo reflete exclusivamente o entendimento e as experiências do autor.
Ele **NÃO SUBSTITUI** a documentação oficial da Oracle e é disponibilizado
**SEM GARANTIAS** de funcionamento, precisão, segurança, compatibilidade ou
adequação para ambientes de produção.

A OCI evolui continuamente, com novos serviços, funcionalidades, versões e
mudanças em limites, preços e comportamentos. Por isso, exemplos,
configurações e procedimentos deste repositório podem ficar desatualizados.

O autor não se responsabiliza por perdas, danos, indisponibilidade, custos,
incidentes de segurança ou quaisquer outras consequências, diretas ou
indiretas, decorrentes do uso total ou parcial deste conteúdo. A utilização
dos exemplos, códigos e configurações deste repositório é de inteira
responsabilidade do usuário.

Antes de utilizar qualquer conteúdo, especialmente em ambientes reais,
consulte a [documentação oficial da Oracle Cloud Infrastructure](https://docs.oracle.com/en-us/iaas/Content/home.htm),
revise os impactos de segurança e custos e adapte as configurações às
necessidades do seu ambiente.

## Arquitetura Multi-Região da Aplicação

![Arquitetura Multi-Região da Aplicação](docs/img/ocipizza-arch-1.png)

## Instruções para agentes (`AGENTS.md`)

O repositório possui arquivos `AGENTS.md` distribuídos pelos diretórios para
registrar contexto, padrões e regras de trabalho para agentes de IA e demais
colaboradores. Esses arquivos existem para preservar decisões do projeto,
evitar alterações incompatíveis e manter a implementação consistente.

- O `AGENTS.md` da raiz define as regras gerais do monorepo, segurança,
  documentação, controle Git e fluxo de trabalho.
- O `services/AGENTS.md` define os padrões compartilhados pelos microsserviços,
  como organização interna, comunicação entre serviços, respostas HTTP e
  validação.
- Cada diretório de serviço pode possuir seu próprio `AGENTS.md`, com regras
  específicas da responsabilidade e da arquitetura daquele serviço. Essas
  instruções complementam as regras gerais e têm prioridade quando houver uma
  particularidade do serviço.
- Os diretórios de infraestrutura e automação podem possuir instruções próprias
  para orientar alterações em Kubernetes, Terraform ou CI/CD.

Antes de alterar qualquer componente, consulte o `AGENTS.md` da raiz, os
arquivos aplicáveis aos diretórios envolvidos e o `README.md` do serviço. As
instruções mais específicas devem ser consideradas em conjunto com as regras
gerais do repositório.

## Microsserviços

Cada microsserviço possui um `README.md` próprio. Consulte esse arquivo antes
de alterar ou integrar um serviço, pois ele contém responsabilidades,
configurações, endpoints, dependências e instruções específicas.

| Serviço | Responsabilidade |
| --- | --- |
| `user-service` | Usuários, autenticação, tokens JWT, confirmação de e-mail, senhas, sessões e endereços. |
| `pizza-service` | Catálogo de pizzas, categorias, preços, disponibilidade e imagens. |
| `delivery-service` | Áreas de entrega, faixas de CEP, taxa e prazo estimado. |
| `order-service` | Criação, consulta, atualização e administração de pedidos, preservando snapshots da compra. |
| `notification-service` | Consumo de mensagens e envio de e-mails transacionais. |
| `frontend-service` | Interface web pública e BFF para sessões, formulários e chamadas aos microsserviços. |
| `admin-service` | Painel administrativo para usuários, pizzas, entregas, pedidos e operações da cozinha. |
| `chatbot-service` | |

<!-- TODO: Documentar a responsabilidade do chatbot-service quando a implementação estiver disponível. -->

Os serviços são proprietários dos seus próprios dados. A comunicação entre
domínios ocorre por APIs ou mensagens, nunca por acesso direto ao banco de
dados de outro microsserviço.

## Serviços utilizados na OCI

| Capacidade | Serviço OCI | Uso no OCI Pizza |
| --- | --- | --- |
| Persistência NoSQL | OCI NoSQL | Catálogo, pedidos e áreas de entrega, conforme o provider configurado. |
| Persistência relacional | MySQL Database Service | Dados relacionais do `user-service` e providers alternativos. |
| Cache e sessões | OCI Cache | Sessões e dados temporários quando o Redis local for substituído na OCI. |
| Observabilidade | OCI Logging | Centralização dos logs fora do ambiente local. |
| Execução de containers | Container Instances | Execução de containers sem gerenciamento direto de nós. |
| Orquestração | OKE | Execução orquestrada dos microsserviços em Kubernetes. |
| Imagens | Container Registry | Armazenamento e distribuição das imagens dos serviços. |
| Arquivos e imagens | Object Storage | Imagens das pizzas e outros objetos. |
| E-mails | Email Delivery | Envio de e-mails transacionais. |
| Mensageria | OCI Queue | Publicação e consumo de notificações assíncronas. |

Os serviços locais equivalentes imitam as funcionalidades necessárias da OCI:

| Serviço OCI | Componente local equivalente |
| --- | --- |
| OCI NoSQL | Container `nosql` |
| MySQL Database Service | Container `mysql` |
| OCI Cache | Container `redis` |
| OCI Logging | Logs enviados para `stdout` |
| Container Instances/OKE | Docker Compose local e manifestos Kubernetes |
| Container Registry | Imagens construídas localmente pelo Docker |
| Object Storage | Container `object-storage`, baseado em MinIO |
| Email Delivery | Container `mailpit`, acessado por SMTP |
| OCI Queue | Container `rabbitmq` |

Essa infraestrutura local existe justamente para imitar os fluxos essenciais
da OCI e permitir que a aplicação seja executada localmente com o mesmo modelo
de integração utilizado no ambiente OCI.

### OCI Web Application Firewall

O OCI Native Ingress associa a política regional do OCI Web Application
Firewall ao Load Balancer por meio da anotação
`oci-native-ingress.oraclecloud.com/waf-policy-ocid` na `IngressClass`. As
políticas são criadas pelo Terraform com os nomes `ocipizza-waf-gru` e
`ocipizza-waf-vcp`.

O pipeline não recebe os OCIDs dessas políticas como parâmetros. Durante a
renderização dos manifests, o script
`kubernetes/scripts/oci-native-ingress/apply-ingress-manifests.sh` consulta o
OCI WAF na região do destino, localiza a política pelo nome regional e injeta
seu OCID no manifesto. Essa abordagem evita que quatro parâmetros adicionais
sejam propagados ao Deployment Pipeline pelo trigger, que precisa transmitir
os parâmetros para resolver o `BUILDRUN_HASH`.

TODO: revisar essa estratégia caso o OCI DevOps passe a permitir a exclusão
seletiva de parâmetros no trigger. Se isso ocorrer, os OCIDs poderão voltar a
ser parâmetros explícitos sem afetar os demais valores do pipeline.

## Execução local

O ambiente local deve ser executado a partir da raiz do repositório usando o
`docker-compose.yaml` e os alvos do `Makefile`. Essa é a forma recomendada,
pois garante a ordem de inicialização, a rede e as configurações esperadas.

Para consultar os comandos disponíveis:

```bash
make help
```

Na primeira execução, reconstrua as imagens, inicialize a infraestrutura,
execute os bootstraps e, por fim, inicie os serviços da aplicação:

```bash
make rebuild
make development-bootstrap
make development-services
```

O alvo `development-bootstrap` inicia e aguarda a infraestrutura antes de
executar, em ordem, os scripts `bootstrap.sh` disponíveis. Os bootstraps podem
criar ou atualizar estruturas e dados de demonstração, portanto não precisam
ser executados em toda inicialização.

Depois que o ambiente estiver preparado, utilize o alvo abaixo para iniciar a
infraestrutura e os serviços da aplicação:

```bash
make development-up
```

O alvo `development` possui o mesmo fluxo de inicialização do
`development-up` e pode ser utilizado diretamente:

```bash
make development
```

Para iniciar somente a infraestrutura:

```bash
make development-infra
```

Para iniciar somente os microsserviços quando a infraestrutura já estiver
disponível:

```bash
make development-services
```

### Homologação local utilizando recursos reais do OCI

O projeto também permite executar os containers localmente utilizando os
providers reais do OCI. Esse fluxo não faz deployment na OCI: os processos
continuam sendo executados pelo Docker Compose na máquina local, mas podem
acessar OCI NoSQL, OCI Object Storage, OCI Queue e OCI Email Delivery.

Crie o arquivo local `.env.oci` (ele é ignorado pelo Git) e informe os
identificadores da tenancy e os parâmetros de autenticação. No mínimo, o
ambiente precisa definir:

- `NOSQL_COMPARTMENT_ID`;
- `OCI_QUEUE_ID` da fila `notifications-queue`;
- `OCI_EMAIL_DELIVERY_COMPARTMENT_ID`;
- `OCI_AUTH_MODE=config_file` e `OCI_HOST_CONFIG_FILE`, quando for utilizada
  autenticação por arquivo; ou `OCI_AUTH_MODE=instance_principal` quando a
  identidade OCI estiver disponível no ambiente de execução.

Depois, carregue as variáveis no shell e inicie o ambiente:

```bash
${EDITOR:-vi} .env.oci
source ./scripts/use-oci-env.sh
make development-oci
```

O script `scripts/use-oci-env.sh` valida a configuração e exporta os
providers `oci`, `oci_queue` e `oci` para NoSQL, Object Storage, mensageria e
e-mail, respectivamente. O alvo `development-oci` usa essas variáveis ao
iniciar os microsserviços. As dependências locais ainda declaradas no
`docker-compose.yaml`, como Redis ou MySQL quando necessárias por um serviço,
continuam sendo iniciadas localmente.

Esse fluxo é uma homologação local da integração com OCI. Ele não substitui o
bootstrap dos recursos, a configuração de IAM, a montagem do arquivo OCI nos
containers ou um deployment em Container Instances/OKE.

Para executar os `bootstrap.sh` dos serviços que possuem esse script:

```bash
make development-bootstrap
```

Os bootstraps podem recriar tabelas e dados de demonstração. Execute esse alvo
somente quando a reinicialização do ambiente local for desejada.

### Build e rebuild

Os comandos de construção atuam somente nos microsserviços da aplicação; não
reconstroem MySQL, NoSQL, RabbitMQ, Redis, Object Storage ou Mailpit:

```bash
make build
make rebuild
```

`build` utiliza o cache disponível. `rebuild` reconstrói as imagens sem cache.
Quando nenhum serviço é informado, todos os microsserviços habilitados no
Docker Compose são processados. Para construir somente uma imagem, acrescente o
nome do serviço ao comando:

```bash
make build pizza-service
make rebuild user-service
```

Também é possível selecionar mais de um serviço:

```bash
make rebuild pizza-service user-service
```

### Encerramento

```bash
make development-down
```

Para acompanhar os logs diretamente pelo Docker Compose:

```bash
docker compose logs --follow
```

Também é possível utilizar diretamente o Compose:

```bash
docker compose up -d
docker compose ps
docker compose logs -f
docker compose down
```

## Portas locais

| Componente | Porta no host |
| --- | ---: |
| `pizza-service` | `8001` |
| `user-service` | `8002` |
| `delivery-service` | `8003` |
| `order-service` | `8004` |
| `notification-service` | `8005` |
| `admin-service` | `8006` |
| `frontend-service` | `8010` |
| MySQL | `13306` |
| Oracle NoSQL | `18080` |
| RabbitMQ | `5672` |
| Redis | `16379` |
| Object Storage/MinIO | `9000` |
| Mailpit SMTP | `1025` |
| Mailpit Web UI | `8025` |

## Configuração e segurança

Os arquivos `.env.example` de cada serviço documentam as configurações locais.
Não versione arquivos `.env`, senhas, tokens, chaves privadas ou outros
segredos. Em ambientes OCI, prefira Instance Principal, Dynamic Groups, IAM
Policies e serviços de secrets em vez de credenciais estáticas.

## Pipelines do OCI DevOps

Os pipelines são criados pelo Terraform no projeto OCI DevOps e usam o Code
Repository espelhado do OCI Pizza. Neste momento, o pipeline independente e o
pipeline orquestrador do `admin-service` estão habilitados. Os demais
microsserviços serão adicionados seguindo o mesmo padrão.

### Pipeline independente do admin-service

O `admin-service` possui um Build Pipeline que publica sua imagem no OCIR e os
manifestos Kustomize no Artifact Registry. Ele também possui Deployment
Pipelines independentes de homologação e produção para GRU. O pipeline de
produção possui um stage `MANUAL_APPROVAL` antes do stage OKE; homologação é
aplicada sem aprovação. A implantação em VCP será adicionada quando o ambiente
de deployment correspondente for habilitado.

O `ocipizza-pipeline` também prepara o Kubernetes, instala o controlador e
registra o CRD do OCI Native Ingress. O `IngressClassParameters` é aplicado
diretamente pelo Managed Build depois que o CRD está disponível; o Deployment
Pipeline aplica os serviços e, somente depois, `IngressClass` e `Ingress`.

O hash da execução (`BUILDRUN_HASH`) identifica tanto a tag da imagem quanto a
versão dos manifestos no Artifact Registry. Assim, o deployment usa exatamente
os artefatos produzidos pelo build correspondente.

Os Managed Builds usam Oracle Linux 8, 2 OCPUs, 4 GB de memória e acesso
privado pela VCN de serviços. O timeout padrão de cada stage é 1.200 segundos.

### Ordem recomendada

Para uma alteração do `admin-service`, execute seu Build Pipeline e, depois, o
Deployment Pipeline de homologação ou produção correspondente. O namespace e o
OCI Native Ingress precisam estar disponíveis antes de aplicar os manifestos.

O `ocipizza-pipeline` executa os builds dos serviços, prepara namespaces e
Secrets, instala o controlador OCI Native Ingress e publica seus artefatos.
No Deployment Pipeline, um stage separado registra o CRD antes dos serviços;
os manifestos de Ingress só são aplicados depois que os backends estiverem
implantados.

#### Parâmetros previstos para os futuros pipelines Kubernetes

Os parâmetros abaixo ainda não são utilizados pelo pipeline independente do
`admin-service`. Eles documentam o contrato que será reutilizado quando o
pipeline completo e os pipelines de Kubernetes forem reintroduzidos.

O Terraform cria parâmetros para os pipelines Kubernetes futuros. O nome completo segue o
padrão `OKE_INGRESS_<DESTINO>_<PARAMETRO>`, em que `<DESTINO>` pode ser:

- `GRU_PROD`: produção em sa-saopaulo-1;
- `VCP_PROD`: produção em sa-vinhedo-1;
- `GRU_HOMOL`: homologação em sa-saopaulo-1;
- `VCP_HOMOL`: homologação em sa-vinhedo-1.

Não são criados parâmetros regionais com o prefixo do destino. Como os destinos
já são nomeados `GRU_*` e `VCP_*`, os scripts derivam `REGION_KEY` (`gru` ou
`vcp`) e `REGION_NAME` (`sa-saopaulo-1` ou `sa-vinhedo-1`) automaticamente.
Durante a execução, `REGION_NAME` é repassada internamente ao OCI CLI como
`OCI_REGION`; essa variável interna não é um parâmetro da pipeline.

O namespace também não é um parâmetro independente. O script o deriva do
ambiente do Build Spec: `prod` usa `ocipizza-prod` e `homol` usa
`ocipizza-homol`.

O ambiente também não é repetido em cada destino. Cada Build Spec define
`OKE_INGRESS_ENVIRONMENT` uma única vez (`prod` ou `homol`), e o script usa
esse valor para selecionar os overlays e derivar o namespace correspondente.

O host do Ingress também é derivado automaticamente: produção utiliza
`www.ocipizza.com.br` e homologação utiliza `homol.ocipizza.com.br`.

O nome do `IngressClass` segue o padrão fixo
`ocipizza-native-ingress-<ambiente>-<região>` e também é derivado pelo
script, sem parâmetro adicional na pipeline.

O nome do `IngressClassParameters` segue o padrão
`ocipizza-ingress-parameters-<ambiente>-<região>` e também é derivado
automaticamente.

| Parâmetro | Função |
| --- | --- |
| `CLUSTER_ID` | OCID do cluster OKE que receberá a instalação. |
| `REGION_KEY` | Chave lógica da região usada pelos overlays: `gru` ou `vcp`. |
| `REGION_NAME` | Nome oficial da região OCI, como `sa-saopaulo-1` ou `sa-vinhedo-1`. |
| `OCI_AUTH_MODE` | Método usado pelos workloads para acessar a OCI; é recebido externamente e, por padrão, usa `instance_principal`. Os scripts do OCI DevOps usam o parâmetro regional `OKE_INGRESS_<DESTINO>_OCI_AUTH_MODE`, cujo padrão é `resource_principal`. |
| `OCI_NATIVE_INGRESS_LOAD_BALANCER_COMPARTMENT_ID` | OCID do compartment onde o Load Balancer do Ingress será criado. |
| `OCI_NATIVE_INGRESS_LOAD_BALANCER_SUBNET_ID` | OCID da sub-rede usada pelo Load Balancer. |
| `OCI_NATIVE_INGRESS_RESERVED_PUBLIC_ADDRESS_ID` | OCID do endereço IPv4 público reservado associado ao Load Balancer. |
| `OCI_NATIVE_INGRESS_POLICY` | Política de balanceamento, por exemplo `LEAST_CONNECTIONS`. |
| `OCI_NATIVE_INGRESS_HTTP_LISTENER_PORT` | Porta HTTP anunciada pelo Load Balancer. |
| `OCI_NATIVE_INGRESS_LISTENER_CONNECTION_IDLE_TIMEOUT` | Timeout de conexão ociosa do listener, em segundos. |
| `OCI_NATIVE_INGRESS_HEALTHCHECK_INTERVAL_MILLISECONDS` | Intervalo entre verificações de saúde. |
| `OCI_NATIVE_INGRESS_HEALTHCHECK_TIMEOUT_MILLISECONDS` | Tempo máximo de cada verificação de saúde. |
| `OCI_NATIVE_INGRESS_HEALTHCHECK_RETRIES` | Quantidade de tentativas do health check antes de marcar o backend como indisponível. |
| `OCI_NATIVE_INGRESS_MIN_BANDWIDTH_MBPS` | Largura de banda mínima do Load Balancer. |
| `OCI_NATIVE_INGRESS_MAX_BANDWIDTH_MBPS` | Largura de banda máxima do Load Balancer. |
| `OCI_NATIVE_INGRESS_AUTH_TYPE` | Autenticação usada pelo OCI Native Ingress Controller; `instance` significa Instance Principal no chart do controlador. |

`OCI_AUTH_MODE` e `OCI_NATIVE_INGRESS_AUTH_TYPE` têm responsabilidades
diferentes: o primeiro autentica o OCI CLI usado pelo Managed Build; o segundo
é uma configuração do Helm Chart do OCI Native Ingress Controller. Por isso,
`OCI_NATIVE_INGRESS_AUTH_TYPE` recebe `instance`, e não
`instance_principal`.

Os Build Specs de Kubernetes ficam em:

```text
kubernetes/namespaces/build_spec_prod.yaml
kubernetes/namespaces/build_spec_homol.yaml
kubernetes/ingress-controllers/oci-native-ingress/build_spec_prod.yaml
kubernetes/ingress-controllers/oci-native-ingress/build_spec_homol.yaml
```

O Terraform correspondente está centralizado em `terraform/devops/`. O build do
`admin-service` fica em `build-pipelines/admin-service/` e seus deployments em
`deployment-pipelines/admin-service/`. Os demais serviços serão adicionados
seguindo o mesmo padrão.

## Qualidade e CI/CD

<!-- TODO: Implementar e documentar os comandos compartilhados de lint. -->
<!-- TODO: Implementar e documentar os testes automatizados. -->
<!-- TODO: Documentar os fluxos de CI/CD. -->

Consulte o `README.md` de cada microsserviço para obter instruções específicas
de execução, configuração e operação.
