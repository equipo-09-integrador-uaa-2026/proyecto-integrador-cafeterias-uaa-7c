import 'package:flutter_test/flutter_test.dart';

import 'package:app_flutter/main.dart';

void main() {
  testWidgets('La app muestra el título Cafeterías UAA', (tester) async {
    await tester.pumpWidget(const CafeteriasApp());
    await tester.pumpAndSettle();

    expect(find.text('Cafeterías UAA'), findsOneWidget);
  });
}
