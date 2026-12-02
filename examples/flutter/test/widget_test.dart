import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hope_flutter_example/main.dart';

void main() {
  testWidgets('Missing configuration is reported', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HopeExample()));
    await tester.pump();
    expect(find.textContaining('Supply HOPE_BASE_URL'), findsOneWidget);
  });
}
