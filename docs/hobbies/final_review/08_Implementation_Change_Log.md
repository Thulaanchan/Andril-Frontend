# Implementation changes

- Home uses original Explore Hobbies, Map and Gallery reference assets; native actions, semantic labels, text-scale fallback and reduced-motion indicator handling. Main canvas uses subtle mint decoration; Home masthead text is readable against it.
- Home opens Map, XP and Diary unavailable states through normal navigation. Guards retained. Existing navigation test updated to verify destination failure states and safe return rather than treating unavailable services as inert shortcuts.
- Authenticated owner Gallery metadata integration through existing AndrilApiClient/session transport; no arbitrary owner/module headers, credential overrides, public media URLs or fake content. Private/cover/video metadata retained in view model.
- Authenticated Map discovery read + loading/empty/denied/error/retry/disposal binding. Scope clears cached attractions on disposal. Actual Android Mapbox MapWidget, style loading, geographic circle markers/taps and safe tile errors added; no fallback drawing claimed as live integration.
- Map requires a short description. Pending description length is configurable only from a verified contract, replacing hardcoded 280. Negative/nonfinite GPS and proximity rejected. Default permission and GPS values no longer fabricate evidence.
- Camera capture supports asynchronous provider, single capture, unavailable/empty/error/retry, monotonic expiry and late-response suppression across session restarts. No placeholder camera reference is emitted.
- XP achievements restored to BRD scope using server-fed locked/unlocked/empty/unavailable component, foreign-module data withheld, null profile guarded, negative correction history formatted accurately. No thresholds or rewards computed.
- Diary opens current date instead of a hardcoded December 1. AI has blank/501 validation, exact-500 tests for both tiers, pending-send guard, failure prompt recovery, safe empty response handling and latest-answer visibility.
- Isolated Android visual harness captures 29 original source surfaces; fixtures confined to tests. No real API replaced with mocks.

## Post-PR359

Authenticated Hobbies now composes existing community, M5 Clubs and Flight Points adapters. Gallery gains owner-only volatile access grants, JPEG selection/preview/upload/progress/confirmation/retry, title/cover/delete callbacks and immediate revocation. Flight Points uses canonical ledger component IDs/types and paginated history without deriving lifetime/place metrics from net balance. Discovery no longer fabricates verification, and connection writes require real revisions and confirmed DTO state. Android location acquisition uses native LocationManager with unchanged permission, proximity, accuracy and two-minute checks. Native Mapbox host callbacks and gesture handling are verified separately from Flutter screenshot surface conversion. See the consolidated post-PR359 report for exact acceptance limits and results.
