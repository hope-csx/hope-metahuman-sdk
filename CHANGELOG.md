# Changelog

Notable changes to this repository — the examples, documentation, and tooling.

Changes to the SDK bundle itself are published with its releases; this file
tracks the material that lives here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

While the version is below 1.0.0, minor releases may contain breaking changes.
Each one will say so here.

## [Unreleased]

### Added

- **Documented the three Metahuman tiers.** A Metahuman is now Standard 3D,
  Premium, or Ultra Premium. Standard 3D renders on the client from a GLB, as
  before; Premium and Ultra Premium are both live video from the service and are
  **indistinguishable to every SDK on every platform** — same session start,
  media subscription, barge-in, lease renewal, and teardown.
- `avatarTier` (`STANDARD_3D` | `PREMIUM` | `ULTRA_PREMIUM`) on the Metahuman
  resource, for applications that want to label the tier in their own UI.
- Custom Premium avatars, built from an uploaded portrait. Creating one is
  tenant administration and has no client-side API; once built, a custom avatar
  is selected on a Metahuman exactly like a stock one and changes nothing in
  your integration. See [docs/premium-avatars.md](./docs/premium-avatars.md).
- Documented tenant-specific avatar access. A tenant may expose only a subset
  of the three tiers; applications should treat a rejected interaction as a
  configuration issue rather than selecting a different commercial tier.

### Changed

- Fixed native iOS Premium and Ultra Premium audio by routing microphone capture
  through LiveKit's duplex `AVAudioEngine` and suppressing the competing core
  PCM player with `MetahumanSessionOptions.useLiveAvatarAudio()`.
- Pinned the native live-avatar package to LiveKit Swift SDK `2.16.0`, replaced
  async-context lock calls for Swift 6 compatibility, and migrated Bluetooth
  voice routing from deprecated `allowBluetooth` to `allowBluetoothHFP`.
- Documented the required native startup order: configure live-avatar audio,
  create the session, start listening, then start the coordinator/greeting.

- **The tier previously called simply "Premium" is now "Ultra Premium".** This is
  a rename in the product vocabulary, not a change to any wire contract, and
  **no application needs to be updated**. `avatarProvider` and the interaction
  config's `appearance.kind` still report `PREMIUM` for every live-video
  Metahuman: they describe how to render, not what the tenant is billed for, so
  existing branches on them remain correct. Tenants already rendering Premium
  Metahumans are on Ultra Premium and see no change.
- A `503` from `POST /live-avatar-sessions` is now scoped to the Metahuman's
  tier — a deployment can be configured or have capacity for one premium tier
  and not the other — so treat the poster-and-local-audio fallback as
  per-Metahuman rather than disabling live rendering for the whole deployment.
- Synchronized the public guides and examples through SDK `v0.1.19`: expected
  `RunCancelledError` handling, committed-utterance barge-in with acknowledged
  Premium playback cancellation, deadlock-free room/media startup, natural
  speaking completion, stale media-track protection, and renewable Premium
  Avatar leases.
- Corrected public API CORS guidance. HOPE accepts requests from every browser
  origin when they carry valid credentials; an application's own cross-origin
  token endpoint still controls its CORS policy.
- Clarified that client-tool results are passed through unchanged rather than
  unwrapped from shapes such as `{ ok, result }`.
- Exact-version and SRI examples now pin immutable SDK `v0.1.19`.

- Configured Metahumans now choose and speak one random greeting when a session
  starts. The web element and React Native wrapper handle this automatically;
  direct integrations call `MetahumanSession.greet()` after mounting their
  renderer. Greeting transcript text is not emitted until speech begins.
- Removed the client-only `greeting` attribute/React Native prop. Greetings are
  tenant configuration and must travel through the synchronized speech turn.

- **The SDK is distributed from the CDN only.** The `@hope-metahuman/*` npm
  packages are retired, and the documentation no longer describes installing
  them. The standalone bundle now exports the whole client API — `MetahumanSession`,
  `AgentStreamClient`, the token providers, the error classes and the Three.js
  renderer are all importable from the same URL that defines `<hope-metahuman>`,
  and the Premium Avatar renderer loads on demand through `loadLiveAvatar()`.
  Two consequences are worth reading before upgrading: the bundle carries no
  TypeScript declarations, so a URL import types as `any`; and it is browser-only,
  so there is no longer a way to run the protocol client under Node. Minting a
  machine token needs one HTTPS call and no SDK — see
  [`examples/token-server`](examples/token-server).
- A configured Metahuman is addressed by `metahuman-id` alone. `voice-id` /
  `voiceId` is only for an ad-hoc session that is not a tenant Metahuman.
  React Native `HopeMetahumanView` no longer requires `voiceId`.

### Added

- Documented native Swift SDK v0.1.0 for iOS and macOS in
  [docs/swift-api.md](./docs/swift-api.md): the `HopeMetahuman` package
  (session, protocol clients, token providers, native audio, SceneKit
  rendering, SwiftUI embed view) and the `HopeMetahumanLive` package for
  Premium live avatars over LiveKit. It speaks the same wire protocol as the
  browser SDK and is delivered as a checksum-verified commercial source
  archive, separately versioned from the browser bundle.
- Added a worked native iOS example under
  [examples/ios-swift](./examples/ios-swift/): a single-file SwiftUI app using
  `HopeMetahumanView` plus controller-driven custom chrome.

- **Tool calling documentation for the session and the element.** Handlers are no
  longer an `AgentStreamClient`-only option: `MetahumanSession` takes a `tools`
  map and forwards it to every turn, and `<hope-metahuman>` exposes a `tools`
  property alongside `tokenProvider` and `scenarioFields`. Both surface the
  accepted-tools list the service returns — as the `toolsAccepted` event and the
  `hope-tools-accepted` event respectively — so an application can fail closed
  when a binding it depends on has been renamed or deactivated, and both report
  each finished call (`tool` / `hope-tool`) for driving a saving indicator. See
  [`docs/embed-element.md`](docs/embed-element.md#tool-calling) and
  [`docs/javascript-api.md`](docs/javascript-api.md#tool-calling).
- **`examples/react-native`** — an Expo application and reusable typed
  `HopeMetahumanView` supporting Standard GLB and Premium live-video
  Metahumans, native token retrieval, event forwarding, imperative controls,
  and explicit Premium lease renewal.
- **Premium Avatar documentation** covering live-session creation, WebRTC
  rendering, audio routing, fallback, and billable-session teardown.

- **`examples/static-chat`** — a working static site with no build step and no
  backend: settings panel, event log, and a full conversation loop.
- **Documentation** for the whole SDK surface:
  - [`docs/embed-element.md`](docs/embed-element.md) — the `<hope-metahuman>`
    element's attributes, properties, events, and theming
  - [`docs/javascript-api.md`](docs/javascript-api.md) — the protocol client:
    sessions, token providers, the STT and agent-stream clients, audio, and
    errors
  - [`docs/three-renderer.md`](docs/three-renderer.md) — avatar rendering and
    the renderer API
  - [`docs/avatars.md`](docs/avatars.md) — ARKit model requirements, and where
    to get a model
  - [`docs/self-hosting.md`](docs/self-hosting.md) — obtaining the SDK, version
    pinning, subresource integrity, air-gapped self-hosting, and CSP
- **`pnpm vendor`** — downloads the SDK bundle for self-hosting and verifies it
  against its published SRI hash.
- **`pnpm smoke`** — drives the example in a real browser, covering the parts no
  Node test can reach.

### Notes

- The static example now switches between Standard and Premium Metahumans and
  exposes Metahuman ID, poster, fallback-video, and live-avatar state settings.

This repository contains **no SDK source code**. The SDK is proprietary and
commercially licensed; it is built from a private repository and delivered as a
minified, obfuscated bundle from `cdn.svc.hopemtp.app`. See
[NOTICE.md](NOTICE.md).

No 3D avatar models are distributed here. Bring your own ARKit-compatible GLB,
or load a platform-hosted model with your entitlement.

[Unreleased]: https://github.com/cornerstonex/hope-metahuman-sdk/commits/main

## Flutter SDK 1.0.0 — 2026-12-02

- Published native Flutter integration documentation and combined, Standard and
  Premium mobile examples with consent, transcripts, voice/text, tools and history.
- Added licensed-archive configuration tooling and public example integrity checks.
- Added [Flutter 1.0.0 release notes](docs/flutter-release-notes.md), including
  automated validation results and the post-release tester handoff.
- Commercial SDK source is delivered separately through the licensed release channel.
