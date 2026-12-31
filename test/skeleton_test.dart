import 'package:ecosystem_kit/ecosystem_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app(Widget child, {bool still = false}) => MaterialApp(
        theme: EcoTheme.mono(brightness: Brightness.dark),
        home: Builder(builder: (context) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: still), child: Scaffold(body: Center(child: child)))),
      );

  testWidgets('a line of bone takes the room of the words it stands for', (tester) async {
    const style = TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w700);
    await tester.pumpWidget(app(const Text('51m', key: Key('real'), style: style)));
    final real = tester.getSize(find.byKey(const Key('real')));
    await tester.pumpWidget(app(const EcoSkeleton(child: EcoBone.text('51m', key: Key('bone'), style: style))));
    expect(tester.getSize(find.byKey(const Key('bone'))), real);
  });

  testWidgets('bones breathe, and say Loading once', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app(const EcoSkeleton(child: Row(children: [EcoBone(width: 20, height: 20), EcoBone.text('words')]))));
    double glow() => tester.widgetList<FadeTransition>(find.descendant(of: find.byType(EcoSkeleton), matching: find.byType(FadeTransition))).first.opacity.value;
    await tester.pump(const Duration(milliseconds: 400));
    final a = glow();
    await tester.pump(const Duration(milliseconds: 500));
    expect(glow(), isNot(closeTo(a, .01)));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('with reduced motion bones hold still at full strength', (tester) async {
    await tester.pumpWidget(app(const EcoBone(width: 20, height: 20), still: true));
    await tester.pumpAndSettle();
    expect(tester.widget<FadeTransition>(find.descendant(of: find.byType(EcoSkeleton), matching: find.byType(FadeTransition))).opacity.value, 1);
  });

  testWidgets('rows show as many as asked', (tester) async {
    await tester.pumpWidget(app(const EcoSkeletonRows(count: 3)));
    expect(find.byType(EcoBone), findsNWidgets(9));
  });
}
