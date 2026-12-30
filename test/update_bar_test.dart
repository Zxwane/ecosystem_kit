import 'package:ecosystem_kit/ecosystem_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<Uri> opened;
  var asked = 0;

  Future<void> start(WidgetTester tester, {required Future<String?> Function() latest, bool opens = true, String version = '0.1.30'}) async {
    opened = [];
    asked = 0;
    await tester.pumpWidget(MaterialApp(
      theme: EcoTheme.mono(brightness: Brightness.dark),
      builder: (_, child) => EcoUpdateBar(
        app: 'Hangry',
        server: 'https://example.test',
        version: () async => version,
        open: (page) async {
          opened.add(page);
          return opens;
        },
        latest: () {
          asked++;
          return latest();
        },
        child: child!,
      ),
      home: const Scaffold(body: TextField()),
    ));
    await tester.enterText(find.byType(TextField), 'kept');
    await tester.pumpAndSettle();
  }

  test('Versions are compared by number', () {
    expect(ecoIsNewer('v0.1.31', '0.1.30'), isTrue);
    expect(ecoIsNewer('v0.1.10', '0.1.9'), isTrue);
    expect(ecoIsNewer('v2.0.0', '1.9.9'), isTrue);
    expect(ecoIsNewer('v0.1.30', '0.1.30'), isFalse);
    expect(ecoIsNewer('v0.1.9', '0.1.10'), isFalse);
    expect(ecoIsNewer('latest', '0.1.10'), isFalse);
  });

  testWidgets('A newer version shows the bar, and Update opens its page', (tester) async {
    await start(tester, latest: () async => 'v0.1.31');
    expect(find.text('Hangry v0.1.31 is out'), findsOneWidget);
    expect(find.text('kept'), findsOneWidget);
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    expect('${opened.single}', 'https://github.com/Zxwane/Hangry/releases/tag/v0.1.31');
    expect(find.text('Update'), findsNothing);
    expect(find.text('kept'), findsOneWidget);
  });

  testWidgets('The bar stays when the page could not open', (tester) async {
    await start(tester, latest: () async => 'v0.1.31', opens: false);
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    expect(find.text('Update'), findsOneWidget);
  });

  testWidgets('Closing it lasts through a quick look at another app', (tester) async {
    await start(tester, latest: () async => 'v0.1.31');
    await tester.tap(find.bySemanticsLabel('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('Update'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(asked, 1);
    expect(find.text('Update'), findsNothing);
  });

  testWidgets('Up to date shows nothing', (tester) async {
    await start(tester, latest: () async => 'v0.1.30');
    expect(find.text('Update'), findsNothing);
  });

  testWidgets('Offline shows nothing and looks again on the next opening', (tester) async {
    await start(tester, latest: () async => throw Exception('offline'));
    expect(find.text('Update'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(asked, 2);
  });

  testWidgets('It fits a narrow phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await start(tester, latest: () async => 'v0.1.31');
    expect(tester.takeException(), isNull);
  });
}
