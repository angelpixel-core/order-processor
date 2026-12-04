# SaaS Order Processor

Modular, multi-tenant Rails platform (`angelpixel-core/order-processor`) for creating, orchestrating, and fulfilling orders across client and operator workspaces.

## Overview

The platform provides an order-centric workflow: clients create a draft, select offers and variants from a configurable catalog, attach order inputs/references, and submit the order through a payment step. Operators/PMs review assigned orders, drive fulfillment states, and manage refund workflows. Payment processing is isolated behind a provider/webhook pipeline so the domain remains decoupled from specific gateways.

## Product Workflows

### Customer Workflow

- Create a draft order from `/orders/new`.
- Choose offers and variants from the catalog and build a cart.
- Provide an order name and vertical-specific order details/inputs.
- Review the payment step and submit the order.
- Inspect order detail pages, payment history, comments, notifications, and profile data.
- Mark notifications as read.

### Operator / PM Workflow

- Review the operator workspace order table on `/orders`.
- Sort, page, and inspect assigned orders.
- Accept, cancel, complete, or reopen orders.
- Request, approve, or reject refunds.
- Watch row updates refresh over ActionCable when actions are performed asynchronously.

### Payment Workflow

- Create a payment against an order using the configured provider (`fake` / payment sandbox).
- Persist payment attempts, method references, webhook events, refund requests, and notification intents.
- Ingest signed payment webhooks at `POST /payments/webhooks/:provider/events`.
- Generate invoices after successful payment and store them through Active Storage.
- Notify both workspaces through the notification pipeline.

Operational payment docs are indexed in [`docs/payments.md`](docs/payments.md).

## Architecture

The application is organized as a modular Rails codebase with Packwerk dependency enforcement and three strict internal layers (`domain/`, `application/`, `infrastructure/`) per bounded context under `app/contexts/`.

- `identity` owns accounts, memberships, tenants, and workspace/IdP resolution.
- `catalog` owns offers, variants, and offer-item assignments.
- `ordering` owns order creation, draft/submission commands, read models, and listing/query workflows.
- `fulfillment` owns order lifecycle actions such as accept, cancel, complete, and reopen.
- `capacity` tracks capacity reservations tied to orders.
- `payments` owns payment aggregates (pure Ruby POPOs), webhook ingestion, attempts, refunds, persistence mappers, and provider gateways.
- `billing` owns invoice issuance, tax integration, and invoice persistence.
- `notifications` owns delivery channels and dispatch orchestration.
- `app/shared_kernel/` contains common building blocks (`Core::Result`, `Features`, DI root).

Dependency direction is explicit in each `package.yml`. Domain and application code are separated from persistence and integration infrastructure, while Rails interface concerns (`controllers/`, `views/`, `presenters/`, `jobs/`, `mailers/`, `channels/`) are segmented by `<context>` at the edge.

## Project Structure

```text
.
├── app/
│   ├── contexts/       # Bounded contexts (domain, application, infrastructure)
│   ├── shared_kernel/  # Cross-context shared primitives and root DI
│   ├── controllers/    # Rails HTTP edge grouped by <context>
│   ├── views/          # ERB templates grouped by <context>
│   ├── presenters/     # View presenters grouped by <context>
│   ├── jobs/           # ActiveJob workers grouped by <context>
│   ├── mailers/        # ActionMailer mailers grouped by <context>
│   └── channels/       # ActionCable channels grouped by <context>
├── bin/
├── config/
├── db/
├── docs/
├── env/
├── lib/
├── ops/
├── spec/
├── Makefile
├── Gemfile
├── package.json
└── vite.config.ts
```

- `app/contexts/` contains the bounded contexts (`domain/`, `application/`, `infrastructure/`).
- `app/shared_kernel/` holds shared primitives (`Core::Result`, `Features`).
- `app/controllers/`, `app/views/`, `app/presenters/`, `app/jobs/`, `app/mailers/`, and `app/channels/` hold the Rails interface layer grouped by context.
- `db/data/` contains required bootstrap data migrations.
- `env/` stores environment templates for app, DB, and stack values.
- `ops/` contains Docker Compose, containers, scripts, and cloud infrastructure (`ops/infra/`).
- `docs/` holds work items, operational runbooks, and architecture notes.

## Tech Stack

- Ruby 4.0.3
- Rails 8.1.4
- Node.js 20.19.0
- Vite 8
- MySQL for local and test environments
- PostgreSQL for QA, staging, and production environments
- Solid Queue, Solid Cable, and Solid Cache
- Docker Compose for the local stack
- Terraform + Kubernetes + AWS / Floci (planned in Work Item 065)

## Getting Started

### Prerequisites

- Ruby 4.0.3
- Node.js 20.19.0
- Docker and Docker Compose
- Make

### Local Setup

The easiest way to run the app locally is the Dockerized stack:

```sh
make stack/up STACK_ARGS="-d --build"
```

Then open:

- `http://localhost:20001` for the app
- `http://localhost:20001/up` for health
- `http://localhost:20001/letter_opener` in development for email previews

Stop it with:

```sh
make stack/down
```

If you prefer the native Ruby/Node workflow:

```sh
bin/setup --skip-server
bin/dev
```

`bin/setup` installs dependencies and prepares the database; `bin/dev` starts Rails and Vite together.

### Database Bootstrap

Required bootstrap records live in `db/data/`. The repository keeps demo content separate in `db/seeds.rb`.

When you need the bootstrap data path explicitly, use the Rails data-migration flow documented in `db/data/README.md`.

## End-to-End Walkthrough & Operations Guide

This guide walks through the full order lifecycle from creation to delivery, explaining how payments are processed, how the PM accepts an order, and how to unblock payments in local development.

### Order Lifecycle States

1. **`draft`**: Client customizes catalog selections and attaches vertical/order inputs (`/orders/new` -> `/orders/:id/edit`).
2. **`pending`**: Client submits the order with simulated payment details. Payment intent is created in `processing`.
3. **`paid`**: Asynchronous payment confirmation webhook is ingested (`payment.succeeded`). Order unlocks for operator fulfillment.
4. **`in_progress`**: Operator/PM reviews the paid order and clicks **"Aceptar orden"**. Fulfillment starts.
5. **`completed`**: Operator/PM completes fulfillment and clicks **"Marcar como completado"**.

---

### Step-by-Step Walkthrough

#### 1. Start the Environment

```sh
make stack/up STACK_ARGS="-d --build"
```

Open `http://localhost:20001` in your browser. (Email notifications can be previewed at `http://localhost:20001/letter_opener`).

#### 2. Create and Submit an Order (Client Role)

1. Ensure the top navbar role switcher is set to **Client**.
2. Click **"New Order"** or navigate to `/orders/new`.
3. Choose offers/packages from the catalog.
4. Enter an **Order Name** and the required order details/inputs for the selected catalog profile.
5. Click **"Proceed to Payment"** to open the interactive 3D payment card modal.
6. Enter credit card details (you can interact with the card or flip it to view/enter CVC) and click **"Pagar orden"**.
7. The order is submitted and appears in the orders list with status **Pending** and payment badge **"Pago en proceso"**.

#### 3. Confirming / Unblocking the Payment (Webhook Processing)

Because real-world payment gateways (and the sandbox) process transactions asynchronously, orders remain in `pending` until a webhook confirms the transaction. To complete the payment in local development:

- **Method A — From the Web UI (Dev Tools):**
  1. Open the order detail page (`/orders/:id`).
  2. Notice the yellow **"🛠️ Dev Tools"** box above the order details.
  3. Click **"Simulate Payment Succeeded"**.
  4. The webhook is fired internally. The payment badge switches to **"Pagado"** in real time via ActionCable, and the PDF invoice is issued.

- **Method B — From the Terminal:**
  Run the signed webhook trigger targeting the order ID:
  ```sh
  make payments/send_signed_fake_webhook PROJECT_ID=<id>
  ```
  *(Replace `<id>` with the numerical order ID, e.g. `PROJECT_ID=1`)*.

#### 4. Accept the Order (Operator / PM Role)

1. In the top navbar, switch the role to **PM**.
2. Navigate to the Operator Workspace orders table at `/orders`.
3. Open the order detail page (`/orders/:id`).
4. Notice that now that the payment is confirmed, the **"Aceptar orden"** button is unlocked.
5. Click **"Aceptar orden"** -> the order transitions to **`In Progress`** (`in_progress`).

#### 5. Fulfillment & Final Delivery

1. The operator reviews the submitted order details and attached inputs.
2. The team can exchange notes using the **Comments** thread on the order page.
3. Once fulfillment is finished, the operator clicks **"Marcar como completado"**.
4. The order status updates to **`Completed`** (`completed`).

---

### Exception Flows

- **Cancellation & Reopening:**
  - Before payment is finalized, an order can be cancelled by clicking **"Cancelar orden"**.
  - Cancelled orders can be reopened back into draft state by clicking **"Reabrir orden"**.
- **Refund Requests:**
  - Once paid, a client or PM can click **"Solicitar reembolso"**.
  - In the PM view, buttons to **"Aprobar reembolso"** or **"Rechazar reembolso"** will appear.

## Configuration

Environment templates live under `env/` and are split by consumer:

- `env/<env>/app/core.env`
- `env/<env>/app/db.env`
- `env/<env>/db/bootstrap.env`
- `env/<env>/stack/compose.env`
- `env/.local/<env>.env`

Useful variables include:

- `STACK_ENV`
- `APP_IMAGE_STAGE`
- `APP_PORT`
- `APP_HOST_PORT`
- `ASSETS_PORT`
- `ASSETS_HOST_PORT`
- `DB_PORT`
- `DB_HOST_PORT`
- `DB_HOST`
- `DB_NAME`
- `DB_USER`
- `DB_PASSWORD`
- `MYSQL_ROOT_PASSWORD`
- `MYSQL_DATABASE`
- `MYSQL_USER`
- `MYSQL_PASSWORD`
- `DATABASE_URL`
- `RAILS_MASTER_KEY`
- `DEFAULT_CLIENT_WORKSPACE_EMAIL`
- `DEFAULT_PM_WORKSPACE_EMAIL`
- `DEFAULT_TENANT_NAME`
- `DEFAULT_TENANT_SLUG`
- `DEFAULT_ORGANIZATION_NAME`
- `DEFAULT_ORGANIZATION_SLUG`
- `PAYMENTS_WEBHOOK_SECRET`
- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_REGION`
- `AWS_BUCKET`
- `AWS_ENDPOINT`
- `IDENTITY_SERVICE_BASE_URL`
- `K8S_NAMESPACE`
- `SMTP_ADDRESS`
- `SMTP_PORT`
- `SMTP_USER_NAME`
- `SMTP_PASSWORD`

## Testing and Quality

Canonical commands:

```sh
make lint
make test/ci
make test/qa
make test/all
bin/ci
```

Other useful targets:

```sh
make hooks/setup
make test/unit
make test/integration
make test/smoke
make test/acceptance
make test/performance
```

The pre-push hook runs `make lint` before allowing a push.

## Operations

The `ops/` directory keeps operational concerns isolated from the app code:

- `ops/compose/` for the local Docker Compose stack
- `ops/containers/` for multi-stage container builds and runtime entrypoints
- `ops/scripts/` for shell wrappers used by `make`
- `ops/infra/` for Terraform cloud infrastructure (migrating from legacy Render to AWS + Kubernetes + Floci in Work Item 065)

Branching & release model (Trunk-Based Development):

- All `work-items/*` branches open Pull Requests directly against `main` and merge via **Squash & Merge**.
- `qa` and `staging` track `main`; `prod` deploys from tagged releases (`v*`) on `main`.

## Current Status

- The customer and PM order flows are implemented.
- Payments are wired through the `fake` provider and signed webhook simulation.
- Invoices are generated and persisted after successful payments.
- Ongoing roadmap ([`docs/work-items/index.md`](docs/work-items/index.md)):
  - **062**: Rebranding to SaaS Order Processor & env/Makefile/README sanitization.
  - **063**: Clean DB baseline squash, industry-agnostic order core, and pluggable vertical schemas.
  - **064**: External `identity-service` OIDC/OAuth2 & Ruby SDK integration.
  - **065**: AWS Terraform + Kubernetes + Floci local cloud emulation replacing Render.

## Notes

- `make stack/up` supports rebuild flags through `STACK_ARGS`, for example `make stack/up STACK_ARGS="-d --build"`.
- `make stack/config` is useful for validating the Compose stack without starting containers.
