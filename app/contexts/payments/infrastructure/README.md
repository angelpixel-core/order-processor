# Payments Infrastructure

Payments infrastructure connects the bounded context to external providers, dependency injection, and ActiveRecord persistence.

## Contents

- `di/` - `dry-system` dependency container configuration.
- `inbound/` - external webhook event processors and handlers.
- `outbound/` - payment gateways and webhook simulators.
- `persistence/` - ActiveRecord `*Record` models, bidirectional mappers, and repositories.

## Rule

- If payments receives it, it is inbound.
- If payments calls it, it is outbound.
- Persistence records and mappers stay isolated in `persistence/`.
