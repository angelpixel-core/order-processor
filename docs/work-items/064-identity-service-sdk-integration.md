---
id: identity-service-sdk-integration
aliases: []
tags:
  - work-items
  - identity
  - oidc
  - oauth2
  - sdk
depends_on:
  - agnostic-order-core-and-db-squash
order: 64
phase: work-items
status: pending
title: External Identity Service Integration (OIDC/OAuth2 & Ruby SDK Adapter)
---

# External Identity Service Integration (OIDC/OAuth2 & Ruby SDK Adapter)

## Goal

- [ ] Delegate authentication, user lifecycle, and multi-tenant OIDC/OAuth2 token verification to the external **AngelPixel Identity Service** (`https://angelpixel-core.github.io/identity-service/api-docs/openapi.json`) via its Ruby SDK gem.
- [ ] Implement an anti-corruption port & adapter in `app/contexts/identity/` that maintains a minimal local projection (`accounts`, `memberships`, `tenants`) keyed by `external_user_id` and `tenant_slug`, synchronized Just-In-Time (JIT) upon JWT/OIDC verification.
- [ ] Restrict the existing `WorkspaceResolver` role switcher strictly to offline `dev`/`test` mode.

## Scope

- `Gemfile`, `Gemfile.lock`, `vendor/gems/` (Identity Service Ruby SDK)
- `app/contexts/identity/domain/**`
- `app/contexts/identity/application/**`
- `app/contexts/identity/infrastructure/external/identity_service/**`
- `app/contexts/identity/infrastructure/persistence/**`
- `app/controllers/identity/**`, `app/controllers/application_controller.rb`
- `env/*/app/core.env`, `env/*/app/secrets.local.env`

## Affected Docs

- `docs/work-items/064-identity-service-sdk-integration.md`
- `docs/work-items/index.md`

## Checklist

- [ ] Integrate the Identity Service Ruby SDK gem (or scaffold the anti-corruption client matching the OpenAPI 3.1.0 contract: `/oauth2/authorize` PKCE, `/api/v1/oauth2/token`, `/api/v1/auth/me`, `/.well-known/jwks.json`, `x-tenant-id`).
- [ ] Implement `Identity::Application::Ports::IdentityProvider` and `Identity::Infrastructure::External::IdentityService::Client` with JWKS RS256 verification and tenant claim validation (`tenantId` == `x-tenant-id`).
- [ ] Refactor local persistence projection to store `external_user_id` and `tenant_slug` with JIT provisioning/sync on login/token validation, removing local password/user-management ownership.
- [ ] Guard `WorkspaceResolver` and the navbar role switcher behind an explicit `dev`/`test` offline-demo feature flag.
- [ ] Configure `IDENTITY_SERVICE_BASE_URL`, `IDENTITY_SERVICE_CLIENT_ID`, `IDENTITY_SERVICE_CLIENT_SECRET`, and `IDENTITY_SERVICE_TENANT_ID` across `env/`.

## Validation

- [ ] Unit and integration specs covering OIDC callback, JWT/JWKS validation, cross-tenant rejection (`403`), and JIT account projection pass with WebMock/VCR stubs.
- [ ] `make lint` (`rubocop`, `brakeman`, `zeitwerk:check`, `packwerk check`) passes cleanly.
