---
id: agnostic-order-core-and-db-squash
aliases: []
tags:
  - work-items
  - architecture
  - database
  - migrations
  - ordering
  - catalog
depends_on:
  - order-processor-rebranding-and-sanitization
order: 63
phase: work-items
status: pending
title: Clean DB Baseline Squash, Agnostic Order Core & Pluggable Vertical Schemas
---

# Clean DB Baseline Squash, Agnostic Order Core & Pluggable Vertical Schemas

## Goal

- [ ] Replace the 28 incremental historical migrations with a clean, context-organized database baseline centered on `orders` (eliminating `projects`, `clients`, `pms`, `video_types`, `video_type_selections`, `source_videos`, and `project_id` foreign keys).
- [ ] Remove legacy compatibility shims in `app/models/` (`Project`, `Offering`, `OfferingVariant`, `VideoType`, `VideoTypeSelection`) and consolidate remaining persistence models under `app/contexts/*/infrastructure/persistence/`.
- [ ] Generalize the ordering & catalog core to be 100% industry-agnostic by replacing hardcoded video/footage columns with structured `custom_attributes` / `inputs` JSON validated against pluggable vertical/offer schemas (`media_editing` and `ecommerce` as built-in example presets).

## Scope

- `db/migrate/*`, `db/schema.rb`, `db/data/*`, `db/seeds.rb`
- `app/models/*`
- `app/contexts/ordering/**`, `app/contexts/catalog/**`, `app/contexts/fulfillment/**`, `app/contexts/payments/**`, `app/contexts/billing/**`, `app/contexts/notifications/**`
- `app/controllers/ordering/*`, `app/views/ordering/*`, `app/presenters/ordering/*`
- `lib/parsers/*` (scoped as vertical-specific field/preview extensions)

## Affected Docs

- `docs/work-items/063-agnostic-order-core-and-db-squash.md`
- `docs/work-items/index.md`
- `db/data/README.md`

## Checklist

- [ ] Squash `db/migrate/` into clean baseline migrations per bounded context using canonical table/column names (`orders`, `order_id`, `owner_account_id`, `participant_account_id`).
- [ ] Drop legacy tables (`projects`, `clients`, `pms`, `video_types`, `video_type_selections`, `source_videos`) and compatibility shims (`Project`, `Offering`, `OfferingVariant`, `VideoType`, `VideoTypeSelection`).
- [ ] Move remaining ActiveRecord models (`Order`, `Comment`, `Notification`, `Offer*`) out of `app/models/` into their respective `infrastructure/persistence/` layers.
- [ ] Introduce pluggable vertical/offer schema definitions (`vertical_key`, `input_schema` / `custom_attributes` JSON) with dynamic form fields and card/detail presenters.
- [ ] Provide `media_editing` (including URL metadata/preview parsing) and `ecommerce` (generic SKU/product attributes) as vertical presets in `db/seeds.rb` / `db/data/`.

## Validation

- [ ] Clean database recreation (`make db/setup` and `rails db:migrate:with_data`) succeeds from scratch on MySQL.
- [ ] `make lint` (`rubocop`, `brakeman`, `zeitwerk:check`, `packwerk check`) passes with 0 offenses.
- [ ] Full unit, integration, and system test suites pass with 0 failures.
