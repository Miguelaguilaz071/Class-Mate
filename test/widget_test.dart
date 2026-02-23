import 'package:flutter_test/flutter_test.dart';
import 'package:classmate/main.dart';

void main() {
  testWidgets('ClassMate smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ClassMateApp());
    await tester.pump();
  });
}
