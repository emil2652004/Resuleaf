import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/features/resume_builder/resume_builder_screen.dart';

void main() {
  late List<ResumeData?> results;

  /// Opens the form the way the app does, and keeps what it returns.
  Future<void> open(WidgetTester tester, {ResumeData? resume}) async {
    results = [];
    tester.view.physicalSize = const Size(400, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await Navigator.push<ResumeData>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      ResumeBuilderScreen(resume: resume, templateIndex: 1),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) => tap(tester, find.text('Save'));

  Future<void> fillRequired(WidgetTester tester) async {
    await tester.enterText(field('Full Name'), '  Asha Nair ');
    await tester.enterText(field('Email Address'), 'asha@example.com');
    await tester.enterText(field('Phone Number'), '9876543210');
  }

  testWidgets('name, email and phone are required, and blanks do not count', (
    tester,
  ) async {
    await open(tester);
    await save(tester);
    for (final label in ['Full Name', 'Email Address', 'Phone Number']) {
      expect(find.text('Please enter $label'), findsOneWidget);
    }

    await fillRequired(tester);
    await tester.enterText(field('Phone Number'), '   ');
    await save(tester);
    expect(find.text('Please enter Phone Number'), findsOneWidget);
    expect(find.text('Please enter Full Name'), findsNothing);
    expect(results, isEmpty);
  });

  testWidgets('a minimal resume is trimmed, titled and keeps its design', (
    tester,
  ) async {
    await open(tester);
    await fillRequired(tester);
    await save(tester);

    final saved = results.single!;
    expect(saved.name, 'Asha Nair');
    expect(saved.title, 'Asha Nair’s resume');
    expect(saved.templateIndex, 1);
    expect(saved.projects, isEmpty);
  });

  testWidgets('blank optional entries are dropped, filled ones are kept', (
    tester,
  ) async {
    await open(tester);
    await fillRequired(tester);
    await tap(tester, find.text('Add Project'));
    await tap(tester, find.text('Add Project'));
    await tester.enterText(field('Project Title').last, 'Budget app');
    await tap(tester, find.text('Add Language'));
    await save(tester);

    expect(results.single!.projects.single.title, 'Budget app');
    expect(results.single!.languages, isEmpty);
  });

  testWidgets('the added fields are saved and shown again', (tester) async {
    await open(tester);
    await fillRequired(tester);
    Future<void> type(String label, String text) =>
        tester.enterText(field(label), text);
    await type('Professional Title (e.g. Flutter Developer)', 'Developer');
    await type('Portfolio, GitHub or Website URL', 'asha.dev');
    await type('Grade (e.g. CGPA 8.6/10)', 'CGPA 9');
    await type('Job Location (e.g. Kochi or Remote)', 'Remote');
    await type('Start Date (e.g. Jan 2022)', 'Jan 2022');
    await tap(tester, find.text('I currently work here'));
    await tap(tester, find.text('Add Award'));
    await type('Award or Achievement', 'Prize');
    await tap(tester, find.text('Add Activity'));
    await type('Organization', 'Library');
    await type('Heading (e.g. Publications)', 'Interests');
    await type('Content', 'Chess');
    await save(tester);

    final saved = results.single!;
    expect(saved.jobTitle, 'Developer');
    expect(saved.website, 'asha.dev');
    expect(saved.education.single.grade, 'CGPA 9');
    final job = saved.experience.single;
    expect(
      [job.location, job.start, job.end],
      ['Remote', 'Jan 2022', presentDate],
    );
    expect(saved.awards.single.title, 'Prize');
    expect(saved.volunteering.single.organization, 'Library');
    expect([saved.customTitle, saved.customText], ['Interests', 'Chess']);

    await open(tester, resume: saved);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isTrue,
    );
    expect(field('End Date (e.g. Mar 2024)'), findsNothing);
    await tap(tester, find.text('I currently work here'));
    await type('End Date (e.g. Mar 2024)', 'May 2024');
    await save(tester);
    expect(results.single!.toJson(), {
      ...saved.toJson(),
      'experience': [
        {...job.toJson(), 'end': 'May 2024'},
      ],
    });
  });

  testWidgets('removing a job keeps the text of the others', (tester) async {
    await open(tester);
    await fillRequired(tester);
    await tap(tester, find.text('Add Experience'));
    await tap(tester, find.text('Add Experience'));
    for (final (i, company) in ['One', 'Two', 'Three'].indexed) {
      await tester.enterText(field('Company Name').at(i), company);
    }
    await tap(tester, find.byTooltip('Remove Experience 2'));
    await save(tester);

    expect(results.single!.experience.map((e) => e.company), ['One', 'Three']);
  });

  testWidgets('the last job cannot be removed', (tester) async {
    await open(tester);
    expect(find.byTooltip('Remove Experience 1'), findsNothing);
    expect(find.byTooltip('Remove Education 1'), findsNothing);
  });

  testWidgets('leaving asks before it discards what was typed', (tester) async {
    await open(tester);
    await fillRequired(tester);

    // The back gesture asks just like the arrow, and keeps the text.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tap(tester, find.text('Keep editing'));
    expect(find.text('asha@example.com'), findsOneWidget);
    expect(results, isEmpty);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Discard'));
    expect(results, [null]);
  });

  testWidgets('leaving does not ask when nothing would be lost', (
    tester,
  ) async {
    final resume = ResumeData.fromJson({
      'name': 'Asha ',
      'experience': [
        {'company': 'Acme'},
      ],
    });
    for (final existing in [null, resume]) {
      await open(tester, resume: existing);
      await tap(tester, find.text('Add Project'));
      await tester.enterText(field('Location'), 'Kochi');
      await tester.enterText(field('Location'), ' ');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(results, [null]);
    }
  });

  testWidgets('removing an entry counts as a change', (tester) async {
    await open(
      tester,
      resume: ResumeData.fromJson({
        'projects': [
          {'title': 'Budget app'},
        ],
      }),
    );
    await tap(tester, find.byTooltip('Remove Project 1'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
  });
}
