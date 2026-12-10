# Remaining blockers and dependencies

> Historical PR359 handover. Current incremental status and measured results: [post-PR359 report](M3_POST_PR359_REMAINING_WORK_REPORT.md).

Final classification: PARTIAL. Work is reviewable; full BRD acceptance is not complete.

1. BRD v2.4-R1 is now fully available/read; the earlier missing-master blocker is resolved. Pending policies remain pending; complete product/technical sign-off is still absent.
2. Mapbox native integration exists, but no restricted public client token was configured. No live tile/marker runtime claim. Verify E2E-20261111-05/06 with approved configuration. SDK installation alone is not proof.
3. Backend Develop runtime endpoints exist behind opt-in feature flags, restricted DB roles, complete C04 admission and visibility/storage providers. Deployed endpoint enablement is not verified. Map secure capture/upload/moderation and Gallery private-content/mutation journeys remain incomplete.
4. Hobbies server achievements schema and earning/threshold approval remain unavailable. M3 shared XP ownership is PROPOSED, not confirmed. Do not use the earlier unsupported achievements-retired claim.
5. M2 shared identity/privacy/Premium/wallet/switching; M4 communication/gifts/live; M1 Diary/AI; M5 Groups/context integrations need compatible authenticated Hobbies composition and owner review. Do not duplicate their backends.
6. v2.4-R1 P-05 Hobbies matching semantics, P-07 inactivity details, P-12 photo/description limits/retry, P-13 Diary lifecycle, P-15 shared leads remain unresolved except explicitly documented later M2 subdecisions.
7. Visual gallery contains exact Android source snapshots and original HTML snapshots, not acceptance of every populated/stateful design. Significant populated-state parity remains unverified. Keep PR Draft.
8. Develop has later cross-member work; no automatic merge/rebase. Any PR conflicts must be resolved under M5 coordination without rewriting history or overwriting other work.
