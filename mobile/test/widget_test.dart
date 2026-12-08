import 'package:flutter_test/flutter_test.dart';
import 'package:open_sipil_mobile/main.dart';

void main() {
  testWidgets('OpenSipilMobileApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const OpenSipilMobileApp());
    expect(find.text('Open Sipil'), findsOneWidget);
  });
}
