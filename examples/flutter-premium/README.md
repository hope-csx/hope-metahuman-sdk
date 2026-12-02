# HOPE Flutter Premium example

See [the Flutter guide](../../docs/flutter-api.md). This app includes only the premium renderer dependency.

```sh
python3 tool/configure.py /path/to/HopeMetahumanFlutter-v1.0.0
flutter pub get
flutter run --dart-define=HOPE_BASE_URL=https://your-service.example --dart-define=HOPE_TOKEN_URL=https://your-backend.example/token --dart-define=HOPE_METAHUMAN_ID=your-id
```
