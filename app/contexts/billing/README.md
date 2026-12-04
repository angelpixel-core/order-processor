# Billing Route Map

Billing is split into three strict internal layers, while the Rails interface edge lives in `app/{jobs,mailers,views}/billing/`:

- `domain/` for pure business rules.
- `application/` for use cases and orchestration.
- `infrastructure/` for DI wiring, inbound event consumers, outbound tax integrations, and ActiveRecord persistence.

## Current Tree

```text
billing/
  domain/
  application/
  infrastructure/
    di/
    inbound/
      event_consumers/
    outbound/
      integrations/
        tax_providers/
          arca/
    persistence/
      invoice/
```

## Current Physical Subtrees

- `infrastructure/di/`
- `infrastructure/inbound/event_consumers/`
- `infrastructure/outbound/integrations/tax_providers/`
- `infrastructure/persistence/invoice/`

## Rules

- Domain code does not depend on Rails controllers, views, or framework renderers.
- Application use cases return result objects and coordinate domain work.
- Inbound infrastructure receives external events, requests, or protocol messages.
- Outbound infrastructure calls external systems, while persistence records & mappers bridge domain models to ActiveRecord.
