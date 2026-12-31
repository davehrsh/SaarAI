import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';
import 'package:mobile/widgets/scanner_console.dart';

void main() {
  testWidgets('console fills supported device sizes and keeps action at foot', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final size in [const Size(320, 568), const Size(360, 800),
      const Size(412, 915), const Size(768, 1024)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(const SaarAIApp());
      await tester.pumpAndSettle();
      final shell = tester.getRect(find.byType(ScannerConsole));
      final action = tester.getRect(find.byType(ConsoleAction));
      expect(shell.width, size.width);
      expect(shell.height, size.height);
      expect(action.bottom, greaterThan(shell.bottom - 30));
      expect(action.bottom, lessThanOrEqualTo(shell.bottom));
      expect(find.text('PRIVACY POLICY'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('single Add Images action opens the in-console picker without blur', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SaarAIApp());
    await tester.tap(find.text('ADD IMAGES'));
    await tester.pumpAndSettle();
    expect(find.text('CAMERA'), findsOneWidget);
    expect(find.text('PHOTOS'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.byType(ConsoleAction), findsNothing);
    final shell = tester.getRect(find.byType(ScannerConsole));
    final camera = tester.getRect(find.text('CAMERA'));
    expect(camera.center.dy, greaterThan(shell.center.dy));
    expect(camera.bottom, lessThan(shell.bottom));
    await tester.tap(find.byTooltip('Close photo picker'));
    await tester.pumpAndSettle();
    expect(find.text('CAMERA'), findsNothing);
    expect(find.byType(ConsoleAction), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading shell has no action controls and result action works', (tester) async {
    var reset = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ScannerConsole(
      display: const Center(child: Text('ANALYZING YOUR FOOD...')),
    ))));
    expect(find.byType(ConsoleAction), findsNothing);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ScannerConsole(
      display: const SingleChildScrollView(child: Text('FINAL SCORE')),
      action: ConsoleAction(label: 'SCAN ANOTHER', icon: Icons.refresh,
        onPressed: () => reset = true),
    ))));
    await tester.tap(find.text('SCAN ANOTHER'));
    expect(reset, isTrue);
  });
}
