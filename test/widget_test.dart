import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('dashboard displays resume creation action', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ResumeAIApp());

    expect(find.text('Your next opportunity\nstarts here.'), findsOneWidget);
    expect(find.text('Create Resume'), findsOneWidget);
  });
}
