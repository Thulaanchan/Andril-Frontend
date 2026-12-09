# M4 final screen correction batch — 9 December 2026

Status: implemented source corrections; final M4 acceptance is incomplete.

## Repository baseline and preserved work

| Repository | Verified branch | SHA |
| --- | --- | --- |
| Flutter | Develop | f5950c461f2d689406a7036e59bd1dbfc3d6eedd |
| Backend | Develop | c7cda8efa1cc25d5db62cf37ba0633065398eaf7 |
| Admin | Admin | 366796b3e357994efa4d4fa72e7e4c705d7a4a3d |

GitHub API verification confirms PRs #277–#284 are merged. All 67 unique published files remain present; see [the complete manifest](published-files.json), including PR titles, merge SHAs and original file lists. The original main checkout (5e44a99), local changes and stashes were preserved. Implementation uses an isolated checkout based on Develop. No merge to Develop/main is authorized or performed by this batch; M5 retains merge authority and independent M6 acceptance is pending.

## Implemented corrections

### CF-08 chat

The existing HTTP conversation screen now disables composition and send during bootstrap, pending submissions, unavailable states and authorization denial. The existing view model retains submitted text and its request identity. Failed and uncertain submissions are visible and allow explicit retry with the same exact request ID and text. Successful sends reload canonical server history; the UI never invents delivery/read receipts or sender metadata. Already reconciled messages are displayed once. Existing cursor pagination is reachable through a Load older messages control. Refresh reloads authoritative history. Access revocation clears the unsent draft. The composer is inside SafeArea.

A. UI/UX: visible pending/failure/unknown states, disabled actions, accessible tooltips and responsive scrolling. B. Business rules: existing repository, transport, scope validation, reconciliation and request replay semantics retained. C. Non-functional: widget coverage at 320×600, 390×844 and 430×932; negative revocation and transient failure recovery.

### CF-10 notifications

Added a channel preferences screen reachable from each module's existing authenticated notification inbox route. It uses the existing NotificationsHttpRepository GET/PUT bindings for inAppEnabled, pushEnabled and emailEnabled. Save prevents concurrent submissions and reloads server values after exact 204 confirmation. An uncertain/failed save clears the draft controls and offers a read-only reload before another explicit save. Denied or replaced session/module/profile scopes clear the screen and ignore late responses. No provider registration, notification dispatch or local success simulation was added.

A. UI/UX: module accent, three accessible switches, loading, reload/error and unavailable states, scrollable narrow-screen layout. B. Business rules: current trusted profile/session checks before and after await, server-authoritative reconciliation, no automatic write retry. C. Non-functional: three requested viewports, production inbox navigation, duplicate-save suppression, denied access, failed-write recovery and late-response suppression tested.

## Existing scope reviewed

The affected regression suite exercises module chat entry/navigation, Classroom/Club/Zone group screens, participant/detail flows, guarded text chat, Social-only MoodTone presentation, gift picker visuals, incoming/outgoing/active audio and video surfaces, stream discovery/host/viewer/summary surfaces, notification inbox/detail/read-state and module navigation. Existing group gift/call controls remain absent. The approved gift assets, private/group layouts, official branding, module themes, API clients, DTOs, repositories, TeamIntegration bindings and fail-closed production constructors were retained.

Green widget/contract tests are source-level evidence, not authenticated host/provider acceptance.

## Remaining functional and contract blockers

| Scope | Exact remaining boundary | Owner / next evidence |
| --- | --- | --- |
| Gifts | Canonical OpenAPI lists GET /api/v1/economy/gifts/catalog and POST /api/v1/economy/modules/{module}/gifts but omits detailed catalogue/send request and response schemas, stable asset mapping, receipt/reconciliation and insufficient-balance vs idempotency-conflict discrimination. Flutter has no verified gift transaction binding. Preserve the existing fail-closed production path and preview-only picker. | M2 financial contract and wallet reconciliation; M4 frontend binding after contract confirmation; M5 current Social recipient authorization; M6 independent negative acceptance. |
| Calling | Current canonical REST initiation, state, accept/reject/cancel/end/token routes exist. Detailed response schemas and action payload/version semantics are absent from this OpenAPI. Existing Flutter call surfaces remain unavailable in production and there is no Flutter LiveKit media adapter in this repository. Provider readiness, sandbox credentials, real incoming delivery and two-device media/permission/reconnect acceptance were not supplied. This is an integration/acceptance gap, not a claim that all call endpoints are absent. | M4 backend/RTC contract projection and Flutter adapter; M2 session/device standing; M5 participant/match/block authorization; M6 device/provider/security acceptance. |
| Streaming | No live-stream session lifecycle/provider/moderation operation is published in current canonical OpenAPI. Existing host/viewer/session screens remain guarded previews/unavailable production surfaces. No Premium or streaming capacity rules are invented. | M4 backend approved streaming lifecycle and media/moderation contract; M2/M5 eligibility where applicable; M6 acceptance. |
| MoodTone | Existing backend/client contracts reject non-null MoodTone pending the approved vocabulary. Social-only UI does not establish an accepted wire vocabulary. | M4 approved Social vocabulary/payload; M5 Social authorization. |
| Attachments | Private media APIs exist, but current chat text projections contain no approved attachment-message/receipt projection. Do not infer message authorization from a generic upload. | M4 communication projection with M2 private file access and M5 scope authorization; M6 revoked/expired-access checks. |
| Hosted acceptance | No authenticated TeamIntegration acceptance session or disposable two-account fixtures supplied to this run. No live gift transaction, call media or streaming session claimed. | M5 hosted coordination and M6 independent acceptance. |

Older backend A02/D11 documents describe pre-integration availability. Current canonical OpenAPI and runtime source at c7cda8e supersede those route/provider-status statements. LiveKit Cloud selection is recorded by DEC-M4-RTC-01; provider selection itself is not reported as an unresolved blocker.

## Verification

- Flutter 3.47.5 / Dart 3.13.4: enforce-lockfile passed; pubspec.lock unchanged. Installed default Flutter 3.50.0 was incompatible and was not used for final validation.
- Affected M4 suite: 284 passed before final additional denial/navigation coverage; dedicated final preferences suite: 7 passed.
- Flutter analyzer: no issues found for the implementation.
- Full-suite, Chrome captures, secret scan and exact-head CI outcomes are recorded in the publication report after completion.
- No Android device/emulator was detected. Native media/permission behavior remains unverified.

## Local visual gallery

Interactive actual Flutter widgets: http://127.0.0.1:8894/ . Screens/state/viewport controls include the corrected HTTP conversation and notification preferences, plus the earlier M4 handover gallery rebuilt against the latest widget source. Local fixtures are explicitly labeled and never imported into production. Screenshot index: http://127.0.0.1:8894/screenshots/ . Review sources and logs remain in the isolated checkout's untracked review directory.

Hosted authenticated acceptance: pending. This batch does not assert production readiness.
