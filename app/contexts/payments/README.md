# Payments Route Map

Payments is split into three strict internal layers, while the Rails interface edge lives in `app/{controllers,jobs,mailers}/payments/`:

- `domain/` for pure Ruby payment rules, aggregates, entities, and lifecycle policies (zero `ApplicationRecord` inheritance).
- `application/` for use cases, commands, queries, and orchestration.
- `infrastructure/` for DI wiring, inbound webhook processors, outbound gateways/simulators, and ActiveRecord persistence records & mappers.

## Current Tree

```text
payments/
  domain/
    aggregates/
    entities/
    errors/
    events/
    policies/
    repositories/
    value_objects/
  application/
    commands/
    dtos/
    handlers/
    ports/
    queries/
  infrastructure/
    di/
    inbound/
      webhooks/
        event/
          handler/
    outbound/
      gateways/
      webhooks/
    persistence/
      payment/
      refund/
      webhook/
        event/
```

## Rules

- Domain code stays pure and does not depend on Rails or infrastructure.
- Application code coordinates payment workflows and returns result objects.
- Inbound infrastructure receives external webhook events or requests.
- Outbound infrastructure calls external gateways/simulators, while persistence records & mappers bridge domain POPOs to ActiveRecord.
