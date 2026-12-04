STACK_ENV ?= dev
STACK_SCRIPT := ops/scripts/stack.sh
DB_SCRIPT := ops/scripts/db.sh
PAYMENTS_SCRIPT := ops/scripts/payments.sh
SECRETS_SCRIPT := ops/scripts/secrets.sh
REPO_SCRIPT := ops/scripts/repo/create.sh
TEST_SCRIPT := ops/scripts/test.sh
TEST_ARGS ?=
STACK_ARGS ?=
ENV ?= $(STACK_ENV)

.PHONY: stack/%
stack/%:
	@STACK_ENV="$(STACK_ENV)" sh $(STACK_SCRIPT) "$*" $(STACK_ARGS)

.PHONY: secrets/%
secrets/%:
	@ENV="$(ENV)" TARGET="$(TARGET)" SECRET_NAME="$(SECRET_NAME)" SECRET_VALUE="$(SECRET_VALUE)" RAILS_MASTER_KEY="$(RAILS_MASTER_KEY)" MYSQL_PASSWORD="$(MYSQL_PASSWORD)" POSTGRES_PASSWORD="$(POSTGRES_PASSWORD)" DATABASE_PASSWORD="$(DATABASE_PASSWORD)" AWS_REGION="$(AWS_REGION)" K8S_NAMESPACE="$(K8S_NAMESPACE)" GITHUB_REPOSITORY="$(GITHUB_REPOSITORY)" sh $(SECRETS_SCRIPT) "$*"

.PHONY: repo/create
repo/create:
	@OWNER="$(OWNER)" NAME="$(NAME)" DESCRIPTION="$(DESCRIPTION)" LICENSE="$(LICENSE)" PRIVATE="$(PRIVATE)" PUBLIC="$(PUBLIC)" REPO_PROVIDER="$(REPO_PROVIDER)" REPO_HOST="$(REPO_HOST)" REPO_WEB_BASE_URL="$(REPO_WEB_BASE_URL)" REPO_API_BASE_URL="$(REPO_API_BASE_URL)" REPO_GIT_REMOTE_URL="$(REPO_GIT_REMOTE_URL)" REPO_OWNER="$(REPO_OWNER)" REPO_NAME="$(REPO_NAME)" REPO_DESCRIPTION="$(REPO_DESCRIPTION)" REPO_LICENSE="$(REPO_LICENSE)" REPO_PRIVATE="$(REPO_PRIVATE)" REPO_PUBLIC="$(REPO_PUBLIC)" sh $(REPO_SCRIPT)

.PHONY: db/setup
db/setup:
	@STACK_ENV="$(STACK_ENV)" sh $(DB_SCRIPT) setup

.PHONY: db/migrate
db/migrate:
	@STACK_ENV="$(STACK_ENV)" sh $(DB_SCRIPT) migrate

.PHONY: db/seeds
db/seeds:
	@STACK_ENV="$(STACK_ENV)" sh $(DB_SCRIPT) seeds

.PHONY: maintenance/reset_order_data
maintenance/reset_order_data:
	@STACK_ENV="$(STACK_ENV)" CONFIRM="$(CONFIRM)" DRY_RUN="$(DRY_RUN)" sh $(DB_SCRIPT) maintenance/reset_order_data

.PHONY: web/console
web/console:
	@STACK_ENV="$(ENV)" sh $(DB_SCRIPT) console

.PHONY: web/shell
web/shell:
	@STACK_ENV="$(ENV)" sh $(STACK_SCRIPT) exec

.PHONY: payments/simulate_webhook
payments/simulate_webhook:
	@STACK_ENV="$(STACK_ENV)" WEBHOOK_URL="$(WEBHOOK_URL)" PROJECT_ID="$(PROJECT_ID)" PROVIDER="$(PROVIDER)" EVENT_ID="$(EVENT_ID)" TYPE="$(TYPE)" PAYMENT_ID="$(PAYMENT_ID)" PROVIDER_REFERENCE="$(PROVIDER_REFERENCE)" AMOUNT_CENTS="$(AMOUNT_CENTS)" DEMO_FAIL_ONCE="$(DEMO_FAIL_ONCE)" DEMO_FAIL_ALWAYS="$(DEMO_FAIL_ALWAYS)" sh $(PAYMENTS_SCRIPT) simulate_webhook

.PHONY: payments/send_signed_fake_webhook
payments/send_signed_fake_webhook:
	@STACK_ENV="$(STACK_ENV)" WEBHOOK_URL="$(WEBHOOK_URL)" PROJECT_ID="$(PROJECT_ID)" PROVIDER="$(PROVIDER)" EVENT_ID="$(EVENT_ID)" TYPE="$(TYPE)" PAYMENT_ID="$(PAYMENT_ID)" PROVIDER_REFERENCE="$(PROVIDER_REFERENCE)" AMOUNT_CENTS="$(AMOUNT_CENTS)" DEMO_FAIL_ONCE="$(DEMO_FAIL_ONCE)" DEMO_FAIL_ALWAYS="$(DEMO_FAIL_ALWAYS)" sh $(PAYMENTS_SCRIPT) send_signed_fake_webhook

.PHONY: test/unit
test/unit:
	@TEST_ENV="$(TEST_ENV)" TEST_ARGS="spec/unit" sh $(TEST_SCRIPT) rspec

.PHONY: test/integration
test/integration:
	@TEST_ENV="$(TEST_ENV)" TEST_ARGS="spec/contracts spec/integration spec/requests" sh $(TEST_SCRIPT) rspec

.PHONY: test/smoke
test/smoke:
	@TEST_ENV="$(TEST_ENV)" TEST_ARGS="spec/smoke" sh $(TEST_SCRIPT) rspec

.PHONY: test/acceptance
test/acceptance:
	@TEST_ENV="$(TEST_ENV)" sh $(TEST_SCRIPT) cucumber

.PHONY: test/performance
test/performance:
	@TEST_ENV="$(TEST_ENV)" TEST_ARGS="spec/performance" sh $(TEST_SCRIPT) rspec

.PHONY: test/ci
test/ci: test/unit test/integration

.PHONY: test/qa
test/qa: test/smoke test/acceptance

.PHONY: test/all
test/all: test/unit test/integration test/smoke test/acceptance test/performance

.PHONY: hooks/setup
hooks/setup:
	@sh ops/lint/setup-hooks.sh

.PHONY: lint/rubocop
lint/rubocop:
	@bin/rubocop -f github

.PHONY: lint/security/brakeman
lint/security/brakeman:
	@bin/brakeman --no-pager

.PHONY: lint/security/bundler-audit
lint/security/bundler-audit:
	@bin/bundler-audit

.PHONY: lint/zeitwerk
lint/zeitwerk:
	@bin/rails zeitwerk:check

.PHONY: lint/packwerk
lint/packwerk:
	@bundle exec packwerk check

.PHONY: lint
lint: lint/rubocop lint/security/brakeman lint/security/bundler-audit lint/zeitwerk lint/packwerk

.PHONY: lint/fix/rubocop
lint/fix/rubocop:
	@bin/rubocop -A

.PHONY: lint/fix
lint/fix: lint/fix/rubocop

.PHONY: test/%
test/%:
	@TEST_ENV="$(TEST_ENV)" TEST_ARGS="$(TEST_ARGS)" sh $(TEST_SCRIPT) "$*"
