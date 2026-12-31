# OCI Pizza — Terraform

Este diretório é o único root module Terraform do OCI Pizza. Ele provisiona a
infraestrutura multi-região, o IAM, os serviços gerenciados e os recursos de
OCI DevOps. O projeto não utiliza OCI Resource Manager.

## Arquitetura

A infraestrutura utiliza as regiões de São Paulo (`sa-saopaulo-1`) e Vinhedo
(`sa-vinhedo-1`). Os providers regionais são configurados em `providers.tf` e
repassados explicitamente aos módulos locais.

Os principais componentes são:

- VCNs de firewall, OKE, banco de dados e serviços;
- DRGs, Remote Peering e inspeção de tráfego pelos Compute Firewalls;
- clusters OKE em São Paulo e Vinhedo;
- OCI Cache com Redis 7, NoSQL, Object Storage e Queue;
- DNS, Logging, Network Load Balancers e IPs públicos reservados;
- Applications do OCI Functions conectadas às VCNs-SERVICES regionais;
- ciclo de vida dos certificados públicos importados no OCI Certificates;
- repositório privado de imagens do `pizza-service` no OCIR;
- IAM dos workloads, do OCI DevOps e dos serviços gerenciados;
- OCI Notifications, projeto OCI DevOps e conexão externa com o GitHub.

O módulo `waf/` cria uma política regional do OCI Web Application Firewall
para GRU e VCP. A política permite as demais rotas e bloqueia requisições cujo
caminho começa por `/health`, retornando HTTP 404 antes do encaminhamento aos
pods. O OCI Native Ingress associa a política ao Load Balancer por meio da
anotação `oci-native-ingress.oraclecloud.com/waf-policy-ocid` na
`IngressClass`.

Os OCIDs das políticas WAF não são parâmetros do OCI DevOps. Durante a
renderização dos manifests, o script
`kubernetes/scripts/oci-native-ingress/apply-ingress-manifests.sh` consulta a
política regional pelo nome `ocipizza-waf-gru` ou `ocipizza-waf-vcp` e injeta o
OCID na `IngressClass`. Essa decisão evita propagar quatro parâmetros extras ao
Deployment Pipeline, que precisa receber todos os parâmetros para resolver o
`BUILDRUN_HASH`. TODO: revisar esta estratégia se o OCI DevOps passar a
permitir a exclusão seletiva de parâmetros no trigger.

As tabelas `remote-peering-drg-rt` possuem rotas estáticas para todas as VCNs
locais, sempre com o attachment da VCN-FIREWALL regional como próximo salto.
Isso submete à inspeção o tráfego recebido pelo RPC antes de encaminhá-lo ao
destino. A distribuição `remote-peering-import` permanece associada a essas
tabelas, porém sem statements. A tabela `from-firewall-drg-rt` importa somente
os spokes locais e possui rotas estáticas para as redes da outra região por
meio do RPC. A exportação dinâmica dos attachments RPC permanece desabilitada
para impedir a reflexão de rotas.

A tabela regional `rt-to-firewall-ip` possui somente a rota padrão
`0.0.0.0/0` apontando ao NLB do firewall. Essa regra atende tanto as redes
privadas quanto a saída à Internet, que atravessa o firewall antes de utilizar
o NAT Gateway.

Cada região possui uma zona DNS privada independente chamada
`ocipizza.internal`. A cópia regional da zona pertence à sua própria Private
View, associada aos resolvers das VCNs de firewall, OKE, banco de dados e
serviços. As sub-redes dessas VCNs utilizam `VcnLocalPlusInternet` nos DHCP
Options e consultam automaticamente os registros da zona na região. A VCN
on-premises simulada não consulta essa zona.

Além da zona da aplicação, os resolvers das VCNs-SERVICES e FIREWALL associam
as Private Views padrão das demais VCNs da mesma região. Dessa forma, os
serviços, os Managed Build runners e os componentes de inspeção conseguem
resolver hostnames internos gerenciados pela OCI, como o endpoint privado do
Kubernetes API Server. As VCNs-OKE consultam somente a Private View regional
da aplicação e a default Private View da VCN-SERVICES regional, necessária
para resolver os destinos dos CNAMEs do OCI Cache. Como as duas zonas contêm o
contrato DNS completo, não existem listeners, forwarders nem regras de
forwarding DNS entre GRU e VCP.

Os registros A `mysql-gru.ocipizza.internal` e
`mysql-vcp.ocipizza.internal` identificam os endpoints físicos regionais. O
nome lógico `mysql-write.ocipizza.internal` aponta para o primary de GRU nas
duas zonas. `mysql-read.ocipizza.internal` utiliza split-horizon: aponta para
GRU na zona de GRU e para o secondary read-only na zona de VCP. Em um desastre,
a promoção de VCP exige atualizar `mysql-write` para o endpoint promovido.

O Redis segue o mesmo contrato. `redis-gru.ocipizza.internal` e
`redis-vcp.ocipizza.internal` identificam os clusters físicos. O CNAME
`redis-write.ocipizza.internal` aponta para o primary de GRU nas duas zonas;
`redis-read.ocipizza.internal` aponta para o cluster regional. Os Secrets dos
serviços que persistem sessões usam `redis-write`, pois o secondary de VCP é
read-only. Todos esses registros são CNAMEs para os FQDNs disponibilizados
pelo OCI Cache. Os Secrets Kubernetes usam o esquema `rediss://`, pois o OCI
Cache exige TLS na porta 6379. Como os aliases usam nomes próprios da aplicação
e o certificado é emitido para o FQDN gerenciado pela OCI, a URL desabilita
somente a validação do hostname com `ssl_check_hostname=false`, preservando a
validação da cadeia do certificado. O ambiente local continua usando
`redis://` com o container do Redis.

Os CNAMEs `queue-gru.ocipizza.internal` e
`queue-vcp.ocipizza.internal`, com TTL de 60 segundos, existem nas duas zonas.
Cada nome aponta para o hostname do `messages_endpoint` da OCI Queue da região
correspondente, sem armazenar protocolo ou caminho no registro DNS.

A VCN-OKE de cada região possui sub-redes próprias para Load Balancers,
worker nodes, endpoint privado do Kubernetes API e pods. A sub-rede privada de
pods reserva endereços para o futuro cluster Enhanced com OCI VCN-Native Pod
Networking; ela não é consumida pelos clusters Basic com Flannel atuais.

Os códigos OKE são separados por arquitetura em `oke/basic-flannel/` e
`oke/enhanced-virtual-nodes/`. O primeiro módulo cria os clusters Basic atuais
com Flannel e Managed Nodes. O segundo diretório está reservado para a futura
implementação dos clusters Enhanced com Virtual Nodes. Os blocos alternativos
permanecem documentados e comentados em `gru.tf` e `vcp.tf`; somente uma
arquitetura OKE deve ficar habilitada por região.

O módulo `email-delivery/` permanece no repositório, mas suas instanciações em
`gru.tf` e `vcp.tf` estão comentadas. Nenhum domínio, remetente ou DKIM do Email
Delivery é criado enquanto essa integração estiver desativada.

A VCN-SERVICES de cada região possui duas subnets: uma pública para Load
Balancers e outra privada para serviços. Cada subnet utiliza sua própria
Security List e sua própria Route Table. A Security List da subnet privada
permite ingresso e egresso IPv4 para todos os protocolos; nenhum NSG é usado
para o OCI Cache. As VCNs e subnets de serviços utilizam somente IPv4 para
manter compatibilidade com os private endpoints do OCI DevOps.

As Applications `fn-certificate-renewer` de produção e staging são criadas
somente em GRU, utilizando a subnet privada `services` da VCN-SERVICES como
contexto de rede compartilhado. O Terraform também cria o repositório privado
`ocipizza/fn-certificate-renewer` no OCIR, enquanto a pipeline será responsável
por criar e configurar as Functions a partir da imagem publicada. A Function
executada em GRU publica os certificados correspondentes em GRU e VCP. O OCI
Logging mantém Service Logs de invocação das Applications em GRU.

O dynamic group `ocipizza-certificate-renewer` contempla as Functions do
compartment e permite que a `fn-certificate-renewer` consulte as contas ACME
no Vault, publique challenges DNS-01 na zona pública e administre os
certificados importados no OCI Certificates. A configuração de cada instância
recebe o domínio, o Secret da conta ACME, o nome regional do certificado e a
URL do diretório ACME. O serviço FaaS pode utilizar a rede privada das
Applications, e os pipelines do OCI DevOps podem invocar a Function para
emitir o certificado inicial.

O módulo `certificates/` define nomes regionais para os certificados de
produção e staging que serão criados e renovados pela Function
`fn-certificate-renewer`. A Function executada em GRU publica a mesma cadeia
emitida pelo Let's Encrypt nos certificados correspondentes de GRU e VCP. Os
PEMs e as chaves privadas não passam pelo Terraform.
Durante o destroy, o módulo verifica associações e agenda a exclusão dos
certificados livres para a primeira data permitida pelo OCI Certificates
(pelo menos um dia depois), evitando recursos órfãos no tenancy.

## Scripts do Compute Firewall

O diretório `compute-firewall/scripts/` contém os scripts executados durante a
inicialização das instâncias do firewall. Arquivos de configuração, como
`squid.conf`, ficam em `compute-firewall/config/`.

### `configure-firewall.sh`

O script é enviado como `user_data` e executado pelo cloud-init. A instância
possui uma única VNIC privada, localizada na sub-rede do firewall.

Durante a inicialização, o script:

- desabilita o `firewalld` com `systemctl --now disable firewalld`;
- coloca o SELinux em modo `permissive` durante a execução e configura
  `SELINUX=disabled` em `/etc/selinux/config`, efetivando a desativação completa
  no próximo boot;
- aplica uma regra IPv4 `MASQUERADE` na interface que possui a rota default;
- grava as regras em `/etc/sysconfig/iptables`;
- instala o próprio script em `/etc/rc.local` para reaplicar o NAT depois de
  cada reboot.

O script não configura VNICs secundárias, roteamento entre interfaces,
encaminhamento IPv6 ou NAT IPv6, pois a arquitetura utiliza somente uma VNIC no
firewall.

### Certificados públicos

O Terraform não cria nem renova os certificados, porque a importação exigiria
enviar o certificado, a cadeia e a chave privada ao provider e armazenaria
material criptográfico sensível no state. A Function `fn-certificate-renewer`
é responsável por criar certificados do tipo `IMPORTED` e publicar novas
versões por meio do SDK oficial da OCI.

O módulo mantém somente os nomes determinísticos dos certificados e recursos
`terraform_data` que executam a limpeza durante o `terraform destroy` por meio
do script `certificates/scripts/delete-certificates.sh`:

- `ocipizza-public-tls-production-gru`;
- `ocipizza-public-tls-staging-gru`;
- `ocipizza-public-tls-production-vcp`;
- `ocipizza-public-tls-staging-vcp`.

O script procura o certificado pelo nome na região correspondente. Se o
certificado não existir ou já estiver pendente de exclusão, a operação termina
com sucesso. Se houver associações, o destroy é interrompido para impedir a
remoção de um certificado ainda utilizado.

Quando o certificado estiver livre, o script agenda sua exclusão no OCI
Certificates. Sem uma data explícita, o serviço aplica o período padrão de
retenção de 30 dias, permitindo cancelar a exclusão durante esse intervalo.

Nenhum PEM, chave privada ou conteúdo do certificado é recebido pelo módulo,
registrado em output ou armazenado no state do Terraform.

O OCI Cache cria automaticamente a Security List `redis-security-list` fora
do controle do Terraform. Para evitar inconsistências no state, o módulo
executa `oci-cache/scripts/delete-seclist.sh` após a criação do cluster. O
script remove essa associação da subnet do cluster e exclui somente a Security
List com esse nome na VCN regional. Essa automação é um workaround temporário
e deve ser reavaliada quando o serviço deixar de criar a Security List
adicional.

O OCI Cache utiliza uma topologia cross-region active-passive. O cluster de
GRU é o primary e aceita leituras e escritas. O cluster de VCP é o secondary,
recebe replicação assíncrona e aceita somente leituras. Os dois clusters são
NONSHARDED, possuem 8 GB por nó e usam Configuration Sets regionais com os
mesmos parâmetros exigidos pela replicação. A conectividade de replicação é
gerenciada pela OCI e não utiliza o Remote Peering das VCNs.

O script `vault/scripts/redis-secrets.sh` gera credenciais independentes para
`admin-service` e `frontend-service` nos ambientes `homol` e `prod`. O texto
claro fica exclusivamente no Vault de GRU; somente o hash SHA-256 é enviado
ao OCI Cache. Em cada região, o script cria os quatro OCI Cache Users ausentes,
reutiliza os usuários ativos e os associa ao cluster regional. Os usuários
possuem somente as categorias de comandos necessárias à persistência de
sessões, sem comandos administrativos.

Os parâmetros internos dos Configuration Sets são aplicados durante a criação
e ignorados em atualizações posteriores pelo Terraform. A OCI não permite
remover ou substituir uma configuração customizada enquanto ela estiver
associada a um cluster ativo. Mudanças nesses parâmetros exigem um procedimento
controlado de desassociação ou recriação dos clusters.

Cada cluster possui apenas um nó para reduzir o custo do ambiente didático.
Essa escolha mantém a replicação entre GRU e VCP, mas não fornece redundância
dentro de cada região. Para workloads de produção, a OCI recomenda pelo menos
três nós por cluster.

## Traffic Management

O módulo `traffic-management/` cria as Steering Policies públicas da aplicação
OCI Pizza.

São criadas duas políticas `FAILOVER`:

- `www.ocipizza.com.br`, para produção;
- `homol.ocipizza.com.br`, para homologação.

Neste estágio, cada política possui somente o Load Balancer de GRU como
resposta elegível. O tráfego já passa pela Steering Policy, mas ainda não há
um destino secundário para o failover. Quando os Load Balancers de VCP
estiverem prontos, eles poderão ser adicionados como respostas secundárias sem
alterar o domínio público.

As políticas são anexadas à zona DNS pública e retornam registros `A` com os
IPs públicos reservados dos Load Balancers de GRU. Os registros regionais
`lb-gru.ocipizza.com.br` e `lb-homol-gru.ocipizza.com.br` permanecem sob
responsabilidade do módulo `dns/public-zone`.

Os domínios `www.ocipizza.com.br` e `homol.ocipizza.com.br` não são criados
como `RRSet` tradicional no módulo `dns/public-zone`. Como estão anexados às
Steering Policies, as próprias policies constroem as respostas DNS desses
domínios. Por isso, eles aparecem em **Attached Domains** do Traffic Management
e não na lista comum de registros da zona DNS.

A replicação não fornece failover automático. Em um desastre regional, o
secondary de VCP deve ser convertido operacionalmente em standalone antes de
receber escritas. Um switchover também exige atualização posterior dos papéis
no Terraform antes de um novo `apply`, para que o código continue refletindo a
topologia efetiva.

Nos Network Load Balancers de inspeção, o `firewall-1` é o backend primário e
o `firewall-2` permanece como backup. O segundo firewall somente recebe tráfego
quando o primário não está apto a atendê-lo.

## Pré-requisitos

- Terraform 1.5 ou superior;
- credenciais da OCI configuradas no ambiente local;
- permissão para administrar os recursos no compartment da aplicação;
- permissão para criar dynamic groups e policies no root compartment da
  tenancy.

O usuário ou principal que executa o Terraform já deve possuir essas
permissões. Este código não cria uma policy para autorizar seu próprio executor.

### Autenticação na OCI

Por padrão, o provider utiliza a autenticação por API Key definida no profile
`DEFAULT` do arquivo `$HOME/.oci/config`. Esse profile deve conter o OCID da
tenancy, o OCID do usuário, o fingerprint e o caminho da chave privada de API.

Para usar outro profile do mesmo arquivo, exporte antes da execução:

```bash
export OCI_CONFIG_FILE_PROFILE="NOME_DO_PROFILE"
```

Essa variável configura a autenticação do provider e não utiliza o prefixo
`TF_VAR_`.

## Variáveis de ambiente

O Terraform recebe variáveis de ambiente com o prefixo `TF_VAR_`.

| Variável | Obrigatória | Padrão | Finalidade |
| --- | --- | --- | --- |
| `TF_VAR_compartment_id` | Sim | — | Compartment que receberá os recursos do OCI Pizza. |
| `TF_VAR_tenancy_id` | Sim | — | Tenancy usada como root compartment das policies e dos dynamic groups. |
| `TF_VAR_firewall_ssh_public_key` | Não | `terraform/keys/firewall.pub` | Conteúdo da chave pública dos Compute Firewalls. |
| `TF_VAR_oke_worker_ssh_public_key` | Não | `terraform/keys/worker-nodes.pub` | Conteúdo da chave pública dos worker nodes do OKE. |
| `TF_VAR_bastion_ssh_public_key` | Não | `terraform/keys/bastion.pub` | Conteúdo da chave pública usada pelo OCI Bastion. |
| `TF_VAR_operations_contact_email` | Sim | — | E-mail do contato operacional usado por notificações e integrações da aplicação. |
| `TF_VAR_acme_directory_url` | Não | Diretório de produção do Let's Encrypt | URL do diretório ACME usado para emitir e renovar certificados. |
| `TF_VAR_acme_staging_directory_url` | Não | Diretório de staging do Let's Encrypt | URL do diretório ACME usado para validar a emissão e renovação de certificados. |
| `TF_VAR_github_pat` | Sim | — | PAT armazenado como Secret no OCI Vault para acesso do OCI DevOps ao GitHub. |
| `TF_VAR_ocir_username` | Sim | — | Username completo usado pelas pipelines para autenticação no OCIR. |
| `TF_VAR_ocir_auth_token` | Sim | — | Auth Token armazenado no Vault para criar o `ocir-secret` no OKE. |
| `TF_VAR_oci_auth_mode` | Não | `instance_principal` | Modo de autenticação OCI propagado aos pipelines e workloads. |
| `TF_VAR_devops_oci_auth_mode` | Não | `resource_principal` | Modo de autenticação usado pelos scripts do OCI DevOps para acessar OKE e serviços OCI. |
| `TF_VAR_iam_dynamic_group_name` | Não | `ocipizza-instances` | Nome do dynamic group dos workloads. |
| `TF_VAR_iam_policy_name` | Não | `ocipizza-instance-principals` | Nome da policy dos workloads. |
| `TF_VAR_devops_dynamic_group_name` | Não | `ocipizza-devops` | Nome do dynamic group do OCI DevOps. |
| `TF_VAR_devops_policy_name` | Não | `ocipizza-devops` | Nome da policy do OCI DevOps. |
| `TF_VAR_service_principals_policy_name` | Não | `ocipizza-service-principals` | Nome da policy dos serviços gerenciados. |

Exemplo:

```bash
export TF_VAR_compartment_id="ocid1.compartment.oc1..substitua"
export TF_VAR_tenancy_id="ocid1.tenancy.oc1..substitua"
export TF_VAR_operations_contact_email="seu-email@exemplo.com"
export TF_VAR_github_pat="github_pat_substitua"
export TF_VAR_ocir_username="namespace/usuario"
export TF_VAR_ocir_auth_token="auth_token_substitua"
# Opcional; o padrão é instance_principal.
export TF_VAR_oci_auth_mode="instance_principal"
```

As variáveis de chaves, quando sobrescritas, recebem somente o conteúdo das
chaves públicas. Nunca adicione chaves privadas, tokens ou outros segredos ao
repositório.

`TF_VAR_github_pat` e `TF_VAR_ocir_auth_token` são sensíveis e não aparecem
nos outputs. O Terraform armazena somente seus hashes no state para detectar
mudanças; os conteúdos são enviados aos scripts do Vault por variáveis de
ambiente e armazenados diretamente nos Secrets.

## Acesso ao Kubernetes API por Bastion

O módulo `bastion/` cria o OCI Bastion na subnet privada
`subnet-oke-kube-api-gru`, com uma sessão de port-forward para o endereço
privado do Kubernetes API Server de GRU na porta `6443`. O allowlist inicial
da sessão é obtido automaticamente por `scripts/my-public-ip.sh` e aplicado
como `IP/32`, restringindo o acesso ao endereço público atual do operador.
Para testes temporários, a variável `client_cidr_block_allow_list` ainda pode
ser informada explicitamente.

A chave pública `terraform/keys/bastion.pub` é usada para criar a sessão. A
chave privada correspondente permanece local, ignorada pelo Git, e é usada
somente pelo script de conexão:

```bash
cd terraform
BASTION_SESSION_ID="$(terraform output -raw bastion_kube_api_gru_port_forward_session_id)" \
  ./bastion/scripts/port-forward-kube-api.sh
```

O script consulta no OCI o comando SSH oficial da sessão e abre o túnel em
`localhost:6443`. Uma sessão do Bastion possui TTL máximo de três horas e
precisa ser recriada quando expirar.

## IAM

O arquivo `iam.tf` cria somente as identidades e policies consumidas pelos
recursos do OCI Pizza:

- `ocipizza-instances`: reúne Compute Instances e Container Instances do
  compartment da aplicação e permite aos workloads consumir NoSQL, Object
  Storage, Queue, Email Delivery, Secrets, Logging e OCIR;
- `ocipizza-devops`: reúne os resource principals de build pipelines,
  deployment pipelines, repositórios e conexões do OCI DevOps, permitindo
  construir, publicar e implantar os artefatos, além de carregar os dados e
  objetos de demonstração nos recursos previamente criados pelo Terraform;
- `ocipizza-service-principals`: permite ao OKE administrar IPs privados e ao
  Object Storage realizar a replicação entre São Paulo e Vinhedo.

As policies e os dynamic groups são criados no root compartment da tenancy,
mas as permissões sobre os recursos permanecem limitadas ao compartment
informado em `TF_VAR_compartment_id`.

## OCI Notifications

O módulo `notifications/` cria em São Paulo o Topic
`ocipizza-devops-notifications` e sua assinatura de e-mail. Depois do apply, a
OCI envia uma mensagem ao endereço definido em
`TF_VAR_operations_contact_email`.
A assinatura permanece `PENDING` e não recebe notificações até que o
destinatário confirme o link enviado.

O output `notifications_topic_id` fornece o OCID que será referenciado pelo
projeto OCI DevOps.

## Vault e secrets da aplicação

O módulo `vault/` chama o script idempotente `vault.sh` para criar em São
Paulo o Vault `ocipizza-vault`, uma chave AES de 256 bits protegida por HSM e
o Secret `ocipizza-github-pat`. Esses recursos são criados pela OCI CLI e ficam fora do
state do Terraform. O Secret recebe o PAT informado por `TF_VAR_github_pat` e
é referenciado pela conexão do OCI DevOps com o GitHub.

O mesmo módulo gera diretamente no Vault, sem registrar o conteúdo no state:

- chaves independentes de sessão e CSRF para `admin-service` e
  `frontend-service`, nos ambientes `homol` e `prod`;
- um par de chaves RSA JWT do `user-service` para cada ambiente;
- chaves privadas independentes para as contas ACME de produção e staging
  usadas para emitir, renovar e validar certificados pelo Let's Encrypt;
- username e Auth Token usados pelas pipelines para criar o `ocir-secret` nos
  clusters OKE.

Os scripts mantêm os secrets existentes para evitar rotação acidental durante
novos applies. A futura automação do banco de dados está reservada no arquivo
vazio `database-secrets.sh`. As credenciais e os usuários do OCI Cache são
administrados por `redis-secrets.sh`.

Quando os recursos já existem, os scripts os reutilizam. Se o PAT mudar, uma
nova versão do Secret é criada somente quando o conteúdo for diferente. No
`terraform destroy`, os scripts são chamados em modo de destruição, mas não
excluem o Vault, a chave nem o Secret. Assim, esses recursos persistentes podem
ser usados novamente por um próximo `terraform apply`.

Esse fluxo requer OCI CLI, `jq`, `base64` e OpenSSL instalados na máquina que
executa o Terraform. A autenticação usada pelos scripts é a mesma configuração
local da OCI descrita na seção de autenticação.

## MySQL HeatWave

O módulo `mysql/` cria um DB System standalone `MySQL.2` independente em cada
região. GRU é preparado como primary read-write e VCP como secondary read-only.
Os DB Systems começam com 50 GB, possuem expansão automática até 500 GB,
backups por sete dias e Point in Time Recovery.

Os dois DB Systems recebem as credenciais administrativas persistidas no
Vault. A OCI exige usuário e senha administrativos também na criação do DB
System standalone configurado como `READ_ONLY`; esse acesso não altera sua
função de target da replicação.

Os bootstraps exigem conexão TLS com os DB Systems. Como o certificado
`SYSTEM` gerenciado pelo MySQL HeatWave utiliza uma cadeia que não está no
trust store do Managed Build, os clientes utilizam um `SSLContext` explícito
que obriga TLS sem validar a CA e a identidade do hostname. Cada bootstrap
também consulta `Ssl_cipher` e falha se a sessão não estiver criptografada. Uma
evolução para validação completa requer configurar um certificado `BYOC` e
disponibilizar sua CA aos clientes.

A URL SQLAlchemy gerada para as migrations do `user-service` inclui
`ssl_verify_cert=false`. No PyMySQL 1.1.2, o valor textual ativa TLS e configura
`CERT_NONE`, permitindo o certificado `SYSTEM` sem transformar a conexão em
texto claro. As URLs armazenadas futuramente nos Secrets Kubernetes devem
preservar o mesmo parâmetro enquanto o projeto não utilizar `BYOC`.

O script `vault/scripts/database-secrets.sh` cria e preserva dois Secrets no
Vault para a infraestrutura: um para o administrador e outro para o usuário
exclusivo de replicação. Ele também mantém um Secret separado e com menor
privilégio para as credenciais de banco do `user-service`.
As credenciais são recuperadas pelo Terraform, marcadas como sensíveis e, por
decisão deste ambiente didático, permanecem no state. O state deve receber os
mesmos controles de acesso aplicados a um segredo.

O Terraform não conecta ao banco, não cria usuários internos e não ativa o
canal de replicação. Um pipeline exclusivo de bootstrap do MySQL será
responsável por criar `ocipizza_replicator` com os privilégios mínimos, criar
os usuários e schemas da aplicação, preparar a cópia inicial dos dados e
configurar a replicação assíncrona de GRU para VCP. Assim, a máquina que executa
o Terraform não precisa do cliente MySQL nem de conectividade direta com os
endpoints privados dos bancos.

A lógica operacional fica em `mysql/bootstrap/`. O Build Spec deve ser
executado pelo OCI DevOps somente depois do `terraform apply` e antes dos
bootstraps dos microsserviços. Ele lê as credenciais administrativa e de
replicação no Vault por Resource Principal, cria o usuário
`ocipizza_replicator`, cria ou reutiliza o canal `mysql-gru-to-vcp` e aguarda o
estado `ACTIVE`. Os parâmetros da Build Pipeline `bootstrap-ocipizza` fornecem os OCIDs dos
dois DB Systems e dos dois Secrets; nenhum desses valores fica fixado nos
scripts.

As regiões não ficam fixadas no Build Spec. Os scripts usam
`sa-saopaulo-1` como valor padrão de `MYSQL_PRIMARY_REGION` e
`sa-vinhedo-1` como valor padrão de `MYSQL_SECONDARY_REGION`. A Build Pipeline
pode substituir qualquer um desses valores sem modificar os scripts.

O bootstrap do canal usa o endereço IP privado do endpoint MySQL primary,
injetado pelo Terraform em `MYSQL_PRIMARY_HOST`. O canal é iniciado pelo
serviço gerenciado do MySQL, e não pelo Managed Build runner; usar diretamente
o IP evita depender da resolução da Private Zone pelo serviço OCI. A aplicação
continua usando `mysql-write.ocipizza.internal` por meio dos Secrets Kubernetes.

Antes de criar o canal, o bootstrap confirma que o primary utiliza
`GTID_MODE=ON`. O canal adota `ERROR_ON_ANONYMOUS`, apropriado para essa origem
baseada em GTID e que não exige informar manualmente arquivo e offset de binlog.

O stage `bootstrap-user-service` é executado depois do stage `bootstrap-mysql`.
Ele utiliza Resource Principal para ler no Vault as credenciais administrativa
e específica do serviço, criar o schema `users`, manter o usuário da aplicação
e aplicar as migrations existentes do Alembic.

## Projeto OCI DevOps

O módulo `devops/` cria em São Paulo o projeto `ocipizza`. O projeto referencia
o Topic `ocipizza-devops-notifications` para publicar seus eventos.

O Service Log `log-ocipizza-devops` é habilitado no `loggroup-ocipizza` de São
Paulo, com categoria `all` e retenção de 30 dias. Ele reúne os logs de build e
deployment do projeto e permite executar e acompanhar Manual Runs das
pipelines no OCI DevOps.

O módulo também cria a conexão externa `github-ocipizza`, do tipo
`GITHUB_ACCESS_TOKEN`. A conexão referencia o Secret `ocipizza-github-pat` no
Vault e autentica o acesso ao repositório:

```text
https://github.com/daniel-armbrust/ocn-ocipizza.git
```

A partir dessa conexão, o OCI DevOps cria o Code Repository `ocn-ocipizza` do
tipo `MIRRORED`. Na criação, o conteúdo da branch `master` é importado do GitHub.
Depois disso, a sincronização padrão do serviço verifica novas alterações a
cada 30 minutos. As Build Pipelines poderão consumir esse mirror pelo OCID
publicado no output `devops_mirrored_repository_id`.

O módulo `devops/` cria os ambientes OKE compartilhados
pelos Deployment Pipelines: `oke-gru` referencia o cluster de São Paulo e
`oke-vcp` referencia o cluster de Vinhedo. Os ambientes representam clusters,
não namespaces; portanto, os namespaces `homol` e `prod` são selecionados pelos
manifests e pelos stages de cada microsserviço. Como os clusters utilizam
endpoints privados, os ambientes também configuram um canal de rede privado e
cada ambiente utiliza a subnet privada `services` da VCN-SERVICES localizada
na mesma região do respectivo cluster.

## OCI Container Registry

O módulo `ocir/` cria os repositórios privados dos microsserviços somente em
São Paulo, na região GRU. O OCI DevOps e os clusters das duas regiões utilizam
esses repositórios centralizados em GRU; não são criados repositórios OCIR
duplicados em VCP. As tags são baseadas no identificador da execução do build
para distinguir cada versão produzida.

A configuração de imutabilidade não é declarada porque a API do OCI Container
Registry ainda não permite definir `is_immutable` na criação do repositório.
Não é utilizado Pull-Through Cache. O acesso do OKE em VCP às imagens
centralizadas em GRU depende da conectividade regional e das credenciais
configuradas no `imagePullSecret`.

## OCI Artifact Registry

O módulo `artifact-registry/` cria um repositório Generic e imutável somente em
GRU, chamado `ocipizza-kubernetes-manifests-gru`. Ele armazena os manifests
renderizados para os clusters de GRU e VCP em caminhos distintos do mesmo
repositório. As Build Pipelines publicarão versões únicas desses arquivos; o
Terraform administra somente o repositório e não armazena o conteúdo dos
manifests no state.

Os artefatos devem ser organizados por serviço e ambiente dentro de cada
repositório, por exemplo `pizza-service/homol` e `pizza-service/prod`. A versão
do Generic Artifact deverá identificar de forma única a execução ou o commit
que produziu o manifesto, pois uma versão publicada não pode ser sobrescrita.

O namespace único da tenancy é consultado uma vez no root module, em
`datasource.tf`, e repassado aos módulos `objectstorage/` e `devops/`. Esse
valor é usado tanto pelos buckets e sua replicação quanto para compor a URL do
repositório OCIR consumida pela build pipeline.

O bucket `pizza-images` de GRU é a origem da replicação assíncrona para VCP. O
bucket de VCP permanece somente leitura e não deve receber exclusões diretas.
Durante um `terraform destroy`, `objectstorage/scripts/delete-objects.sh`
lista os objetos da origem, remove cada um individualmente em GRU e aguarda a
replicação das exclusões para VCP. A dependência explícita com a policy de
replicação garante que essa limpeza ocorra antes da remoção da policy e dos
buckets.

Os outputs `ocir_pizza_service_repository_id`,
`ocir_pizza_service_repository_namespace` e
`ocir_pizza_service_repository_url` fornecem os valores necessários para a
futura configuração do deployment artifact e do stage `DELIVER_ARTIFACT`.

### Pipeline de bootstrap

O pipeline completo `devops/ocipizza-pipeline/` contém stages Managed Build
dedicados ao bootstrap do MySQL, pizza-service, user-service e
delivery-service. Cada stage executa o `bootstrap_spec.yaml` correspondente
diretamente a partir do Code Repository.

O bootstrap do MySQL é executado primeiro. O user-service depende da conclusão
desse stage; pizza-service e delivery-service podem ser inicializados em
paralelo. O deployment completo aguarda todos os quatro bootstraps antes de
iniciar.

O parâmetro
`NOSQL_COMPARTMENT_ID` recebe como padrão o compartment administrado pelo
Terraform e é disponibilizado aos bootstraps NoSQL. Os demais providers e
nomes de recursos são definidos no Build Spec de cada serviço.

O `order-service` não possui stage no bootstrap do `ocipizza-pipeline`. A tabela
NoSQL utilizada pelo serviço é provisionada pelo Terraform, enquanto seu
`bootstrap.sh` permanece destinado à preparação do ambiente de desenvolvimento
local e à carga idempotente de dados demonstrativos.

O bootstrap do pizza-service segue o mesmo padrão com os parâmetros
`PIZZA_SERVICE_APP_ENV`, `PIZZA_SERVICE_PERSISTENCE_PROVIDER`,
`PIZZA_SERVICE_NOSQL_PROVIDER`, `PIZZA_SERVICE_NOSQL_TABLE_NAME`,
`PIZZA_SERVICE_OBJECTSTORAGE_PROVIDER`,
`PIZZA_SERVICE_OBJECTSTORAGE_BUCKET`,
`PIZZA_SERVICE_OBJECTSTORAGE_WRITE_REGION` e
`PIZZA_SERVICE_OCI_AUTH_MODE`. O valor `development` de `APP_ENV` habilita
somente a carga idempotente das pizzas e imagens de demonstração; a API não é
iniciada pelo Managed Build.

Os bootstraps de delivery-service, user-service e MySQL também recebem suas
configurações operacionais por parâmetros declarados no Terraform. Os nomes
específicos usam os prefixos `DELIVERY_SERVICE_`, `USER_SERVICE_` e `MYSQL_`;
os Build Specs apenas validam e mapeiam esses valores para os scripts.

O módulo `devops/kubernetes/` cria a Build Pipeline
`Kubernetes`. Os stages `create-kubernetes-namespaces-prod` e
`create-kubernetes-namespaces-homol`, mantidos em
`devops/kubernetes/namespaces/`, criam os namespaces de cada ambiente antes
dos respectivos Managed Builds do Ingress: um para produção e outro para
homologação. Cada Managed Build instala o
OCI Native Ingress Controller pelo chart oficial, sem usar o add-on do OKE, e
registra o CRD e aplica o recurso `IngressClassParameters` diretamente pelo
`kubectl`, separando-o dos demais manifestos para evitar falhas de descoberta
da API no OCI DevOps. O Deployment Pipeline aplica os serviços e, por fim, os
overlays Kustomize de GRU e VCP do ambiente correspondente. Os
parâmetros possuem prefixos específicos, como
`OKE_INGRESS_GRU_PROD_CLUSTER_ID` e
`OKE_INGRESS_VCP_HOMOL_RESERVED_PUBLIC_ADDRESS_ID`, evitando que uma execução
altere acidentalmente outro cluster.

### Build pipeline do pizza-service

O submódulo `devops/pizza-service/` cria a build pipeline `pizza-service` e um
Managed Build stage baseado em Oracle Linux 8, com 2 OCPUs e 4 GB de memória.
Esses valores são definidos na instanciação do módulo
`pizza_service_build_pipeline`, em `devops/build-pipelines.tf`. O stage lê
`services/pizza-service/build_spec.yaml` da branch `master` do Code Repository
espelhado, valida o código Python, executa os testes e audita as dependências
com `pip-audit` em ambientes virtuais isolados. Depois, constrói com Podman a
imagem identificada pelo hash completo do commit.

O Managed Build utiliza Private Access pela subnet privada `services` da
VCN-SERVICES de São Paulo. Todo o tráfego de saída do runner segue as rotas da
VCN, inclusive os acessos ao PyPI e aos registries usados durante a construção
da imagem. O `podman build` utiliza a rede do host para preservar essa
conectividade dentro do runner privado.

A imagem declarada como output do build é entregue pelo stage
`deliver-pizza-service-image` ao repositório privado
`ocipizza/pizza-service` no OCIR. A tag utiliza o identificador da execução por
meio da variável `BUILDRUN_HASH`, exportada pelo Build Spec com o hash completo
do commit, preservando a rastreabilidade da imagem publicada para o código que
a produziu. Triggers e integração com a deployment pipeline serão adicionados
separadamente.

### Build pipeline do user-service

O submódulo `devops/user-service/` cria a build pipeline `user-service` e o
Managed Build stage `build-user-service`. O runner utiliza Oracle Linux 8, 2
OCPUs, 4 GB de memória e Private Access pela subnet privada `services` da
VCN-SERVICES de São Paulo.

O stage lê `services/user-service/build_spec.yaml` da branch `master`, valida o
código Python, executa os testes, audita as dependências e constrói com Podman
a imagem `ocipizza/user-service`, identificada pelo hash completo do commit. O
stage `deliver-user-service-image` entrega esse output ao repositório privado
`ocipizza/user-service` no OCIR, usando como tag o hash completo do commit
exportado pelo Build Spec na variável `BUILDRUN_HASH`.

### Build pipeline do notification-service

O submódulo `devops/notification-service/` cria a build pipeline
`notification-service` e o Managed Build stage `build-notification-service`. O
runner utiliza Oracle Linux 8, 2 OCPUs, 4 GB de memória e Private Access pela
subnet privada `services` da VCN-SERVICES de São Paulo.

O stage lê `services/notification-service/build_spec.yaml` da branch `master`,
valida o código Python, executa os testes, audita as dependências e constrói
com Podman a imagem `ocipizza/notification-service`, identificada pelo hash
completo do commit. O stage `deliver-notification-service-image` entrega esse
output ao repositório privado `ocipizza/notification-service` no OCIR, usando
como tag o hash completo do commit exportado pelo Build Spec na variável
`BUILDRUN_HASH`.

### Build pipeline do frontend-service

O submódulo `devops/frontend-service/` cria a build pipeline
`frontend-service` e o Managed Build stage `build-frontend-service`. O runner
utiliza Oracle Linux 8, 2 OCPUs, 4 GB de memória e Private Access pela subnet
privada `services` da VCN-SERVICES de São Paulo.

O stage lê `services/frontend-service/build_spec.yaml` da branch `master`,
valida o código Python, executa os testes, audita as dependências e constrói
com Podman a imagem `ocipizza/frontend-service`, identificada pelo hash
completo do commit. O stage `deliver-frontend-service-image` entrega esse
output ao repositório privado `ocipizza/frontend-service` no OCIR, usando como
tag o hash completo do commit exportado pelo Build Spec na variável
`BUILDRUN_HASH`.

### Build pipeline do delivery-service

O submódulo `devops/delivery-service/` cria a build pipeline
`delivery-service` e o Managed Build stage `build-delivery-service`. O runner
utiliza Oracle Linux 8, 2 OCPUs, 4 GB de memória e Private Access pela subnet
privada `services` da VCN-SERVICES de São Paulo.

O stage lê `services/delivery-service/build_spec.yaml` da branch `master`,
valida o código Python, executa os testes, audita as dependências e constrói
com Podman a imagem `ocipizza/delivery-service`, identificada pelo hash
completo do commit. O stage `deliver-delivery-service-image` entrega esse
output ao repositório privado `ocipizza/delivery-service` no OCIR, usando como
tag o hash completo do commit exportado pelo Build Spec na variável
`BUILDRUN_HASH`.

### Build pipeline do chatbot-service

O submódulo `devops/chatbot-service/` cria a build pipeline `chatbot-service`
e o Managed Build stage `build-chatbot-service`. O runner utiliza Oracle Linux
8, 2 OCPUs, 4 GB de memória e Private Access pela subnet privada `services` da
VCN-SERVICES de São Paulo.

O stage lê `services/chatbot-service/build_spec.yaml` da branch `master`,
valida o código Python, executa os testes, audita as dependências e constrói
com Podman a imagem `ocipizza/chatbot-service`, identificada pelo hash completo
do commit. O stage `deliver-chatbot-service-image` entrega esse output ao
repositório privado `ocipizza/chatbot-service` no OCIR, usando como tag o hash
completo do commit exportado pelo Build Spec na variável `BUILDRUN_HASH`.

### Build pipeline do admin-service

O submódulo `devops/admin-service/` cria a build pipeline `admin-service` e o
Managed Build stage `build-admin-service`. O runner utiliza Oracle Linux 8, 2
OCPUs, 4 GB de memória e Private Access pela subnet privada `services` da
VCN-SERVICES de São Paulo.

O stage lê `services/admin-service/build_spec.yaml` da branch `master`, valida
o código Python, executa os testes, audita as dependências e constrói com
Podman a imagem `ocipizza/admin-service`, identificada pelo hash completo do
commit. O stage `deliver-admin-service-image` entrega esse output ao repositório
privado `ocipizza/admin-service` no OCIR, usando como tag o hash completo do
commit exportado pelo Build Spec na variável `BUILDRUN_HASH`.

## Execução

### Ambiente privado dos Deployment Pipelines OKE

Cada ambiente privado do OCI DevOps usa a sub-rede `services` da VCN-SERVICES
da região do cluster de destino. O resolver dessa VCN recebe as Private Views
regionais, incluindo a view padrão da VCN-OKE, para resolver o hostname privado
do Kubernetes API Server.

O pipeline completo utiliza o parâmetro automático `BUILDRUN_HASH`, transmitido
ao Deployment Pipeline pelo stage `TRIGGER_DEPLOYMENT_PIPELINE`. Por isso, o
deployment completo deve ser iniciado pelo Build Pipeline `ocipizza-pipeline`,
e não manualmente pelo console.

Execute sempre a partir deste diretório:

```bash
cd $HOME/ocn-ocipizza/terraform
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan
terraform apply
```

Revise o plano antes do apply, principalmente operações que substituam ou
removam recursos. Não administre esta mesma infraestrutura com outro state
Terraform simultaneamente.
