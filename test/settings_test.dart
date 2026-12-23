import 'package:ecosystem_kit/ecosystem_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(theme: EcoTheme.build(brightness: Brightness.dark), home: Scaffold(body: child));

void main() {
  testWidgets('Settings page keeps the shared order', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(EcoSettingsPage(
      look: EcoLookBox(colours: [EcoColourPick(label: 'App colour', value: null, onChanged: (_) {})], background: 'dark', onBackground: (_) {}),
      groups: const [EcoGroup2(title: 'Capture', children: [])],
      danger: [EcoDangerRow(title: 'Reset the app', confirmTitle: 'Reset the app?', confirmMessage: 'm', confirmLabel: 'Reset', onConfirmed: (_) async {})],
      version: 'Memento 1.0.0',
    )));
    double y(String s) => tester.getTopLeft(find.text(s)).dy;
    expect(y('Settings'), lessThan(y('LOOK')));
    expect(y('LOOK'), lessThan(y('CAPTURE')));
    expect(y('CAPTURE'), lessThan(y('DANGER ZONE')));
    expect(y('DANGER ZONE'), lessThan(y('Memento 1.0.0')));
    expect(find.text('Default'), findsWidgets);
    expect(find.text('BACKGROUND'), findsOneWidget);
  });

  testWidgets('Picking a colour hands back its code, Default hands back null', (tester) async {
    final picks = <String?>[];
    await tester.pumpWidget(_app(EcoLookBox(colours: [EcoColourPick(label: 'App colour', value: '#3a8bff', onChanged: picks.add)], background: 'system', onBackground: (_) {})));
    expect(find.text('Sky'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Coral'));
    await tester.tap(find.bySemanticsLabel('Default'));
    expect(picks, ['#ff6f4f', null]);
  });

  testWidgets('A shared colour equal to Default is not shown twice', (tester) async {
    await tester.pumpWidget(_app(EcoLookBox(colours: [EcoColourPick(label: 'App colour', value: null, defaultColor: EcoPalette.sun.color, onChanged: (_) {})], background: 'system', onBackground: (_) {})));
    expect(find.bySemanticsLabel('Sunflower'), findsNothing);
    expect(find.bySemanticsLabel('Coral'), findsOneWidget);
  });

  testWidgets('Danger row runs only after the confirm', (tester) async {
    var ran = 0;
    await tester.pumpWidget(_app(EcoDangerRow(title: 'Reset the app', confirmTitle: 'Reset the app?', confirmMessage: 'Gone.', confirmLabel: 'Reset', onConfirmed: (_) async => ran++)));
    await tester.tap(find.text('Reset the app'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(ran, 0);
    await tester.tap(find.text('Reset the app'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(ran, 1);
  });

  test('Mono theme: Default is the ink colour on a black or white page', () {
    final d = EcoTheme.mono(brightness: Brightness.dark).extension<EcoTokens>()!;
    expect(d.bg, const Color(0xFF000000));
    expect(d.sun, d.ink);
    expect(d.sunInk, d.bg);
    final l = EcoTheme.mono(brightness: Brightness.light, accent: EcoPalette.sky.color).extension<EcoTokens>()!;
    expect(l.bg, const Color(0xFFFFFFFF));
    expect(l.sun, EcoPalette.sky.color);
  });

  test('Usernames may keep capitals', () {
    expect(EcoProfile.pattern.hasMatch('Remus_Lee'), isTrue);
    expect(EcoProfile.pattern.hasMatch('re'), isFalse);
    expect(EcoProfile.pattern.hasMatch('remus lee'), isFalse);
  });

  testWidgets('Confirm buttons sit side by side, and stack when a label would be cut', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    Future<void> open(String label) async {
      await tester.pumpWidget(_app(Builder(builder: (c) => TextButton(onPressed: () => ecoConfirm(c, title: 'Reset the app?', message: 'Gone.', confirm: label, danger: true), child: const Text('go')))));
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
    }
    await open('Reset');
    expect(tester.getTopLeft(find.text('Cancel')).dy, tester.getTopLeft(find.text('Reset')).dy);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await open('Erase everything and start over');
    expect(tester.getTopLeft(find.text('Erase everything and start over')).dy, lessThan(tester.getTopLeft(find.text('Cancel')).dy));
  });
}
