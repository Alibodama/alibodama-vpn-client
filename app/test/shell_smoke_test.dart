import 'package:alibodma_vpn/app_settings.dart';
import 'package:alibodma_vpn/core/core_api.dart';
import 'package:alibodma_vpn/core/core_controller.dart';
import 'package:alibodma_vpn/core/models.dart';
import 'package:alibodma_vpn/ui/app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CoreController _core() {
  final core = CoreController(
    () async => throw const CoreUnavailable(CoreProblem.notAnswering),
  );
  core.status = CoreStatus.fromJson({
    'state': {'phase': 'running'},
    'proxy': {
      'country_code': 'nl',
      'country_name': 'Netherlands',
      'city_name': 'Amsterdam',
      'transport': 'h3',
      'started_at': DateTime.now().toUtc().toIso8601String(),
    },
    'traffic': {'down_rate': 1200000, 'up_rate': 240000},
    'version': '1.0.0',
    'selection': '',
  });
  core.accounts = AccountList.fromJson({
    'switch_threshold_percent': 90,
    'accounts': [
      {'id': 'a', 'name': 'Personal', 'email': 'me@example.com', 'enabled': true}
    ],
  });
  return core;
}

Future<void> _pump(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    VpnApp(core: _core(), settings: AppSettings()),
  );
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('the phone shell shows the current connection console',
      (tester) async {
    await _pump(tester, const Size(390, 844));
    expect(find.text('Finding a safe route…'), findsOneWidget);
    expect(find.text('Disconnect'), findsOneWidget);
    expect(find.text('Connecting'), findsOneWidget);
    expect(find.byIcon(Icons.lock_open_rounded), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Shortcuts'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Shortcuts'), findsOneWidget);
    expect(find.text('Your route'), findsOneWidget);
  });

  testWidgets('settings exposes the current sections and no About page',
      (tester) async {
    await _pump(tester, const Size(390, 844));
    await tester.tap(find.text('Settings').last);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Make Alibodama yours'), findsOneWidget);
    expect(find.text('Explore settings'), findsOneWidget);
    for (final section in [
      'Appearance',
      'Connection',
      'Network',
      'Automations',
      'Data & backup',
      'Advanced',
    ]) {
      await tester.scrollUntilVisible(
        find.text(section),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(section), findsOneWidget);
    }
    expect(find.text('About'), findsNothing);
  });

  testWidgets('the desktop shell uses the Alibodama workspace',
      (tester) async {
    await _pump(tester, const Size(1200, 850));
    expect(find.text('alam'), findsOneWidget);
    expect(find.text('private by design'), findsOneWidget);
    expect(find.text('Your route'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Shortcuts'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Shortcuts'), findsOneWidget);
  });
}
