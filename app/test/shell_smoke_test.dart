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
  testWidgets('the redesigned phone shell opens on the connection shield',
      (tester) async {
    await _pump(tester, const Size(390, 844));
    expect(find.text('NETWORK UNPROTECTED'), findsNothing);
    expect(find.text('NEGOTIATING ROUTE'), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);
    expect(find.byIcon(Icons.alt_route_rounded), findsOneWidget);
    expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
    expect(find.byIcon(Icons.tune_rounded), findsOneWidget);
    expect(find.text('COMMAND DECK'), findsOneWidget);
  });

  testWidgets('settings has its new sections and no About destination',
      (tester) async {
    await _pump(tester, const Size(390, 844));
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Control room'), findsOneWidget);
    expect(find.text('Look & feel'), findsOneWidget);
    expect(find.text('Tunnel'), findsOneWidget);
    expect(find.text('Network'), findsOneWidget);
    expect(find.text('Routines'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Lab'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Vault'), findsOneWidget);
    expect(find.text('Lab'), findsOneWidget);
    expect(find.text('About'), findsNothing);
  });

  testWidgets('the desktop shell uses the Alam workspace panel',
      (tester) async {
    await _pump(tester, const Size(1200, 850));
    expect(find.text('ALAM'), findsNWidgets(2));
    expect(find.text('PRIVATE NETWORK'), findsOneWidget);
    expect(find.text('COMMAND DECK'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SESSION DATA'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('SESSION DATA'), findsOneWidget);
  });
}
