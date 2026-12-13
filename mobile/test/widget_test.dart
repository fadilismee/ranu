import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_sipil_mobile/main.dart';
import 'package:open_sipil_mobile/screens/login_screen.dart';
import 'package:open_sipil_mobile/screens/safe_space_screen.dart';

void main() {
  testWidgets('Ranu login and shell smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const RuangTumbuhApp());
    expect(find.text('Ranu'), findsOneWidget);
    expect(find.text('Daftar Baru'), findsOneWidget);
    expect(find.text('Masuk Cepat dengan Google'), findsNothing);

    await tester.pumpWidget(const MaterialApp(home: RuangTumbuhShell()));
    await tester.pump();
    expect(find.bySemanticsLabel('Buka menu fitur'), findsOneWidget);
    expect(find.text('Belajar'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Buka menu fitur'));
    await tester.pumpAndSettle();
    expect(find.text('Belajar'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Jelajahi Fitur Ranu'), findsOneWidget);
  });

  testWidgets('Ruang Aman guest flow does not authenticate and escalation is opt-in', (tester) async {
    var authenticated = false;
    await tester.pumpWidget(MaterialApp(
      home: LoginScreen(onAuthenticated: ({int initialTab = 0, bool needsOnboarding = false}) {
        authenticated = true;
      }),
    ));

    final emergency = find.text('Butuh Bantuan Darurat / Lapor?');
    await tester.ensureVisible(emergency);
    await tester.tap(emergency);
    await tester.pumpAndSettle();

    expect(authenticated, isFalse);
    expect(find.byType(SafeSpaceScreen), findsOneWidget);
    expect(tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value, isFalse);

    await tester.tap(find.text('Keluar Cepat'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(authenticated, isFalse);
  });
}
