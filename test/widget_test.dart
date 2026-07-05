import 'package:flutter_test/flutter_test.dart';

import 'package:brzzi_courier/main.dart';

void main() {
  testWidgets('Displays hello message', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Hello Courier!'), findsOneWidget);
  });
}
