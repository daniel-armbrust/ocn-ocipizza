# Serviços de infraestrutura utilizados pelo ambiente de desenvolvimento.
INFRA_SERVICES := \
	mysql \
	nosql \
	rabbitmq \
	redis \
	objectstorage \
	mailpit

# Ordem de execução dos bootstraps disponíveis no monorepo.
BOOTSTRAP_SERVICES := \
	delivery-service \
	order-service \
	pizza-service \
	user-service

# Serviços de bootstrap informados como alvos adicionais. Sem um seletor,
# development-bootstrap executa todos os bootstraps disponíveis.
REQUESTED_BOOTSTRAP_SERVICES := $(filter $(BOOTSTRAP_SERVICES),$(MAKECMDGOALS))
SELECTED_BOOTSTRAP_SERVICES := $(if $(REQUESTED_BOOTSTRAP_SERVICES),$(REQUESTED_BOOTSTRAP_SERVICES),$(BOOTSTRAP_SERVICES))

# Serviços executáveis da aplicação. O chatbot-service permanece fora
# desta lista enquanto seu bloco estiver comentado no docker-compose.yaml.
APPLICATION_SERVICES := \
	user-service \
	delivery-service \
	notification-service \
	order-service \
	pizza-service \
	admin-service \
	frontend-service

# Serviços informados como alvos adicionais selecionam quais imagens serão
# construídas. Sem um seletor, build e rebuild processam a lista completa.
REQUESTED_APPLICATION_SERVICES := $(filter $(APPLICATION_SERVICES),$(MAKECMDGOALS))
SELECTED_APPLICATION_SERVICES := $(if $(REQUESTED_APPLICATION_SERVICES),$(REQUESTED_APPLICATION_SERVICES),$(APPLICATION_SERVICES))

# Caminhos absolutos permitem executar este Makefile a partir de outro
# diretório sem perder as referências aos scripts e ao Docker Compose.
PROJECT_DIR := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
COMPOSE_FILE := $(PROJECT_DIR)docker-compose.yaml
WAIT_FOR_INFRASTRUCTURE := $(PROJECT_DIR)scripts/wait-for-infrastructure.sh
USE_OCI_ENV := $(PROJECT_DIR)scripts/use-oci-env.sh
COMPOSE := docker compose --project-directory "$(PROJECT_DIR)" --file "$(COMPOSE_FILE)"

MAKE_TARGETS := \
	help \
	development-infra \
	development-bootstrap \
	development-services \
	development \
	development-oci \
	development-up \
	development-down \
	build \
	rebuild \
	$(APPLICATION_SERVICES)

.DEFAULT_GOAL := help

.PHONY: \
	oci-pizza-banner \
	help \
	development-infra \
	development-bootstrap \
	development-services \
	development \
	development-oci \
	development-up \
	development-down \
	build \
	rebuild

# Evita a execução paralela das etapas que compõem o ambiente completo.
.NOTPARALLEL: development development-oci development-up development-bootstrap

# Exibe a identidade do projeto antes da execução de qualquer alvo público.
oci-pizza-banner:
	@printf '%s\n' ''
	@printf '%s\n' ' ██████╗  ██████╗██╗    ██████╗ ██╗███████╗███████╗ █████╗ '
	@printf '%s\n' '██╔═══██╗██╔════╝██║    ██╔══██╗██║╚══███╔╝╚══███╔╝██╔══██╗'
	@printf '%s\n' '██║   ██║██║     ██║    ██████╔╝██║  ███╔╝   ███╔╝ ███████║'
	@printf '%s\n' '██║   ██║██║     ██║    ██╔═══╝ ██║ ███╔╝   ███╔╝  ██╔══██║'
	@printf '%s\n' '╚██████╔╝╚██████╗██║    ██║     ██║███████╗███████╗██║  ██║'
	@printf '%s\n' ' ╚═════╝  ╚═════╝╚═╝    ╚═╝     ╚═╝╚══════╝╚══════╝╚═╝  ╚═╝'
	@printf '%s\n' ''
	@printf '%s\n' ' OCI Pizza - by Daniel Armbrust (darmbrust@gmail.com)'
	@printf '%s\n' ''

# Todos os alvos públicos dependem do banner para manter a saída padronizada.
$(MAKE_TARGETS): oci-pizza-banner

help: ## Exibe a ajuda e os alvos disponíveis.
	@printf '%s\n' 'Ambiente de desenvolvimento:'
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z0-9_-]+:.*##/ && $$1 ~ /^development/ {printf "  %-24s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@printf '%s\n' '' 'Construção das imagens:'
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z0-9_-]+:.*##/ && ($$1 == "build" || $$1 == "rebuild") {printf "  %-24s %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@printf '%s\n' '' 'Ajuda:'
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z0-9_-]+:.*##/ && $$1 == "help" {printf "  %-24s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

development-infra: ## Inicia e aguarda a infraestrutura de desenvolvimento.
	@echo 'Iniciando os serviços de infraestrutura...'
	$(COMPOSE) up --detach $(INFRA_SERVICES)
	@echo 'Aguardando a infraestrutura ficar disponível...'
	@"$(WAIT_FOR_INFRASTRUCTURE)"

development-bootstrap: development-infra ## Executa os bootstraps dos serviços disponíveis.
	@set -e; \
	for service in $(SELECTED_BOOTSTRAP_SERVICES); do \
		script="$(PROJECT_DIR)services/$$service/bootstrap.sh"; \
		if [ ! -f "$$script" ]; then \
			echo "Erro: bootstrap não encontrado para $$service: $$script" >&2; \
			exit 1; \
		fi; \
		echo "Executando o bootstrap de $$service..."; \
		(cd "$$(dirname "$$script")" && bash ./bootstrap.sh); \
	done

development-services: ## Inicia somente os serviços da aplicação.
	@echo 'Iniciando os serviços da aplicação...'
	$(COMPOSE) up --detach --no-deps $(APPLICATION_SERVICES)
	@printf '%s\n' '' 'Serviços disponíveis:'
	@printf '%s\n' '  Frontend: http://localhost:8010'
	@printf '%s\n' '  Admin:    http://localhost:8006/admin/login'

development: development-infra development-services ## Inicia a infraestrutura e os serviços da aplicação.

development-oci: development-infra ## Inicia os serviços locais utilizando providers reais do OCI.
	@bash -c 'set -euo pipefail; source "$(USE_OCI_ENV)"; $(COMPOSE) up --detach --no-deps $(APPLICATION_SERVICES)'
	@printf '%s\n' '' 'Serviços disponíveis com providers OCI:'
	@printf '%s\n' '  Frontend: http://localhost:8010'
	@printf '%s\n' '  Admin:    http://localhost:8006/admin/login'

development-up: development ## Inicia o ambiente completo de desenvolvimento.

development-down: ## Encerra o ambiente de desenvolvimento.
	$(COMPOSE) down

build: ## Constrói as imagens dos serviços utilizando cache.
	@echo 'Construindo as imagens dos serviços...'
	$(COMPOSE) build $(SELECTED_APPLICATION_SERVICES)

rebuild: ## Reconstrói as imagens dos serviços sem utilizar cache.
	@echo 'Reconstruindo as imagens dos serviços sem utilizar cache...'
	$(COMPOSE) build --no-cache $(SELECTED_APPLICATION_SERVICES)

# Os nomes dos serviços funcionam como seletores para build e rebuild.
$(APPLICATION_SERVICES):
	@:
