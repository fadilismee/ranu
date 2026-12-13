// Accessibility and child-safety regression checks for the current Ranu UI.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_sipil_mobile/main.dart';
import 'package:open_sipil_mobile/screens/login_screen.dart';
import 'package:open_sipil_mobile/services/api_service.dart';

Map<String, dynamic> _cfg({bool maintenance = false, Map<String, dynamic>? features}) => {
      'maintenanceMode': maintenance,
      'maintenanceMessage': 'Pemeliharaan',
      'xpMultiplier': 1,
      'dailyCoinBonus': 20,
      'announcementEnabled': false,
      'announcementBadge': '',
      'announcementTitle': '',
      'announcementBody': '',
      'features': features ?? <String, dynamic>{},
    };

Future<void> _pumpShell(WidgetTester tester, {double textScale = 1.0}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: const Size(390, 844), textScaler: TextScaler.linear(textScale)),
      child: const MaterialApp(home: RuangTumbuhShell()),
    ),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 7));
  tester.view.resetPhysicalSize();
  tester.view.resetDevicePixelRatio();
}

void main() {
  tearDown(() {
    OpenSipilApi.systemConfig = _cfg();
  });

  group('A11y guidelines (WCAG via flutter_test)', () {
    testWidgets('Login: tap target >= 48dp (Android guideline)', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(home: LoginScreen(onAuthenticated: ({int initialTab = 0, bool needsOnboarding = false}) {})));
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('Login: tappable elements have labels', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(home: LoginScreen(onAuthenticated: ({int initialTab = 0, bool needsOnboarding = false}) {})));
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('Login: text contrast >= 4.5:1', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(home: LoginScreen(onAuthenticated: ({int initialTab = 0, bool needsOnboarding = false}) {})));
      await tester.pump(const Duration(milliseconds: 300));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });

    testWidgets('Home: tap targets >= 48dp', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpShell(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
      await _dispose(tester);
    });

    testWidgets('Home: tappable elements have labels', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpShell(tester);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
      await _dispose(tester);
    });

    testWidgets('Home: no layout overflow at 1.5x text scale (low-vision users)', (tester) async {
      final errors = <FlutterErrorDetails>[];
      final old = FlutterError.onError;
      FlutterError.onError = errors.add;
      await _pumpShell(tester, textScale: 1.5);
      FlutterError.onError = old;
      final overflows = errors.where((e) => e.toString().contains('overflowed')).length;
      expect(overflows, 0, reason: '$overflows RenderFlex overflow(s) at 1.5x text scale');
      await _dispose(tester);
    });
  });

  group('Child-safety & remote control requirements', () {
    testWidgets('Maintenance mode keeps Ruang Aman reachable', (tester) async {
      OpenSipilApi.systemConfig = _cfg(maintenance: true);
      await _pumpShell(tester);
      expect(find.textContaining('Ruang Aman'), findsWidgets,
          reason: 'Anak harus tetap bisa melapor saat maintenance');
      await _dispose(tester);
    });

    testWidgets('Disabled studyTools flag hides Kalender shortcut on Home', (tester) async {
      OpenSipilApi.systemConfig = _cfg(features: {'studyTools': false});
      await _pumpShell(tester);
      expect(find.text('Kalender'), findsNothing,
          reason: 'Feature flag dari dashboard harus berlaku di Home, bukan hanya menu hub');
      await _dispose(tester);
    });
  });
}
