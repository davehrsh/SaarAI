import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';
import 'package:mobile/models/analysis_response.dart';
import 'package:mobile/widgets/scanner_console.dart';

void main() {
  testWidgets('opens the bottom glass picker and dismisses it', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SaarAIApp());

    final add = find.bySemanticsLabel('Add images');
    await tester.tap(add);
    await tester.pumpAndSettle();

    expect(find.text('SELECT INPUT'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    final frame = tester.getRect(find.byType(ScannerConsole));
    final camera = tester.getRect(find.widgetWithText(FilledButton, 'Camera'));
    expect(camera.center.dy, greaterThan(frame.top + frame.height * .75));
    expect(camera.bottom, lessThan(frame.bottom));
    await tester.tap(find.byTooltip('Close photo picker'));
    await tester.pumpAndSettle();
    expect(find.text('SELECT INPUT'), findsNothing);
    expect(add, findsOneWidget);
  });

  testWidgets('renders response data and calls scan another', (tester) async {
    var reset = false;
    const response = AnalysisResponse(
      isFoodProduct: true,
      productName: 'Test cereal',
      brand: 'Test brand',
      ingredients: [],
      allergens: [],
      healthScore: 81,
      positiveFactors: ['Contains fibre'],
      negativeFactors: ['Added sugar'],
      scoreFactors: [],
      confidence: 'High',
      missingInformation: [],
      rating: 'Good',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScannerConsole(
            result: response,
            onPrimary: () => reset = true,
            pickerOpen: false,
            onDismissPicker: () {},
            onCamera: () {},
            onGallery: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Test cereal'), findsOneWidget);
    expect(find.text('81'), findsOneWidget);
    expect(find.text('› Added sugar'), findsOneWidget);
    expect(find.text('45'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Scan another'));
    expect(reset, isTrue);
  });

  testWidgets('Camera and Gallery invoke the original callbacks', (
    tester,
  ) async {
    var source = '';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScannerConsole(
            onPrimary: () {},
            pickerOpen: true,
            onDismissPicker: () {},
            onCamera: () => source = 'camera',
            onGallery: () => source = 'gallery',
          ),
        ),
      ),
    );
    await tester.tap(find.text('Camera'));
    expect(source, 'camera');
    await tester.tap(find.text('Gallery'));
    expect(source, 'gallery');
  });
}
