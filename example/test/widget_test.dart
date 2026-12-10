import 'package:flutter_test/flutter_test.dart';
import 'package:pag_flutter_plus_example/main.dart';

void main() {
  testWidgets('demo page renders its app bar', (WidgetTester tester) async {
    await tester.pumpWidget(const PagExampleApp());
    expect(find.text('pag_flutter_plus demo'), findsOneWidget);
  });
}
