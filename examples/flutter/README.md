# HOPE native Flutter example

Native iOS and Android example. See [Flutter API](../../docs/flutter-api.md).

1. Extract the licensed SDK archive outside this public repository.
2. Run `python3 tool/configure.py /path/to/extracted/HopeMetahumanFlutter-vVERSION`.
3. Run `flutter pub get` using Flutter 3.50.1.
4. Start on a device:

```sh
flutter run \
  --dart-define=HOPE_BASE_URL=https://your-hope-service.example \
  --dart-define=HOPE_TOKEN_URL=https://your-backend.example/hope-token \
  --dart-define=HOPE_METAHUMAN_ID=your-metahuman-id
```

For Premium add `--dart-define=HOPE_PREMIUM=true`. For Standard 3D supply
`--dart-define=HOPE_MODEL_PATH=...` using a licensed GLB path supported by Thermion.
Without a model, Standard still demonstrates native voice/text interaction.
No models or credentials are included. The token endpoint must authenticate your
app's user; adapt its request headers to your application's authentication.
The existing `../token-server` illustrates backend token exchange.

The example displays recording disclosure before start, offers allowed opt-out,
handles streamed text and voice, registers a sample tool, and suspends/restores listening on background/resume.
The tool executes only if the platform workflow delegates `device_time`.
The History screen lists saved conversations, resumes a selection and confirms deletion.

`vendor/`, dependency overrides, and local dependency lockfiles are ignored so
licensed source and machine-specific paths cannot accidentally enter this repo.
Use `flutter analyze` and `flutter test` after configuring the licensed packages.
See the archive’s validation record and device acceptance matrix when qualifying your app.
