# M3 post-PR363 implementation and QA

9 December 2026, Asia/Colombo. The implementation branch is `Member-3`, starting at `32ddfd542591eb63b76d3ea2cda0a57c4df227ac`. The `Develop` baseline is `a820ef8345ef8014f0c568877c6edd1e3a2bef2f`. The verified starting trees are identical.

## Implementation

- H05 uses visible `1`, `2`, and `3` carousel controls. The selected control exposes its name, selected state, and tap action as one accessibility node. The 48 dp minimum hit area, swipe, existing destinations, and reduced-motion page handling are preserved.
- H72 presents a loading heading with a live-region announcement and four decorative placeholders. Compact and enlarged layouts can scroll. The existing route opens its ready state. H72 is verified through the existing widget's explicit loading state and awaits the approved dashboard aggregation handoff for live route verification.
- Hobbies navigation retains one row where the scaled labels fit. At compact dimensions it wraps complete labels into additional rows, preserves 48 dp targets, and retains selection and enabled-state semantics.
- The large-text Map banner shows the full secondary description with the existing Map action. Its height includes the measured wrapped description and its content can scroll when the viewport is shorter.
- The 32 existing Hobbies screen sources, Gallery and Map permission flows, Mapbox SDK and markers, and guarded shared-owner handoffs were preserved. No new screen, route, runtime service, or business requirement was added.

## Validation and evidence

The pinned Flutter 3.47.5 / Dart 3.13.4 SDK resolved the exact package lock. Initial offline resolution lacked `livekit_client` 2.15.0. Online locked resolution succeeded. Flutter regenerated a localization file with formatting-only changes, which was excluded from the delivery scope.

| Check | Result |
| --- | --- |
| Formatting and diff | Affected Dart files formatted with their existing styles. `git diff --check` passed. |
| Flutter analyzer | No issues. |
| Focused widget tests | 305 passed across Hobbies, responsive/accessibility, Hobbies routes and module-shell navigation. Tests assert full scaled label width, non-overlapping and hit-testable destinations, complete Map text, and reachable Map action. |
| Windows fixture capture | Four compact 320 dp captures at 200% text were redone and visually inspected. Standard and large captures from the earlier pass are retained as historical fixtures. |
| Full Flutter regression | 3,808 passed, zero failed, one existing configuration-dependent Supabase skip. Ran on the pinned Windows Flutter SDK with `--concurrency=2`. |
| Secret scan | Gitleaks 8.30.1 with full redaction reported zero findings in the changed Dart diff and review deliverables. |
| Prototype integrity | 21 of 21 SHA-256 file hashes and the archive SHA-256 matched before and after. |

The historical Android fixtures are from PR #363. All 103 checksums and dimensions match the checked-in manifest. The [local review gallery](M3_VISUAL_REVIEW_GALLERY.html) links the 74 rendered HTML states, available Android baseline fixtures, and Windows Flutter captures. The compact comparison uses 320 logical pixels at 200% text and shows the complete Map copy and navigation labels. The gallery's Windows and prototype images are local to this workstation. Android system bars, hardware and permission behavior still require a device run.

The low-RAM continuation authorizes the existing GitHub Android workflow to verify the APK build. Local Android tooling was left uninstalled. Device screenshots, native Android runtime and authenticated acceptance remain open. Earlier native Mapbox tile and marker verification applies to the preserved implementation. The documented Mapbox development define file is absent from this workstation.

## Release and owner dependencies

| Owner | Pending acceptance |
| --- | --- |
| M2 / M6 | Approved non-production API and Supabase configuration, disposable account, Hobbies admission, flags and private storage. The verified checkout has no approved handover file. |
| M2 / M3 / M6 | Trusted Map capture, authorized photo-reference handoff and submission reads, Admin moderation and Flight Points ledger acceptance. |
| M5 / M2 | Deployed Club membership, roles, quota and lifecycle authority. |
| M2 / M4 | Canonical profile/privacy setup and shared notification, communication, gift and wallet acceptance. |
| M1 / M2 / M5 / Product | Hobbies XP rules, Diary and AI contract handoffs, consent, catalogue and remaining design decisions. |

GitHub reports [Android CI success on PR #363](https://github.com/Thulaanchan/Andril-Frontend/actions/runs/48297301921/job/148279989510) for the baseline SHA above. The continuation uses the Draft PR's checks and linked job steps as the source for exact-head cloud results. The current workflow builds `build/app/outputs/flutter-apk/app-debug.apk` and has no artifact upload. The minimal change for M5/M6 approval is an `actions/upload-artifact` step guarded by `steps.build_apk.outcome == 'success'`, pointing to that APK. No workflow modification or merge is part of this delivery.
