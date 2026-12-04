---
id: work-items-index
aliases: []
tags:
  - work-items
  - tickets
  - implementation
order: 0
phase: work-items
title: Work Items Index
---

# Work Items Index

Work items are implementation documents. Each one should map back to the docs it resolves and the checklist items it affects.

Payments docs are centralized at [Payments Index](../payments.md).

## Standard Frontmatter

- `id`
- `title`
- `phase: work-items`
- `order`
- `status`
- `depends_on`
- `tags`

## Standard Content

- `## Goal`
- `## Scope`
- `## Affected Docs`
- `## Affected Ops`
- `## Checklist`
- `## Validation`
- `## Notes`
- `## Related Docs`
- `## Related Sections`

## Naming

- Use numeric prefixes for ordering.
- Keep the title focused on the implementation outcome.
- Add one work item per coherent unit of development.

## 1

- [x] [Bootstrap and Environment](./001-bootstrap-and-environment.md)

## 2

- [x] [Testing Foundation](./002-testing-foundation.md)

## 3

- [x] [CI/CD and Environments](./003-ci-cd-and-environments.md)

## 4

- [x] [Frontend Toolchain](./004-frontend-toolchain.md)

## 5

- [x] [SSH Authentication and Commit Signing](./005-ssh-authentication-and-commit-signing.md)

## 6

- [ ] [Render Infrastructure Requirements](./006-render-infrastructure-requirements.md)

## 7

- [ ] [Database Engine and IaC Strategy](./007-database-engine-and-iac-strategy.md)

## 8

- [x] [Render Stack Portability](./008-render-stack-portability.md)

## 9

- [ ] [Render Portability Validation](./009-render-portability-validation.md)

## 10

- [ ] [Render Bootstrap Guide](./010-render-bootstrap-guide.md)

## 11

- [x] [Sprint 0 Data Model](./011-sprint-0-data-model.md)

## 12

- [x] [Sprint 0 Client Views](./012-sprint-0-client-views.md)

## 13

- [x] [Notification Delivery Channels](./013-notification-delivery-channels.md)

## 14

- [x] [In-App PM Notifications](./014-in-app-pm-notifications.md)

## 15

- [x] [Order Lifecycle States](./015-project-lifecycle-states.md)

## 16

- [x] [Role Switcher Prototype](./016-role-switcher-prototype.md)

## 17

- [x] [PM Acronym Inflection Cleanup](./017-pm-acronym-inflection-cleanup.md)

## 18

- [x] [Mail Delivery Environment Setup](./018-mail-delivery-environment-setup.md)

## 19

- [x] [Optional Realtime PM Notifications](./019-optional-realtime-pm-notifications.md)

## 20

- [x] [Git Pre-Push Lint Gate](./020-git-pre-push-lint-gate.md)

## 21

- [x] [Floating PM Notifications](./021-floating-pm-notifications.md)

## 22

- [x] [PM Orders Table](./022-pm-projects-table.md)

## 23

- [x] [PM Orders Table Interactions](./023-pm-projects-table-interactions.md)

## 24

- [x] [Avatar Navbar Account Menu](./024-avatar-navbar-account-menu.md)

## 25

- [x] [Profile and Avatar Uploads](./025-profile-avatar-uploads.md)

## 26

- [x] [Profile Read-Only View](./026-profile-read-only-view.md)

## 27

- [x] [Profile Avatar Storage](./027-profile-avatar-storage.md)

## 28

- [x] [Client Notifications and Toasts](./028-client-notifications-persistent-toasts.md)

## 29

- [x] [Raw Footage Provider Metadata](./029-raw-footage-provider-metadata.md)

## 30

- [x] [Payment Details Card Flip](./030-payment-details-card-flip.md)

## 31

- [x] [Payment Domain and Idempotency](./031-payment-domain-and-idempotency.md)

## 32

- [x] [Fake Payment Provider Adapter](./032-payment-provider-fake.md)

## 33

- [x] [Payment Webhook Ingestion](./033-payment-webhook-ingestion.md)

## 34

- [x] [Payment Event Handler Pipeline](./034-payment-event-handler-pipeline.md)

## 35

- [x] [Payment Retry and Observability](./035-payment-retry-and-observability.md)

## 36

- [x] [Order Status Badge Realtime](./036-project-status-badge-realtime.md)

## 37

- [x] [Payment History on Order Show](./037-payment-history-on-project-show.md)

## 38

- [x] [Signed Fake Payment Webhook Trigger](./038-signed-fake-payment-webhook-trigger.md)

## 39

- [x] [Payment Outbound Notifications](./039-payment-outbound-notifications.md)

## 40

- [x] [Payment Invoice Generation and Storage](./040-payment-invoice-generation-and-storage.md)

## 41

- [x] [Application Boundaries and Repositories](./041-application-boundaries-and-repositories.md)

## 42

- [x] [Order Workflow Orchestration](./042-order-workflow-orchestration.md)

## 43

- [x] [Payment Final Failure Notifications](./043-payment-final-failure-notifications.md)

## 44

- [x] [Order Domain and Project Rename](./044-order-domain-and-project-rename.md)

## 45

- [x] [Capacity Reservation Workflow](./045-capacity-reservation-workflow.md)

## 46

- [x] [Data Bootstrap Migrations](./046-data-bootstrap-migrations.md)

## 47

- [x] [Order Reopen and Refund Review Flow](./047-order-reopen-and-refund-review-flow.md)

## 48

- [x] [Billing Presentation and Adapter Taxonomy](./048-billing-presentation-and-adapter-taxonomy.md)

## 49

- [ ] [Availability Policy Per Marketplace](./049-availability-policy-per-marketplace.md)

## 50

- [ ] [Grouped RuboCop Reporting](./050-grouped-rubocop-reporting.md)

## 53

- [x] [Payment Card Backface Isolation and Sandbox Integration](./053-payment-card-backface-isolation-and-sandbox.md)

## 54

- [x] [E2E Operations Walkthrough and Bundle Sync Automation](./054-e2e-operations-walkthrough-and-bundle-sync.md)

## 55

- [x] [Payment History UI Refinement, Dev Tools Guard and Webhook CLI Fix](./055-payment-history-ui-and-webhook-cli.md)

## 56

- [x] [Conversation and Comments UI Refinement](./056-conversation-comments-ui-refinement.md)

## 57

- [x] [Contexts, Shared Kernel and Legacy Folder Cleanup (Phase 1)](./057-contexts-shared-kernel-and-legacy-cleanup.md)

## 58

- [x] [Context Infrastructure Unification and Ordering/Fulfillment Alignment (Phase 2)](./058-context-infrastructure-and-ordering-alignment.md)

## 59

- [x] [Rails Interface Layer Segmented by Context (Phase 3)](./059-rails-interface-layer-by-context.md)

## 60

- [x] [Payments Domain POPO and ActiveRecord Persistence Decoupling (Phase 4)](./060-payments-domain-popo-decoupling.md)

## 61

- [x] [CI Workflow Main Branch Pull Request Trigger](./061-ci-main-branch-trigger.md)

## 62

- [x] [SaaS Order Processor Rebranding, Env/Makefile Sanitization & README Cleanup](./062-order-processor-rebranding-and-sanitization.md)

## 63

- [ ] [Clean DB Baseline Squash, Agnostic Order Core & Pluggable Vertical Schemas](./063-agnostic-order-core-and-db-squash.md)

## 64

- [ ] [External Identity Service Integration (OIDC/OAuth2 & Ruby SDK Adapter)](./064-identity-service-sdk-integration.md)

## 65

- [ ] [Cloud Infrastructure Migration (Render -> Terraform + Kubernetes + AWS/Floci)](./065-aws-terraform-k8s-floci-infrastructure.md)
