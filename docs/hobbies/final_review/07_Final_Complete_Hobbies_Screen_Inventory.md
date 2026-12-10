# M3 Hobbies functional acceptance matrix

This inventory lists the 32 native Hobbies screen sources recorded in the [accepted mapping](post_pr363/M3_FINAL_SCREEN_MAPPING.csv). The mapping retains the 74 prototype definitions. Route entries below record source wiring. Controls list the scope of representative automated fixtures. Exhaustive control-by-control and live persistence acceptance remain open. The physical column applies to the current configured-build acceptance pass.

| Screen | Navigation | Controls and automated evidence | API integration | Persistence | Physical Android | Remaining owner dependency |
| --- | --- | --- | --- | --- | --- | --- |
| Welcome | `/hobbies/welcome` | Continue and denied entry, onboarding and router fixtures | Shared account admission | Server-owned | Blocked | M2 configured build and test admission |
| Module inactive | `/hobbies/inactive` | Unavailable and recovery states, inventory and router fixtures | Shared module gate | Server-owned | Blocked | M2 test admission |
| Hobbies Home | `/hobbies/home` | Carousel, tabs, quick actions, empty and error, Home and router fixtures | Profile-scoped reads | Read only | Blocked | M2 configured build |
| Hobbies Profile | `/hobbies/profile` | Tab navigation, rendering, loading and failure, profile fixtures | Profile binding | Shared profile authority | Blocked | M2 configured build and synthetic profile |
| Preferences | `/hobbies/preferences` | Edit, save, retry and retained draft, preferences fixtures | Bound preferences | Synthetic save readback | Blocked | M2 populated round trip |
| People Discovery | `/hobbies/people` | Search, filter apply and clear, discovery fixtures | Scoped discovery | Read only | Blocked | M2 populated discovery fixture |
| Recommendation preferences | `/hobbies/recommendations/preferences` | Privacy handoff, back and disabled unsupported inputs, readiness fixtures | Shared privacy handoff | Shared settings authority | Blocked | M2 privacy handoff |
| Visitor profile | `/hobbies/people/:memberId` | Private-field guards and connection action, visitor fixtures | Scoped visitor and connection data | Server connection authority | Blocked | M2 two synthetic accounts |
| Connections | `/hobbies/connections` | Tabs, states and request controls, screen and HTTP fixtures | Scoped connection actions | Synthetic mutation contracts | Blocked | M2 two synthetic accounts and readback |
| Gallery | `/hobbies/gallery` | Loading, empty, error, preview, upload retry and deletion, Gallery widget and HTTP fixtures | Scoped private list, upload, grant and delete | Synthetic reads and writes | Blocked | M2/M6 media environment and fixtures |
| Gallery camera | Gallery child route | Denial, retry and fresh JPEG, device fixture source | Delegates upload to Gallery | Local capture then Gallery upload | Not run this pass | M2 configured APK and camera permission |
| Gallery lightbox | Gallery child route | Open, dismiss, grant expiry and deletion, Gallery fixtures | Scoped private media grant | Delete through owner Gallery | Blocked | M2/M6 private media readback |
| Map browse | `/hobbies/map` | Loading, empty, retry, denial and place routing, Map fixtures | Scoped attraction discovery | Read only | Blocked | M2 approved Mapbox token and configured build |
| Map place details | `/hobbies/map/places/:placeId` | Invalid place and camera handoff, router fixtures | Discovered attraction; approved photos in fixture | Read only | Blocked | M2/M6 approved-photo delivery |
| Map camera | `/hobbies/map/places/:placeId/camera` | GPS and camera guards, retry, fresh capture and expiry, Map regressions | Trusted capture production provider pending | Local fixture capture | Blocked | M2/M6 verifier and private media handoff |
| Map contribution | `/hobbies/map/places/:placeId/contribution` | Caption validation, retry, duplicate submit and pending Retake guard, Map regressions | Submission guarded without trusted adapter | Synthetic acceptance only | Blocked | M2/M6 trusted capture and authorized private photo reference |
| Map under review | Contextual contribution state | Pending copy and reward guard, Map screen fixtures | Known-contribution status contract | Read only | Blocked | M2/M6 live submission and moderation evidence |
| My Map submissions | `/hobbies/map/submissions` | Unavailable, empty and review-state fixtures | Owner list binding pending | Read only | Blocked | M2/M6 owner-list contract |
| Flight Points overview | `/hobbies/flight-points` | Loading, balance, ledger navigation and denial, route and HTTP fixtures | Owner balance and recent ledger | Server read only | Blocked | M2 configured build; M5 reward decisions |
| Flight Points history | `/hobbies/flight-points/history` | Filters, ledger details, same-offset Retry and denial, route fixtures | Owner ledger pagination | Server read only | Blocked | M2 live owner ledger fixture |
| Clubs discovery | `/hobbies/clubs` | Search, filters, empty and detail navigation, Clubs fixtures | Scoped Shared Groups discovery | Read only | Blocked | M2 configured build and populated Clubs |
| Club details | `/hobbies/clubs/:clubId` | Membership, role and capacity states, Clubs fixtures | Scoped detail and eligible membership actions | Synthetic membership responses | Blocked | M2/M5 role fixtures and membership readback |
| Club create | `/hobbies/clubs/create` | Input, capacity and submission guards, create fixtures | Approved create adapter required | Synthetic submission only | Blocked | M5 production create authority |
| Club management | `/hobbies/clubs/:clubId/manage` | Host role gating and guarded action states, management fixtures | Owner-approved mutations only where bound | Live writes unverified | Blocked | M5 host, quota and lifecycle contracts |
| Club discussions | `/hobbies/clubs/:clubId/discussions` | Membership denial and unavailable states, Club/Chat fixtures | Discussion route guarded | No write binding | Blocked | M5 discussion authority |
| Club reports | `/hobbies/clubs/:clubId/reports` | Reporter or moderator boundary states, Clubs fixtures | Club report source and moderation binding pending | No write binding | Blocked | M5/M6 report source and reviewer authority |
| Diary | `/hobbies/diary` | Private unavailable state and one-entry-per-date policy fixtures | Private diary authority required | Live round trip unverified | Blocked | Shared Diary owner and M2 |
| Notifications | `/hobbies/notifications` | Category filters and notification routes, screen fixtures | Shared module-scoped notification route where bound | Live read-state round trip unverified | Blocked | M2 shared notification test fixture |
| Safety | `/hobbies/safety` | Report input, error and draft recovery, safety fixtures | Scoped report callbacks where bound | Synthetic failure and retry | Blocked | M2/M6 authorized report target and review |
| Shared integrations | `/hobbies/integrations` | Shared destination and unavailable states, readiness fixtures | Shared-owner handoffs | Per receiving service | Blocked | Receiving owners and M2 |
| XP overview | `/hobbies/xp` | Missing and foreign profile denial, XP fixtures | Hobbies XP authority required | Read only | Blocked | Hobbies XP provider and M2 |
| XP history | `/hobbies/xp/history` | Unavailable and signed-delta display, XP fixtures | Hobbies XP history authority required | Read only | Blocked | Hobbies XP history provider and M2 |

## Map moderation owner action

The accepted Backend Team Integration template uses `Hobbies:Map:Moderation:Permission` with `hobbies.map.moderate`. Runtime reads `Hobbies:Map:Moderation:RequiredPermission` and defaults to `hobbies.map.moderation`. The accepted permission registry recognizes `hobbies.map.moderation` with Hobbies module scope. Proposed M6/M2 correction is to align the Team Integration template key and value with the runtime and registry. Verify that a correctly scoped reviewer can reach the guarded route and that a wrong-module or missing-permission reviewer is denied. Exercise the default and explicit canonical setting in a disposable integration environment before owner acceptance. This review does not change authorization policy or deployed grants.
