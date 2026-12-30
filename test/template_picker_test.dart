import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/resume_builder/resume_model.dart';
import 'package:mobile/features/resume_builder/template_picker.dart';

void main() {
  testWidgets('shows every template without overflow and reports a tap', (
    tester,
  ) async {
    // A narrow phone; an overflow anywhere fails the test.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    int? chosen;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TemplatePicker(selected: 0, onSelected: (i) => chosen = i),
        ),
      ),
    );

    for (final name in resumeTemplates) {
      expect(find.text(name), findsOneWidget);
    }
    await tester.tap(find.text('Minimal'));
    expect(chosen, 2);
  });
}
