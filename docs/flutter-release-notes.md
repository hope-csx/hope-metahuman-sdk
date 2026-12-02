# HOPE Metahuman Flutter SDK 1.0.0 release notes

Stable release dated 2026-12-02.

## Included

- Four commercial native Flutter/Dart packages: core protocol/session support,
  Swift/Kotlin audio and Flutter UI, Standard GLB avatars, and Premium/Ultra
  Premium LiveKit media.
- Authentication/token refresh, tools, STT, consent, transcripts, history,
  interruption/recovery, facial animation and configurable portrait framing.
- Generated API reference, dependency notices and inventory, source provenance,
  installation-test generator and SHA-256 checksum.
- Public integration documentation and combined, Standard and Premium examples.

Flutter 3.50.1 / Dart 3.14.0; Android API 24+ and iOS 16+.
Commercial source remains in the private licensed distribution. Public examples
and documentation are MIT licensed; avatar assets are obtained separately.

## Validation notes

Protocol/controller/coordinator tests pass. Android native rendering, PCM and
Standard/Premium microphone integration pass in CI. Android ARM64 and unsigned
iOS device AOT release builds pass; iOS Simulator PCM and Standard microphone
integration pass.

The following iOS runtime failures remain unresolved in hosted simulator tests:

- Standard rendering aborts in Apple's virtual GPU argument encoder with
  `Failed to find buffer argument (0)`.
- Premium LiveKit recording startup fails with
  `AudioProcessingException(applyFailed)` / native audio engine error `-1`.

The release owner reports that the SDK works in their environment and has
authorized this stable release with these hosted simulator results treated as
non-blocking for 1.0.0. The automated checks continue to run and retain their
actual outcomes and diagnostics. This acceptance does not convert failures into
passing test results.

The release owner has assigned physical-device testing to the tester team after
release. The device/live-service matrix in the licensed archive’s `VALIDATION.md` tracks the outstanding
checks and the evidence testers should include with defect reports.
