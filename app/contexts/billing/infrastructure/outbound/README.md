# Billing Outbound Infrastructure

Outbound infrastructure is called by billing when it needs something outside the core.

## Contents

- `integrations/tax_providers/` - third-party fiscal integrations.

## Conceptual Labels

- `integrations/` is the semantic bucket for outbound third-party dependencies.

## Rule

- Outbound infrastructure implements dependencies that billing calls, not dependencies that call billing.
