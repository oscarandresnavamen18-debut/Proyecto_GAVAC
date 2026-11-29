import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_ganadera/features/owner_dashboard/owner_command_center_page.dart';

void main() {
  testWidgets(
    'Renderiza OwnerCommandCenterPage, cambia horizonte y muestra detalle de lote',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 1280, child: OwnerCommandCenterPage()),
            ),
          ),
        ),
      );

      expect(find.text('OWNER DESK'), findsOneWidget);
      expect(find.text('PATRIMONIO EN PIE'), findsOneWidget);

      await tester.tap(find.text('30D'));
      await tester.pumpAndSettle();
      expect(find.text('EBITDA EST. (30D)'), findsOneWidget);

      await tester.tap(find.textContaining('Ceba Norte A1'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Valor en pie est.:'), findsOneWidget);
    },
  );
}

