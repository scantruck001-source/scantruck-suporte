import 'package:flutter/material.dart';
import 'package:flutter_hbb/mobile/widgets/adaptive.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> show(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('app')),
        body: AdaptiveBody(
          destinations: [
            for (final l in ['Conexão', 'Chat', 'Compartilhar', 'Configurações'])
              (icon: const Icon(Icons.home), label: l)
          ],
          selectedIndex: 0,
          onSelected: (_) {},
          selectedColor: Colors.red,
          unselectedColor: Colors.grey,
          child: SingleChildScrollView(
            child: AdaptiveColumns(first: [
              Row(children: const [
                ShrinkText('123 456 789', style: TextStyle(fontSize: 60)),
                Icon(Icons.copy),
              ]),
            ], second: const [
              SizedBox(height: 300, child: Text('permissions')),
            ]),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
  }

  testWidgets('phone in portrait: one column, no rail', (tester) async {
    for (final size in const [Size(320, 568), Size(360, 800), Size(430, 932)]) {
      await show(tester, size);
      expect(find.byType(NavigationRail), findsNothing);
      expect(tester.getTopLeft(find.text('permissions')).dy,
          greaterThan(tester.getTopLeft(find.byIcon(Icons.copy)).dy));
    }
  });

  testWidgets('landscape and tablet: rail and two columns', (tester) async {
    for (final size in const [Size(800, 360), Size(1280, 800)]) {
      await show(tester, size);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(tester.getTopLeft(find.text('permissions')).dx,
          greaterThan(size.width / 2));
    }
  });
}
