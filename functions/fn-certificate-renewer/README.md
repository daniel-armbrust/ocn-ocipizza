# Function `fn-certificate-renewer`

## Objetivo

A `fn-certificate-renewer` mantém atualizado o certificado TLS público da
aplicação OCI Pizza. Esse é o certificado utilizado pelo HTTPS da aplicação,
garantindo que os acessos aos endereços públicos sejam feitos com uma conexão
segura e com um certificado válido.

Os certificados são fornecidos pelo [Let's Encrypt](https://letsencrypt.org/),
uma autoridade certificadora (CA) pública, automatizada e gratuita. Como seus
certificados são reconhecidos pelos navegadores e sistemas operacionais da
Internet, eles podem ser utilizados para proteger o HTTPS público da aplicação
OCI Pizza sem a necessidade de adquirir um certificado comercial.

Produção e homologação utilizam certificados separados. Cada ambiente possui
sua própria conta ACME, seu próprio Secret no OCI Vault e seu próprio domínio
público configurado na Function. Assim, o certificado de homologação não é
misturado com o certificado de produção.

> **Observação:** uma conta ACME é a identidade persistente usada pela
> Function para se autenticar no Let's Encrypt e solicitar certificados. Ela
> não é o certificado TLS da aplicação. A conta possui uma chave privada própria
> e fica armazenada no OCI Vault para ser reutilizada nas próximas emissões e
> renovações. O protocolo utilizado para essa comunicação é definido pela
> [RFC 8555 do IETF](https://datatracker.ietf.org/doc/html/rfc8555).

## Serviços utilizados

Para cumprir sua responsabilidade, a Function integra os seguintes serviços da
Oracle Cloud Infrastructure:

- **OCI Resource Scheduler**: inicia a Function `fn-certificate-renewer` 
  periodicamente para verificar se o certificado precisa ser criado ou renovado;
- **OCI Functions**: executa o código da `fn-certificate-renewer`;
- **OCI Vault**: armazena as contas ACME e suas chaves privadas;
- **OCI Certificates**: armazena o certificado TLS, a cadeia intermediária e a
  chave privada correspondente;
- **OCI DNS**: publica temporariamente os registros TXT usados pelo desafio
  DNS-01 do Let's Encrypt.

Para confirmar a propagação pública, a Function consulta os resolvers DNS
configurados em `DNS_RESOLVER_NAMESERVERS`. O padrão usa a lista `8.8.8.8` e
`1.1.1.1` em vez de depender do cache do resolver local da VCN.

O Let's Encrypt emite certificados com validade curta, normalmente de até 90
dias. Por isso, a aplicação precisa de um mecanismo que verifique o estado do
certificado periodicamente e solicite sua renovação antes do vencimento. O
OCI Resource Scheduler é quem irá executar a função `fn-certificate-renewer` 
periodicamente com o propósito de manter o certificado atualizado.

## Fluxo de execução

Durante cada invocação, a Function:

1. carrega as configurações do ambiente de produção ou homologação;
2. obtém no OCI Vault a conta ACME correspondente;
3. procura o certificado ativo ou com exclusão pendente no OCI Certificates;
4. cancela a exclusão pendente quando necessário, preservando o mesmo OCID;
5. encerra sem alterações quando o certificado ainda está válido;
6. cria uma nova ordem no Let's Encrypt quando o certificado não existe ou
   precisa ser renovado;
7. publica os desafios DNS-01 no OCI DNS e aguarda sua propagação;
8. valida os desafios e finaliza a emissão junto ao Let's Encrypt;
9. cria o certificado inicial ou importa uma nova versão nos certificados
   regionais de GRU e VCP;
10. remove os registros TXT temporários criados para a validação.

Quando o OCI Certificates mantém o nome-base em `DELETED`, esse nome não pode
ser reutilizado imediatamente. Nesse caso, a Function procura certificados
versionados, como `nome-1` e `nome-2`, e reutiliza o primeiro que estiver ativo.
Se não houver uma versão reutilizável, escolhe o próximo sufixo disponível e
cria o certificado com esse novo nome. Assim, uma execução agendada não cria
um novo certificado a cada semana nem abandona uma versão ativa já existente.

A Function não recebe um payload de negócio. A decisão de criar, renovar ou
manter o certificado é feita com base nas configurações e no estado atual dos
recursos OCI.

> **Observação:** o ciclo de vida do certificado no OCI Certificates é
> gerenciado pela `fn-certificate-renewer`. Para consultar o certificado atual,
> criar o certificado inicial e importar novas versões durante a renovação, a
> identidade da Function precisa receber policies IAM específicas, limitadas ao
> compartment e aos recursos que ela deve administrar.

## Uso pelo OCI Native Ingress

O OCI Native Ingress não recebe o PEM diretamente da Function. O Ingress usa o
OCID do certificado armazenado no OCI Certificates para referenciar o
certificado TLS utilizado pela aplicação OCI Pizza.

Quando a Function cria uma nova versão do certificado, ela mantém o mesmo
recurso e OCID no OCI Certificates de cada região. A Function executada em GRU
publica a mesma versão nos certificados de GRU e VCP. Dessa forma, cada OCI
Native Ingress continua apontando para o certificado regional correto, enquanto
ambos passam a disponibilizar a versão mais recente.

Se for necessário criar um novo nome porque o certificado anterior está em
`DELETED`, o OCID será diferente. Essa situação ocorre apenas quando não há
nenhum certificado versionado ativo para reutilizar e exige que o pipeline que
administra os manifestos do OCI Native Ingress receba o novo OCID. Nas
execuções semanais do Resource Scheduler, a Function reutiliza o certificado
versionado ativo e importa somente uma nova versão, preservando o OCID usado
pelo Ingress.

No pipeline principal, o stage definido em `invoke_build_spec.yaml` aguarda as
invocações síncronas de produção e homologação. Depois, ele exporta os OCIDs
dos certificados de GRU e VCP para o stage que renderiza os manifestos do OCI
Native Ingress. Assim, o Ingress só é publicado depois que os certificados
estão disponíveis e referencia o certificado regional correto.

## Ambientes

As Functions de produção e homologação devem utilizar configurações separadas,
incluindo:

- ambiente ACME (`production` ou `staging`);
- Secret da conta ACME correspondente;
- domínio público do ambiente;
- certificado OCI correspondente;
- zona DNS autorizada para os desafios.

O ambiente `staging` serve para validar o fluxo sem consumir os limites de
emissão de certificados públicos confiáveis. O ambiente `production` emite o
certificado público utilizado pelo HTTPS da aplicação.

## Provisionamento da Function

O script `scripts/provision-function.sh` cria ou atualiza a Function dentro da
Application correspondente. Ele recebe `FUNCTION_APPLICATION_ID`,
`FUNCTION_IMAGE`, `FUNCTION_ENV` e `OCI_REGION` por variáveis de ambiente. A
configuração específica do ambiente é herdada da Application, enquanto a
imagem é atualizada com a versão publicada no OCIR.

O script `scripts/provision-scheduler.sh` cria ou atualiza o Resource Scheduler
associado à Function. O schedule padrão usa `0 7 * * 1` em UTC, equivalente a
segunda-feira às 04:00 no horário de Brasília (UTC-3), e executa a Function
semanalmente com a ação `START_RESOURCE`.

Para executar manualmente uma Function, use `scripts/invoke-functions.sh`.
O script localiza a Application criada pelo Terraform (`appl-certificate-
renewer-production` ou `appl-certificate-renewer-staging`) e, dentro dela,
localiza `fn-certificate-renewer`. O primeiro parâmetro seleciona `production`
ou `staging`; quando omitido, o script usa `staging`. A execução é destacada
(`detached`) por padrão e usa `{}` como payload:

```bash
OCI_COMPARTMENT_ID=<OCID_DO_COMPARTMENT> \
scripts/invoke-functions.sh
```

Para produção, informe `production` e a Application correspondente:

```bash
OCI_COMPARTMENT_ID=<OCID_DO_COMPARTMENT> \
scripts/invoke-functions.sh production
```

Para acompanhar o resultado da execução, use `FUNCTION_INVOKE_TYPE=sync`.

## Segurança

As credenciais são obtidas em tempo de execução por Resource Principal. A
Function não armazena chaves privadas no código, não registra material PEM nos
logs e não retorna segredos ao chamador.
