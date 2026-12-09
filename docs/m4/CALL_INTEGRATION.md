# Verified audio/video calls — source integration and acceptance boundaries

Frontend base synchronized to Develop 95417c5 (including the team-merged #350 and #353); initial implementation started at c0dda48. Verified backend source: Develop 206a7c257f82d9eba1d253c819c3f15881b3ece8, src/Andril.API/Extensions/CommunicationChatRuntimeExtensions.cs. This independent correction does not change PR #350 or the gift PR.

## Implemented frontend correction

Verified private Social chat now opens audio/video call screens through its existing current session/profile/mutual-match authorization callback. No Group Chat gift or call controls are added. Existing preview call screens and approved module palettes/shared visual components are preserved. The new bound screen uses those module components with real HTTP signaling and the official LiveKit Flutter 2.15.0 SDK.

- POST /api/v1/communication/calls: {module,conversationId,callId,calleeProfileId,callType:"audio"|"video"}; exact 201 {callId,conversationId,module,status:"ringing",version} is required. No automatic initiation retry.
- GET /api/v1/communication/calls/{callId}?module=: requires matching call/conversation/type, a known server status, positive nondecreasing version and UTC updatedAtUtc.
- POST /{callId}/accept|reject|cancel|end: exact {module,expectedVersion}; matching call/status and incremented response version required. Roles and participants remain server-authorized.
- POST /{callId}/token?module=: fresh backend participant credential {endpoint,room,identity,token,expiresAtUtc}. Client requires WSS, exact trusted own-profile identity, nonempty room/token and finite future UTC expiry. Credentials remain transient and redact toString. No server management secret is present.
- Token issuance may advance accepted to connecting; the screen reloads the authoritative version before further actions. Signaling snapshots alone never produce connected media UI.
- LiveKit Room.connect and actual microphone/camera publication drive media state and actual local/remote video renderers. Mute/camera controls invoke SDK track operations. SDK reconnecting/disconnected state remains distinct from server call state. There is no fake active timer, generated call success or preview media transport in production.
- Current local module/profile/session/relationship revocation and call scope replacement invalidate pending work and disconnect/dispose tracks. A local authorization signal forwards SignalR chat revocation to open call/gift surfaces; periodic call reads also clear and disconnect an invalid scope rather than silently returning. Polling stops on terminal state, denial and disposal. Accept/decline/cancel/end and media controls remain in a visible safe-area footer. Stop disconnects local media immediately even during a pending status refresh; only the actual versioned server response confirms termination, and late reads cannot revive the call. Participant credential expiry is checked before connection; transport reconnect disconnects old media and fetches fresh application authorization/credentials. LiveKit token lifetime is not treated as an invented maximum call duration.
- Native permission_handler requests microphone and camera (video only) before outgoing initiation or incoming acceptance/media connection. A callee may inspect and decline an authorized incoming call without granting media permissions; denied permission never initiates, accepts, fetches credentials or connects media. Android adds microphone and required audio/network permissions. No recording, screen sharing, streaming, background call service or Premium behavior is added.

SDK evidence: https://pub.dev/packages/livekit_client/versions/2.15.0 and https://github.com/livekit/client-sdk-flutter . Pub metadata requires Dart >=3.10 / Flutter >=3.38 and is compatible with repository Flutter 3.47.5/Dart 3.13.4. Direct dependency is exact-pinned and all 13 newly resolved dependencies are locked. Existing package versions are retained.

## Classification and remaining gates

| Requirement | Classification | Remaining evidence |
| --- | --- | --- |
| Audio/video signaling, versioned actions, actual SDK connection and rendering | Frontend correction implemented | Contract/widget tests plus mandatory exact-head CI; real provider/device acceptance still required. |
| Incoming call screen for an already authorized call ID | Frontend correction implemented | Screen reads actual state and accepts/declines with current version. |
| Incoming discovery, push/background delivery and notification handoff | Backend contract missing | No approved incoming list/event/notification payload exists in canonical API or verified source. GET-by-known-ID is not incoming discovery. |
| LiveKit Cloud endpoint/key/secret/webhook deployment | Provider configuration required | Backend config supplies real provider management credentials and participant grants. None is invented or embedded in Flutter. |
| Authenticated TeamIntegration authorization | Hosted authentication required | Two current trusted module profiles, Social 18+/opt-in/mutual match, standing and provider configuration needed. |
| Audio/video permissions, devices, reconnect and revocation | Native device verification required | Actual two-device acceptance, camera/microphone availability, interruption, foreground/background behavior and cleanup at the provider boundary. |
| Busy/missed timeout policies and offline call delivery | Backend contract missing | Do not invent ring timeout, busy policy or offline notification behavior. Only actual known server statuses are displayed. |

## Exact missing contract handoff

Owner: M4 communication backend/delivery, M2 session/device standing, M5 Social/group authorization and M6 independent security/native acceptance.

Missing operation: current authorized incoming call discovery/subscription/notification delivery and trusted handoff. Related existing operation: GET /api/v1/communication/calls/{callId}, plus accept/reject/cancel/end and token routes. Required request derives subject and current module profile from authenticated backend authority. Required response/event specifies callId, module/conversation/type/status/version, safe caller identity projection, expiry, deduplication, ordering, offline delivery and revocation. Affected sources: verified_call_screen.dart, incoming_audio_call_screen.dart, video_call_lobby_screens.dart, notification_detail_screen.dart and module route factories. No endpoint is invented.

Security: exact callee and module identity, confirmed current session, Social age/opt-in/match/block/unmatch checks, no provider token/private message in push data, current authorization at delivery and before token issuance, no authorization by UUID or caller flags. Acceptance: foreign/nonparticipant IDs, stale or duplicate events, terminal state, busy/missed/expiry policy, revoked account/profile/match/session, rejected permission, provider 503, timeout after initiation, version conflict, network interruption, token expiry, actual two-party media and provider-side participant removal/rejoin.

Native SDK reconnect is not proof of instantaneous provider revocation; local application-session invalidation stops this client's media, while backend/provider cleanup and two-device rejoin behavior require independent acceptance. No hosted call or production-readiness claim is made from deterministic tests or a green APK build.

## Learning and Hobbies private handoff — backend contract missing

The actual POST /api/v1/communication/chat/conversations handler in CommunicationChatRuntimeExtensions.cs rejects module != Social. Learning connections and Hobbies group routes therefore cannot supply an approved private conversation authority. A connection ID or a group conversation ID must not be substituted. No group gift/call controls are introduced.

Missing operation: authorized private conversation resolution/bootstrap for Learning/Hobbies and a trusted module route handoff. Related existing endpoint: POST /api/v1/communication/chat/conversations. Required request: current authenticated module profile plus authorized peerProfileId and a contract-defined conversation identity/resolution strategy; existing Social request contains module, conversationId and peerProfileId. Required response: canonical conversationId, module and participant binding with current relationship/standing authorization; backend must define idempotency and relationship eligibility. Do not infer eligibility or fabricate IDs.

Affected screens/sources: learning_connections_screen.dart, Learning/Hobbies route factories, verified_social_text_chat_screen.dart and verified_call_screen.dart. Owners: M1 Learning and M3 Hobbies handoff, M4 conversation backend, M2 trusted profile/session, M5 relationship policy, M6 acceptance. Security: exact current profile/module, participant and relationship authority, no group-to-private escalation, block/revocation/session expiry checks before every action/token. Acceptance: authorized pair resolves the same canonical conversation; unrelated/self/cross-module/group IDs are rejected; replaced profile/session or revoked relationship cannot open, initiate or join calls.

Backend Develop was rechecked at 1cbff1250b2423ab1faacd3c8e7d04895c527084; its AD15 change does not publish new M4 contracts. Deterministic final privacy regressions: 19 call/chat tests passed; affected merged module/API batch previously passed 401 tests. Analyzer clean. Exact published-head CI is recorded in PR #354.
