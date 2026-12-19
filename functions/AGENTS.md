# OCI Pizza - OCI Functions - Instruções para Agentes de IA

## 1. Objetivo

Este arquivo define as regras gerais para desenvolvimento dos componentes
localizados em `functions/`.

Estas instruções complementam o `AGENTS.md` da raiz do repositório. Antes de
alterar uma Function, o agente DEVE:

- ler este arquivo;
- procurar um `AGENTS.md` mais específico no diretório da Function;
- consultar o `README.md`, `func.yaml`, `requirements.txt`, `build_spec.yaml` e
  os arquivos de código que realmente existirem;
- entender as integrações OCI, o contrato de entrada e o efeito externo da
  execução antes de modificar arquivos.

Quando houver conflito, as instruções do diretório mais específico possuem
prioridade, sem contrariar as regras de segurança da raiz.

## 2. Responsabilidade do diretório

O diretório `functions/` contém funções serverless executadas no OCI Functions
para automações operacionais e integrações da arquitetura OCI Pizza.

Cada Function deve permanecer isolada em seu próprio diretório e possuir
responsabilidade única. A Function não deve incorporar provisionamento de
infraestrutura que pertença ao Terraform nem assumir responsabilidades de um
microsserviço da aplicação.

O Terraform é responsável por provisionar, quando aplicável:

- Application e Function;
- imagem e repositório utilizados no deployment;
- configurações não sensíveis;
- Vault, Secrets, Logging e demais recursos OCI;
- dynamic groups e policies IAM;
- triggers e schedules.

O código da Function é responsável somente pela lógica executada durante a
invocação.

## 3. Estrutura de uma Function

Cada Function deve manter somente os arquivos necessários ao seu runtime. A
estrutura pode incluir:

- `app/func.py`: handler e orquestração da invocação;
- `func.yaml`: metadados, runtime, entrypoint, memória e timeout;
- `requirements.txt`: dependências Python com versões compatíveis;
- `build_spec.yaml`: build, publicação e deployment pelo OCI DevOps;
- `app/config/`: leitura e validação de configurações;
- `app/dependencies/`: criação e injeção de clientes e dependências externas;
- `app/services/`: lógica de negócio e integrações com serviços OCI ou externos;
- `README.md`: contrato, configuração, operação e limitações.

Não criar camadas, abstrações ou diretórios sem necessidade concreta. O
handler deve ser pequeno e delegar regras e integrações aos componentes
apropriados.

## 4. Código Python

O código deve:

- seguir PEP 8;
- utilizar type hints;
- utilizar docstrings conforme PEP 257 quando agregarem contrato ou contexto;
- usar nomes de classes, funções e variáveis em inglês;
- preferir objetos de configuração imutáveis e validados;
- manter clientes externos injetáveis nas classes que os consomem;
- evitar estado global mutável entre invocações;
- tratar explicitamente timeouts, respostas parciais e estados transitórios;
- usar recursos temporários somente em `/tmp` quando isso for indispensável;
- remover dados temporários sensíveis em blocos `finally`.

O handler do OCI Functions deve seguir o contrato do FDK usado pelo projeto e
retornar uma resposta serializável. Validações de configuração devem ocorrer
antes de qualquer operação externa mutável.

## 5. Idempotência e efeitos externos

Functions acionadas por schedules, eventos ou retentativas podem ser
executadas mais de uma vez. Toda operação deve ser idempotente sempre que o
serviço integrado permitir.

Antes de criar ou atualizar um recurso, o agente deve:

- consultar o estado existente;
- decidir objetivamente se a alteração é necessária;
- preservar dados e recursos que não pertençam à execução;
- utilizar identificadores de idempotência ou controle de concorrência quando
  disponibilizados pela API;
- implementar limpeza segura para recursos temporários;
- falhar de forma explícita quando houver estado ambíguo.

Não ocultar falhas externas retornando sucesso. Uma execução sem alteração
por o estado desejado já estar atendido deve retornar um resultado distinto e
observável, como `skipped`.

## 6. Autenticação e IAM

O código executado no OCI Functions deve utilizar Resource Principal por meio
do SDK oficial da OCI.

Nunca:

- usar API Key ou arquivo `~/.oci/config` dentro da Function;
- armazenar OCIDs sensíveis, tokens, senhas ou chaves privadas no código;
- conceder permissões IAM amplas apenas para simplificar a implementação;
- assumir que a Function possui permissão administrativa.

As policies devem aplicar menor privilégio e limitar, quando suportado:

- compartment;
- tipo de recurso;
- recurso ou OCID de destino;
- operações necessárias;
- região e demais condições relevantes.

Toda nova integração com um serviço OCI deve ter suas permissões documentadas
no `README.md` da Function e implementadas no Terraform correspondente.

## 7. Segredos e material criptográfico

Segredos devem ser obtidos em tempo de execução pelo OCI Vault ou por outro
mecanismo seguro já definido pela arquitetura.

O agente deve garantir que:

- segredos nunca sejam registrados em logs;
- payloads de erro não incluam tokens, PEMs, chaves ou credenciais;
- valores sensíveis não sejam retornados pelo handler;
- material criptográfico não seja salvo no repositório;
- arquivos temporários sensíveis não sobrevivam à execução;
- comparações, rotação e persistência de chaves respeitem o contrato do
  serviço que as administra.

Não adicionar exemplos com credenciais reais ao `README.md`, `func.yaml`,
`build_spec.yaml` ou arquivos de configuração.

## 8. Configuração

Configurações devem ser recebidas por variáveis do OCI Functions ou pelo
payload somente quando fizerem parte do contrato da invocação.

O agente deve:

- centralizar a leitura e validação das configurações;
- definir defaults apenas quando forem seguros e inequívocos;
- validar OCIDs, URLs, listas, intervalos e valores enumerados;
- diferenciar configuração ausente de valor vazio;
- documentar todas as variáveis obrigatórias e opcionais;
- evitar ler variáveis de ambiente em várias camadas do código.

Alterações de configuração devem considerar compatibilidade com a Function já
implantada e com o Terraform que define seus valores.

## 9. Dependências e empacotamento

Adicionar somente dependências necessárias. Antes de incluir uma biblioteca,
avaliar:

- manutenção e origem;
- compatibilidade com o runtime do OCI Functions;
- impacto no tamanho da imagem e no cold start;
- compatibilidade entre dependências nativas e a arquitetura da imagem;
- existência da mesma funcionalidade no SDK oficial ou na biblioteca padrão.

Versões devem ser fixadas ou restringidas de forma reprodutível, preservando
compatibilidade entre bibliotecas relacionadas. Toda alteração em dependências
deve validar a instalação e a importação da Function.

O `func.yaml` deve declarar runtime, entrypoint, memória e timeout compatíveis
com a carga executada. Não aumentar recursos sem justificativa técnica.

## 10. Build e deployment

O `build_spec.yaml` deve utilizar as automações e variáveis do OCI DevOps e
manter separadas as responsabilidades de build e provisionamento.

O build pode:

- instalar e validar dependências;
- executar as verificações definidas pelo projeto;
- construir a imagem;
- publicar a imagem no OCIR;
- atualizar o código ou a imagem da Function previamente provisionada.

O build não deve criar policies, dynamic groups, redes, Vaults, Secrets,
schedules ou outros recursos de infraestrutura que pertençam ao Terraform.

Não executar deployment, publicar imagem ou invocar uma Function externa sem
autorização explícita do usuário.

## 11. Logs, erros e observabilidade

Os logs devem ser estruturados, objetivos e suficientes para diagnosticar a
execução. Quando aplicável, registrar:

- início e resultado da operação;
- identificador de invocação ou correlação;
- recurso de destino por nome ou OCID não sensível;
- decisão de executar, ignorar ou repetir uma operação;
- estado final e duração.

Não registrar corpos completos de requisição ou resposta de SDKs sem revisar
seu conteúdo. Exceções devem preservar contexto operacional, mas mensagens
retornadas ao chamador não devem expor detalhes sensíveis.

Falhas que exigem intervenção devem resultar em invocação com erro para que
métricas, alarmes e destinos de falha possam detectá-las.

## 12. Documentação

Toda Function deve possuir um `README.md` em português do Brasil com:

- objetivo e responsabilidade;
- fluxo de execução;
- contrato de entrada e saída;
- variáveis de configuração;
- serviços externos consumidos;
- policies IAM necessárias;
- instruções de desenvolvimento e validação local;
- procedimento de build e deployment;
- observabilidade, segurança e limitações conhecidas.

Atualize o `README.md` quando houver mudança de responsabilidade, configuração,
contrato, integração, deployment ou comportamento operacional. Não crie ADRs,
SPECs ou documentos auxiliares sem solicitação explícita.

## 13. Testes e validação

Não criar diretórios, arquivos ou suítes de testes sem solicitação explícita.
Quando testes já existirem, preserve-os e execute os relacionados à alteração.

Antes de considerar uma alteração concluída, execute quando aplicável:

```bash
python -m compileall functions/<function-name>
python -c "import app.func"
```

Também valide:

- instalação do `requirements.txt` em ambiente isolado;
- carregamento de configurações válidas e rejeição das inválidas;
- comportamento idempotente;
- limpeza de recursos temporários em caso de falha;
- ausência de segredos e material criptográfico nos logs;
- `git diff --check`.

Chamadas reais a serviços externos, emissão de certificados, alterações DNS,
publicação de imagens e deployment exigem autorização explícita do usuário.

## 14. Definition of Done

Uma alteração em `functions/` somente está concluída quando:

### Implementação

- a responsabilidade da Function permanece clara e limitada;
- o handler, os services e as dependências estão corretamente separados;
- configurações e entradas são validadas;
- efeitos externos são idempotentes e possuem limpeza segura;
- timeouts e falhas externas são tratados.

### Segurança

- a autenticação usa Resource Principal;
- as policies requeridas seguem menor privilégio;
- nenhum segredo ou material criptográfico foi versionado ou exposto;
- logs e respostas foram revisados quanto a dados sensíveis.

### Validação

- dependências instalam e importam no runtime suportado;
- validações pertinentes foram executadas;
- testes existentes continuam funcionando, quando aplicável;
- nenhum teste foi criado sem solicitação explícita.

### Documentação

- o `README.md` da Function reflete seu contrato e operação;
- mudanças de infraestrutura necessárias foram identificadas para o Terraform;
- limitações e validações não executadas foram registradas na entrega.
