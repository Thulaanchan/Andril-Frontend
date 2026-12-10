# Member-03 Hobbies review handover

> Historical PR359 handover; [current post-PR359 report](M3_POST_PR359_REMAINING_WORK_REPORT.md) records the later native Mapbox/camera/GPS verification and implementation.

Classification: **PARTIAL**. This is a reviewable increment, not full BRD acceptance.

The source is BRD v2.4-R1, 11 November 2026, read in full (20 pages). The original HTML prototype has 74 definitions at a 390 × 844 logical viewport. All 29 existing Hobbies screen source files remain. Home and Map receive direct visual/integration changes; the shared Hobbies canvas is softened to the mint prototype reference. The retained achievement capability is a conditional XP component rather than a new standalone route.

## Requirement and scope checks

- [Traceability matrix](02_Complete_BRD_Prototype_Flutter_Matrix.csv): 33 feature/dependency rows, 74 prototype candidates, 269 reclassified historical observations and 19 policy decisions. These overlapping rows are not a compliance percentage denominator.
- [Inventory](07_Final_Complete_Hobbies_Screen_Inventory.md): preserved sources and component/state boundaries.
- [Changes](08_Implementation_Change_Log.md): actual implementation and navigation corrections.
- [Remaining dependencies](11_Remaining_Blockers_and_Dependencies.md): incomplete runtime and acceptance work.
- [QA report](12_Final_QA_Report.md): measured results and limits.

## Verified contracts consumed

The existing authenticated transport now exposes only fixed GET collection reads for `/api/v1/hobbies/gallery` and `/api/v1/hobbies/map/attractions`. It does not accept an arbitrary URL, owner, module or token override. Responses use the existing session credential, no-store headers, redirect restrictions and read-only authentication recovery. Session changes reject late private responses.

Backend `Develop` sources inspected read-only:

- `src/Andril.API/Extensions/HobbiesGalleryRuntimeExtensions.cs`
- `src/Andril.Hobbies/DTOs/GalleryPhotoDto.cs`
- `src/Andril.API/Extensions/HobbiesMapRuntimeExtensions.cs`
- `src/Andril.Hobbies/Map/Places/MapAttractionDiscoveryItem.cs`
- `src/Andril.API/Extensions/HobbiesCommunityRuntimeExtensions.cs`
- `src/Andril.API/Extensions/HobbiesFlightPointsRuntimeExtensions.cs`
- `contracts/openapi/andril-api.v1.yaml`

The MVC Hobbies controllers carry `[NonController]`; their older verbs and synthetic identity fallback are not used as production contracts. Gallery metadata has no media URL, so the client never constructs a public storage URL. Map discovery has no GPS precision, description, reward availability or community-photo payload, so those values are not fabricated.

## Mapbox check

Mapbox is the confirmed provider. The Android implementation now creates a native `MapWidget`, adds geographic attraction markers, handles marker selection, and distinguishes tile-load completion from configuration. Missing/invalid/privileged tokens show an unavailable state; a vector drawing is not presented as live Mapbox. No restricted public token was configured in this session, so **live tile and marker runtime acceptance remains unverified**. SDK/version, restrictions, costs and offline policy remain subject to the applicable decisions.

## Validation and evidence

The measured full suite passed **3,319 tests with one pre-existing skip**. The skipped test is `AppConfig and SupabaseBootstrap initialize genuine Supabase SDK with secure storage`. The analyzer reported no issues and `flutter build apk --debug --no-pub` produced the production-entry APK. The dependency lockfile is unchanged. A custom high-confidence secret-pattern scan found no matches; it is not a substitute for the team's organizational scanner.

The isolated Android visual inventory test passed and captured 29 source/default-state screens plus three achievement/AI/Map-configuration snapshots. The unchanged HTML prototype was freshly captured across 74 definitions without browser page errors. The local review package includes 74 paired review sheets and a searchable HTML gallery. Missing exact states are labeled; a default/unavailable source screenshot is not acceptance of a populated prototype state.

The test-only visual harness uses synthetic fixtures and does not change production authorization. The achievement snapshot verifies rendering, not real earning thresholds or server unlocks. Do not deliver an integration-test APK as the production app.

## M5 handover

Keep `Member-3 → Develop` as Draft while runtime integrations, pending decisions, all-state visual acceptance or required CI are incomplete. This work does not authorize merging, enabling auto-merge or entering a merge queue. Only M5 performs the merge. Later Develop changes must be reviewed without automatically merging or rebasing them into Member-3.

## Post-PR359 continuation

The earlier counts and blockers above describe the PR359 handover. Current incremental implementation, native evidence, remaining owners/configuration, QA and publication are consolidated in [M3_POST_PR359_REMAINING_WORK_REPORT.md](M3_POST_PR359_REMAINING_WORK_REPORT.md). The existing matrix is updated only for current canonical requirements and changed Gallery states; previous audit observations and screenshots are retained. Full authenticated BRD acceptance remains incomplete.
