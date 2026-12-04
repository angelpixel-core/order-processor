---
id: order-processor-rebranding-and-sanitization
aliases: []
tags:
  - work-items
  - rebranding
  - sanitization
  - env
  - makefile
  - docs
depends_on:
  - ci-main-branch-trigger
order: 62
phase: work-items
status: pending
title: SaaS Order Processor Rebranding, Env/Makefile Sanitization & README Cleanup
---

# SaaS Order Processor Rebranding, Env/Makefile Sanitization & README Cleanup

## Goal

- [ ] Rebrand the application from `Video Project Submission App` / `Video Clip Store App` (`video_project_submission_app`) to **SaaS Order Processor** (`OrderProcessor` / `order_processor`).
- [ ] Sanitize all `README.md` files (root, `env/`, `ops/`, `app/contexts/`), removing empty stubs and outdated references to `app/domains/`, Render, and Wanderlust Videos.
- [ ] Sanitize `Makefile`, `ops/scripts/`, `ops/compose/`, and `env/` templates by removing all `RENDER_*` variables and renaming containers, networks, volumes, and databases to `order_processor_*` while keeping MySQL for `dev`/`test` and PostgreSQL for `qa`/`staging`/`prod`.

## Scope

- `config/application.rb`, `config/database.yml`, `config/cable.yml`, `config/environments/*`
- `Makefile`, `ops/scripts/*`, `ops/compose/compose.yml`, `ops/containers/*`
- `env/**/*`
- `README.md` and `**/README.md` (across root, `env/`, `ops/`, `app/contexts/`, `docs/`)

## Affected Docs

- `docs/work-items/062-order-processor-rebranding-and-sanitization.md`
- `docs/work-items/index.md`
- `README.md`

## Checklist

- [ ] Rename Rails module in `config/application.rb` (and references) to `OrderProcessor`.
- [ ] Rename Docker Compose services, containers, volumes, and network to `order-processor-*` / `order_processor_net`.
- [ ] Update `config/database.yml` and `env/` templates to `order_processor_development` / `order_processor_test`, keeping MySQL in `dev`/`test` and PostgreSQL in `qa`/`staging`/`prod`.
- [ ] Remove all `RENDER_*` variables and Render-specific targets/flags from `Makefile` and `ops/scripts/secrets.sh`.
- [ ] Standardize environment variables for `AWS_*`, `IDENTITY_SERVICE_*`, and `K8S_*` across `env/<env>/` and `env/example/`.
- [ ] Rewrite root `README.md` for **SaaS Order Processor** (`angelpixel-core/order-processor`) and sanitize/prune subfolder `README.md` stubs.

## Validation

- [ ] `make lint` (`rubocop`, `brakeman`, `bundler-audit`, `zeitwerk:check`, `packwerk check`) passes cleanly.
- [ ] `make test/unit` and `make test/integration` pass with 0 failures.
- [ ] `make stack/config` validates `ops/compose/compose.yml` without warnings or errors.
