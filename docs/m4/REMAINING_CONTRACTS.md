# Verified gift integration — P0 continuation

Baseline: frontend Develop c0dda48; backend Develop 206a7c257f82d9eba1d253c819c3f15881b3ece8. PR #350 remains unchanged at db0cbf8.

Implemented a real authenticated catalogue client, Phase04 gift settlement client, and guarded picker reachable only from verified private Social conversation. Existing approved GiftPickerSheet/artwork and wallet navigation are reused. Balance and prices come from server responses; there is no local balance deduction, mock receipt, production preview binding, automatic mutation retry or recipient coin credit. Server-side lifecycle/module/profile/match/block/financial authority is retained. Group screens have no gift or call controls added.

Exact backend source:
- src/Andril.API/Extensions/ControlledQaCombinedHostExtensions.cs: GET /api/v1/economy/gifts/catalog.
- src/Andril.Economy/VirtualGifts/VirtualGift.cs: giftId, name, description, coinCost, category, iconKey, isActive.
- src/Andril.API/Extensions/Phase04FinancialApi.cs: POST /api/v1/economy/modules/{module}/gifts; request {recipientProfile:UUID, requestKey:UUID, product:string}; amount is omitted so the authority resolves price. Response {id:UUID,module:string,kind:"Gift",coins:integer,acceptedAt:UTC timestamp}.
- src/Andril.API/Authorization/Economy/LiveFinancialAuthority.cs resolves catalogue price and current financial/recipient permission.

## Remaining classification

| Requirement | Classification | Evidence / remaining gate |
| --- | --- | --- |
| Earlier #350 corrections | Fully implemented in existing draft | No changes to #350. |
| Gift catalogue, wallet read and settlement binding | Frontend correction implemented in this PR | Real native HTTP client; exact server response validation; scoped entry, confirmation, insufficient current balance, loading/error/denied states and duplicate prevention. |
| Gift artwork/product mapping | Backend contract missing | Actual catalogue has gift_spark, gift_coffee, gift_flower, gift_star, gift_trophy, gift_diamond. Approved frontend IDs are LRN-Gxx/HOB-Gxx/SOC-Gxx. No correspondence is assumed. Unmapped catalogue fails closed, while showing a verified balance and Buy Coins navigation. |
| Gift transaction acceptance | Hosted authentication required | Disposable authenticated accounts, configured financial authority and reconciliation evidence needed. |
| Calls — source signaling and token operations | Frontend correction required; independent call PR | Initiation, get, versioned actions and token response are defined in CommunicationChatRuntimeExtensions.cs. These are not reported missing merely because OpenAPI omits detailed schemas. |
| Calls — actual LiveKit media | Provider configuration required; native device verification required | Real endpoint/credentials/webhook deployment and two-device microphone/camera/reconnect/revocation acceptance needed. |
| Incoming call delivery | Backend contract missing | No canonical incoming-call list/subscription/notification payload and handoff mapping found. GET /communication/calls/{callId} alone cannot discover an incoming call. |
| Live Streaming | Backend contract missing | No approved host/viewer session lifecycle/media/moderation routes in canonical OpenAPI or runtime composition. Existing screens remain guarded. |
| MoodTone | Backend contract missing | ChatMoodTonePolicy rejects every non-null value, including Social, pending approved vocabulary. Preserve Social-only UI and null transport. |
| Chat attachments | Backend contract missing | Private profile/gallery uploads exist; none defines an authorized chat attachment message projection or recipient read association. |
| All hosted/native acceptance | Hosted authentication required; native device verification required | No real financial transaction/media acceptance is claimed from contract/widget tests or CI. |

## Exact contract requests

### Gifts — M2 financial catalogue, M4 artwork mapping, M5 Social authorization, M6 acceptance

Related operations: GET /api/v1/economy/gifts/catalog, POST /api/v1/economy/modules/{module}/gifts, GET /api/v1/economy/wallet and /wallet/history. Required mapping: stable approved UI gift ID and iconKey/product ID correspondence per module, server coinCost, catalogue/version semantics, and supported current product eligibility. Also specify requestKey-to-canonical-settlement reconciliation (lookup or an unambiguous current-history projection). Current receipt omits requestKey and product; 409 covers both insufficient balance and idempotency conflict. Do not classify every 409 as insufficient balance. Affected screen/source: VerifiedGiftPicker, verified_gift_picker.dart; approved gift_catalogs.dart and gift_picker_sheet.dart remain authoritative for artwork. Acceptance: exact asset/product correspondence, no client prices, stale price, revoked match/block/profile/session, self/cross-module recipients, duplicate click, timeout after commit, same-content replay, conflicting replay, insufficient balance and no recipient spendable coin credit. Unconfirmed writes block further sends in the sheet and navigate to the existing wallet for investigation.

### Incoming calls — M4 backend delivery, M2 session/device, M5 authorization, M6 native acceptance

Related GET /api/v1/communication/calls/{callId} and action/token routes exist. Required operation: authorized discovery/delivery of an incoming call. Request must derive caller identity from authenticated session and current module, not client ownership claims. Response/event requires scoped callId, conversationId, audio/video type, server status/version, caller-safe module identity projection and expiry; specify redelivery/revocation and offline/missed delivery. Affected incoming_audio_call_screen.dart, video_call_lobby_screens.dart and the verified call route. Acceptance: exact callee, changed session/profile, blocked/unmatched caller, duplicate/stale events, expiry, busy/missed semantics, notification privacy and two-device delivery. No endpoint name is invented.

### Streaming — M4 backend/provider, M2 entitlements, M5 eligibility, M6 security

Existing related operation: call participant token issuance is one-to-one calling, not a streaming contract. Required operations: create/read/start/end host session, authorized viewer join/leave and scoped interaction/moderation actions. Define server session IDs, actor role/eligibility, version/state, participant media grants, expiry, revocation and moderation outcomes. Affected live_stream_route_factory.dart, live_streaming_screens.dart and live_streaming_screen.dart. Acceptance: unauthorized host/viewer, ended/expired session, reconnection, membership/age/block revocation, permission denial, moderation and no inferred Premium benefits or capacity limits.

### MoodTone — M4 vocabulary/payload, M5 Social privacy, M6 tests

Existing related POST /api/v1/communication/chat/conversations/{conversationId}/messages currently requires null MoodTone. Required contract: approved Social vocabulary, selection/reset/unknown-version rules, request moodTone encoding and authorized history projection. Affected mood_tone_selector.dart, HttpDevelopmentChatTransport and verified Social text projection. Backend ChatMoodTonePolicy currently rejects non-null values. Acceptance: Learning/Hobbies rejection, Social explicit selection only, no inference, revoked match/session/profile, approved vocabulary versions and safe unknown values.

### Attachments — M4 chat contract, M2 private media, M5 recipient scope, M6 negative acceptance

Existing related endpoints are private profile photo uploads/status/content and Hobbies Gallery media. Required operations: private chat attachment upload/status/association, submission referencing the server attachment ID and authorized recipient content read/revocation. Define byte/MIME/size/scan status, idempotency key, owner/module/conversation binding, expiry/deletion and canonical message payload; no public URLs or actor/account authority from the client. Affected andril_chat_screen.dart, group_chat_screens.dart, verified_social_text_chat_screen.dart, verified_group_text_chat_screen.dart and chat transport/message models. Acceptance: foreign module/conversation, non-member/unmatch/block, expired session, private download, failed/abandoned upload, duplicate/uncertain submission, content validation and revoked access.
