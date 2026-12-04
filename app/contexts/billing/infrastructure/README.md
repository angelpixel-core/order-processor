# Billing Infrastructure

Infrastructure connects billing to external tax providers, event consumers, dependency injection, and ActiveRecord persistence.

## Contents

- `di/` - `dry-system` dependency container configuration.
- `inbound/` - entry points that bring external events or requests into billing.
- `outbound/` - integrations billing calls when it needs external behavior.
- `persistence/` - ActiveRecord `*Record` models, mappers, and repositories.

## Rule

- Direction matters more than technology name.
- If billing receives it, it is inbound.
- If billing calls it, it is outbound.
- Persistence records and mappers stay isolated in `persistence/`.

## Current Physical Paths

- `di/`
- `inbound/event_consumers/`
- `outbound/integrations/tax_providers/`
- `persistence/invoice/`
