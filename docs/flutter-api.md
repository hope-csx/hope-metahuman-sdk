# HOPE Flutter SDK

Native iOS and Android integration for Standard 3D, Premium and Ultra Premium
Metahumans. Dart handles the HOPE protocol, Swift/Kotlin handle Standard audio,
Thermion/Filament renders Standard GLBs, and LiveKit handles Premium media.
The SDK does not use a WebView. Both Premium tiers use the same client API.

## Install

Obtain `HopeMetahumanFlutter-v1.0.0.zip` and its `.sha256` file through your
licensed release channel. Verify the checksum before extracting the archive:

```sh
sha256sum -c HopeMetahumanFlutter-v1.0.0.zip.sha256
unzip HopeMetahumanFlutter-v1.0.0.zip
# macOS: use shasum -a 256 -c in place of sha256sum -c.
```

Use Flutter **3.50.1 / Dart 3.14.0**, iOS **16+**, or Android **API 24+**.
Keep the four archive package directories together; add only the packages needed
by your application. Standard apps do not need LiveKit or WebRTC.

```yaml
dependencies:
  hope_metahuman:
    path: ../HopeMetahumanFlutter-v1.0.0/packages/sdk-flutter
  hope_metahuman_native:
    path: ../HopeMetahumanFlutter-v1.0.0/packages/sdk-flutter-native
  # Standard GLB rendering:
  hope_metahuman_avatar:
    path: ../HopeMetahumanFlutter-v1.0.0/packages/sdk-flutter-avatar
  # Premium / Ultra Premium video; omit for a Standard-only app:
  hope_metahuman_live:
    path: ../HopeMetahumanFlutter-v1.0.0/packages/sdk-flutter-live
```

Run `flutter pub get`. The archive includes package READMEs, generated Dart API
reference in `api/`, dependency locks/notices in `third-party/`, and a native
installation-test generator in `tool/`. Commit your application's own lockfile.

Standard iOS simulator builds require Apple Silicon (arm64), matching the
pinned Filament binaries. Set `ARCHS[sdk=iphonesimulator*] = arm64` in the app’s
Xcode build settings. This does not restrict supported iPhones/iPads. The
Standard and combined examples include this setting.

On iOS, set the deployment target to 16 and add `NSMicrophoneUsageDescription`
to `Runner/Info.plist`. Both Swift Package Manager and CocoaPods integration are
provided. On Android, set `minSdk = 24`; the audio plugin contributes internet,
microphone and audio-settings permissions. Runtime microphone permission is
requested when listening starts. Use HTTPS/WSS endpoints on devices.

**Standard on Android:** copy `tool/hope-android.gradle` from the archive into
`android/`, then add `apply(from = rootProject.file("hope-android.gradle"))` to
`android/build.gradle.kts` (Groovy: `apply from: 'hope-android.gradle'`). This
scoped compatibility setting builds Thermion 0.8.0 against Android SDK 36 as
required by its resolved AndroidX dependencies. Install Android SDK 36 and the
NDK requested by your Flutter template. The examples already include this step.

The implementation is commercially licensed source, distributed privately.
There is no public pub.dev package. This repository's MIT license covers only
its documentation, examples and tooling. Avatar models are separately licensed.

## Runnable examples

| Example                                  | Dependencies and behavior                      |
| ---------------------------------------- | ---------------------------------------------- |
| [Standard](../examples/flutter-standard) | Native voice, text and GLB viewport; no WebRTC |
| [Premium](../examples/flutter-premium)   | LiveKit capture/video; no Filament dependency  |
| [Combined](../examples/flutter)          | Select Standard or Premium with a build define |

Each demonstrates recording consent, streamed transcript, microphone control,
barge-in, a client tool, error recovery, history listing/resume and confirmed
deletion. Configure the licensed archive before running `flutter pub get`.

## Authentication

```dart
final client = HopeClient(
  'https://your-hope-service.example',
  TokenEndpointProvider(Uri.parse('https://your-backend.example/hope-token')),
);
```

Your backend authenticates the app user and returns `{ "token": "…", "expiresIn":
600 }` or OAuth `access_token`/`expires_in`. Supply the app's own session headers
through the provider's `headers` parameter, or implement `TokenProvider` when
those headers must change dynamically. Never bundle a machine API key.
[The token-server example](../examples/token-server) illustrates the exchange.
Mint user-bound tokens for user history, with the applicable
`conversations.manage` scope; the service enforces access.

`CachingTokenProvider` coalesces concurrent refreshes and refreshes thirty seconds
early. Service 401 invalidates the cache. Failed operations are reported without
automatically replaying turns or tools. `StaticTokenProvider` is useful for tests.
Native WebSockets send Authorization headers by default; query-token mode is
available explicitly via `WebSocketAuthMode.query`.

For an application using HOPE session cookies:

```dart
final client = HopeClient(
  'https://your-hope-service.example', null,
  authenticationMode: AuthenticationMode.cookie,
  webSocketAuthMode: WebSocketAuthMode.cookie,
  organizationId: organizationId,
  cookieProvider: () async => authenticatedCookieHeader,
);
```

The host owns cookie acquisition/storage. Organization-scoped history requires
`organizationId`. Cookies are passed explicitly; this is not a browser cookie jar.

## Consent, controller and Standard UI

Create the controller once in your widget's `initState`, after Flutter binding
initialization. Creating it does not start capture or conversation recording:

```dart
final controller = HopeMetahumanController(
  client: client,
  metahumanId: metahumanId,
  createSession: (choice) {
    final audio = NativeHopeAudio();
    return MetahumanSession(
      client: client,
      metahumanId: metahumanId,
      sessionId: uniqueConversationKey,
      history: choice.name,
      player: audio,
      microphone: audio.microphone,
      language: 'en-US',
      tools: {
        'device_time': (_) async => {
          'time': DateTime.now().toUtc().toIso8601String(),
        },
      },
    );
  },
);
```

`HopeMetahumanView` loads policy and gates session creation behind an explicit
start action. It displays the disclosure and offers opt-out only when permitted:

```dart
HopeMetahumanView(
  controller: controller,
  builder: (context, session) => MetahumanAvatarView(
    assetPath: 'assets/customer-avatar.glb',
    session: session,
    onError: showError,
  ),
)
```

Register bundled GLBs in your app's `flutter.assets`. Models need named,
ARKit-compatible morph targets; the renderer caches aliases across all meshes,
interpolates speech poses, releases smoothly after interruption, and adds idle
blink/gaze. Per-shape `scales` adjust a particular rig. `onReady` reports its normalized
morph-target names after loading; `onError` reports asset/rig failures. The view
centers the model and supplies default lighting. `framing` defaults to
`AvatarFraming.bust`; select `head` or `full` for other layouts. Customize
`cameraFov` (28 degrees by default), `cameraPosition`, `cameraTarget`, `background`
and `idleAnimation` as needed. Vector overrides use the centered coordinate space
after the model's longest dimension is scaled to two units. Changing camera
options reloads the viewport. Skinned clothing remains visible during close
framing. No model is bundled.

Use `controller.transcript`, `interim`, `recording`, `busy` and `error` to build
custom chrome. Render `ConversationRecordingBadge` using the current recording
state. Metadata is authoritative; a history choice alone is not proof of storage.
The controller observes app pause/resume, stopping media and restoring listening
only when it was previously active. Native route/interruption events also suspend
and restore Standard capture. Interrupted turns are never replayed. Lifecycle/renderer teardown drains STT
without submitting a new turn; a user-requested `stopListening()` retains the
final utterance. Pass `submitFinalUtterance: false` to suppress it explicitly.

With custom UI, `loadPolicy()` must complete before `start()`; disclose its result
and collect consent before calling start. `historyOptOut` is fixed while active.
Policy fetch errors block startup; only a legacy policy 404 means history is off.
`ConversationRecordingNotice` is available for your own consent screen.

Await `controller.close()` during explicit navigation/end flows, then call
`controller.dispose()` when disposing its widget. Close owns session teardown;
do not independently dispose resources that it is still using.

## Session and protocol APIs

`MetahumanSession` works independently of widgets. Fetch/disclose policy before
creating a session with the user's fixed `history` choice. Call `audio.bind(session)`
for Standard route/interruption handling when not using the controller.

| Operation                     | Behavior                                                    |
| ----------------------------- | ----------------------------------------------------------- |
| `greet()`                     | Selects one configured opening greeting                     |
| `send(text)`                  | Cancels any previous turn, streams a replacement            |
| `startListening()`            | Starts 16 kHz mono STT; final utterances trigger turns      |
| `stopListening()`             | Stops capture and drains final STT for up to two seconds    |
| `interrupt()`                 | Cancels the run, tools' pending replies and queued playback |
| `suspend()` / `resumeMedia()` | Serializes lifecycle changes without replaying speech       |
| `currentPose()`               | Samples speech animation against consumed audio time        |
| `dispose()`                   | Closes streams and all owned media resources                |

Configure `userName`, `metahumanName`, `language`, `archetypeId`, `scenarioFields`,
`openingGreetings`, `voice`, `features`, `endUserRef`, `interruptOnSpeech`, and
`releaseDuration` in the session constructor. Update `tools` between turns;
each run snapshots its handlers. A scenario's `stated_value` is sent to the agent;
keep deceptive ground truth in your own systems.

`session.messages` exposes typed `AgentEvent` subclasses, including
`AgentMetaEvent`, `ReplyTokenEvent`, `ToolCallEvent`, `BlendshapesEvent`,
`AgentSignalEvent`, `AgentDoneEvent` and `AgentErrorEvent`. Immutable models retain
map access for additive wire fields. `session.events` additionally contains raw
PCM, state, transcript/utterance and history events; attach `onError` handlers.
`SttClient.events` exposes typed STT messages. Unknown event names remain readable;
malformed known messages fail with a protocol error.

`AgentStreamRun` provides lower-level `start`, `events`, `messages`, `done` and
`cancel`. `AgentRunOptions` also supports ad-hoc voice runs, system time and
machine-authorized draft workflow tests. Limits are checked before connection:
4,000 query characters, 128 session-key characters, 50 scenario fields, 32 tools
and a 32 KiB UTF-8 run envelope. Tools select protocol 2. Handlers receive JSON
arguments and return JSON-serializable results; timeouts/failures return a generic
error. Cancellation fences late replies but cannot undo host side effects.

## Premium and Ultra Premium

Create a session with `LiveKitMicrophoneCapture()` and no local PCM player. Use
controller `onStart` and `onEnd` hooks as shown in the Premium example, or manage
the coordinator directly after consent:

```dart
final session = MetahumanSession(
  client: client, metahumanId: metahumanId, sessionId: conversationKey,
  history: historyChoice.name,
  microphone: LiveKitMicrophoneCapture(),
);
final coordinator = LiveAvatarCoordinator(
  session: session, client: LiveAvatarSessionClient(client),
);
await coordinator.start();
// Render LiveAvatarVideoView(coordinator: coordinator).
```

LiveKit owns capture and remote playout. Its local capture renderer supplies
16 kHz mono PCM to HOPE STT; the microphone track is never published to the room.
The viewer subscribes only to the avatar identity supplied by the lease. Startup
waits for capture and media readiness, requests a deferred greeting, routes the
conversation to the renderer, and renews the lease before expiry.

Observe `state` and `error` on the coordinator. `reconnecting` temporarily hides
video; `ended` or `failed` requires explicit recovery. `resume()` preserves the
conversation and does not repeat the greeting. HTTP 409 indicates a non-Premium
Metahuman; 503 indicates unavailable renderer capacity. Binary local-audio
fallback is surfaced as an error: choose an explicit host recovery experience.

Await `coordinator.close()` before disposing its session, then dispose the
coordinator notifier. Never run the Standard native audio engine alongside
LiveKit's audio engine for the same conversation.

## History

```dart
final past = await session.conversations.list(metahumanId: metahumanId, take: 20);
final ConversationDetail detail = await session.conversations.get(past.first.id);
await session.stopListening();
await session.resume(detail.id);
// Resume listening explicitly when desired; no greeting is repeated.
await session.conversations.delete(detail.id);
```

`ConversationSummary` and `ConversationDetail` expose IDs, timestamps, recording
state and typed `ConversationMessage` entries. Resume verifies the Metahuman,
replaces the conversation key and emits `history_loaded`. The controller's
`resumeHistory()` updates its transcript and preserves listening preference.
List/get/delete use service authorization, never client-side identity checks alone.
Present confirmation before deletion, as in the examples.

## Extensions and diagnostics

Inject `HttpTransport`, `SocketConnector` or `LiveAvatarRoomPort` for deterministic
testing. Implement `SpeechPlayer`, `MicrophoneCapture` or `MorphTargetPort` for a
custom engine. STT input must be signed PCM16 little endian, 16 kHz, mono. Standard
playback accepts PCM16, Float32, A-law and mu-law, preserving split sample/frame
boundaries. Its bounded queue rejects overload; silent underruns do not advance
the speech clock. One Standard native device can be owned at a time.

Use host graphics acceleration for Android emulator GLB tests. The legacy
SwiftShader GLES mode advertises insufficient vertex uniforms for the pinned
Filament glTF shaders; use a compatible GPU backend when testing Standard 3D.

Use the pinned Flutter installation's bundled Dart, and run `flutter doctor -v`
for native build problems. A token-endpoint 401 requires restoring the app's own
login. Stream/transport errors require an explicit retry; neither user turns nor
tools are automatically replayed. Do not log tokens, cookie headers or room leases.

The archive's `VALIDATION.md` records executed checks and the device acceptance
matrix. Automated protocol, Android/iOS build, rendered-frame readback and native media
integration gates run before private tagged releases. Device routing, acoustic echo and visual
lip-sync must also be checked with the target hardware and licensed avatar assets;
emulator playback tests cannot establish those properties.
