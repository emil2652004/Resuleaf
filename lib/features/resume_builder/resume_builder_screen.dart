import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../ai/ai_improve_button.dart';
import 'resume_model.dart';
export 'resume_model.dart';

const Color appBackground = Color(0xFF080B16);
const Color appSurface = Color(0xFF11182B);
const Color appBlue = Color(0xFF657BFF);
const Color appMuted = Color(0xFF929BB5);

/// The main button of a screen. Dark text, because white on this blue is hard
/// to read.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: icon == null ? null : Icon(icon),
      label: Text(label, textAlign: TextAlign.center),
      style: FilledButton.styleFrom(
        backgroundColor: appBlue,
        foregroundColor: appBackground,
        minimumSize: const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }
}

class ResumeBuilderScreen extends StatefulWidget {
  /// The resume to edit, or null to create a new one.
  final ResumeData? resume;

  /// Shown on top when [resume] is a draft to check, not a saved resume.
  final String? reviewNotice;

  /// Replaces the introduction at the top.
  final String? hint;

  /// The design of a new resume.
  final int templateIndex;

  const ResumeBuilderScreen({
    super.key,
    this.resume,
    this.reviewNotice,
    this.hint,
    this.templateIndex = 0,
  });

  @override
  State<ResumeBuilderScreen> createState() => _ResumeBuilderScreenState();
}

class _ResumeBuilderScreenState extends State<ResumeBuilderScreen> {
  final _formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final location = TextEditingController();
  final linkedin = TextEditingController();
  final summary = TextEditingController();
  final skills = TextEditingController();

  final List<Map<String, TextEditingController>> education = [];
  final List<Map<String, TextEditingController>> experience = [];
  final List<Map<String, TextEditingController>> projects = [];
  final List<Map<String, TextEditingController>> certifications = [];
  final List<Map<String, TextEditingController>> languages = [];

  @override
  void initState() {
    super.initState();
    final existing = widget.resume;
    if (existing != null) _fill(existing);
    if (education.isEmpty) addEducation();
    if (experience.isEmpty) addExperience();
    _opened = _typed();
  }

  /// What the form held when it opened, to notice changes.
  late final String _opened;

  /// Everything typed. Blank entries and spaces around a text do not count.
  String _typed() {
    final personal = [name, email, phone, location, linkedin, summary, skills];
    return jsonEncode([
      for (final field in personal) field.text.trim(),
      for (final entries in [
        education,
        experience,
        projects,
        certifications,
        languages,
      ])
        [
          for (final entry in entries.map(textOf))
            if (entry.values.any((v) => v.isNotEmpty)) entry,
        ],
    ]);
  }

  /// Goes back, but asks first if something typed would be lost.
  Future<void> _leave() async {
    if (_typed() != _opened) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          backgroundColor: appSurface,
          title: const Text('Discard changes?'),
          content: const Text('What you changed here has not been saved.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text(
                'Discard',
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  void _fill(ResumeData resume) {
    name.text = resume.name;
    email.text = resume.email;
    phone.text = resume.phone;
    location.text = resume.location;
    linkedin.text = resume.linkedin;
    summary.text = resume.summary;
    skills.text = resume.skills;

    education.addAll(resume.education.map((e) => _controllers(e.toJson())));
    experience.addAll(resume.experience.map((e) => _controllers(e.toJson())));
    projects.addAll(resume.projects.map((e) => _controllers(e.toJson())));
    certifications.addAll(
      resume.certifications.map((e) => _controllers(e.toJson())),
    );
    languages.addAll(resume.languages.map((e) => _controllers(e.toJson())));
  }

  Map<String, TextEditingController> _controllers(Map<String, dynamic> values) {
    return {
      for (final e in values.entries)
        e.key: TextEditingController(text: e.value as String),
    };
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    location.dispose();
    linkedin.dispose();
    summary.dispose();
    skills.dispose();
    _disposeEntries(education);
    _disposeEntries(experience);
    _disposeEntries(projects);
    _disposeEntries(certifications);
    _disposeEntries(languages);
    super.dispose();
  }

  void _disposeEntries(List<Map<String, TextEditingController>> entries) {
    for (final entry in entries) {
      for (final controller in entry.values) {
        controller.dispose();
      }
    }
  }

  void addEducation() {
    setState(() {
      education.add({
        'institution': TextEditingController(),
        'degree': TextEditingController(),
        'year': TextEditingController(),
      });
    });
  }

  void addExperience() {
    setState(() {
      experience.add({
        'company': TextEditingController(),
        'role': TextEditingController(),
        'description': TextEditingController(),
      });
    });
  }

  void removeEntry(
    List<Map<String, TextEditingController>> entries,
    int index,
  ) {
    if (entries.length == 1) return;

    setState(() {
      for (final controller in entries[index].values) {
        controller.dispose();
      }
      entries.removeAt(index);
    });
  }

  void saveResume() {
    if (!_formKey.currentState!.validate()) return;

    // Editing keeps the id, title, creation date and template.
    final base =
        widget.resume ??
        ResumeData.fromJson({
          'title': '${name.text.trim()}’s resume',
          'templateIndex': widget.templateIndex,
        });

    final result = base.copyWith(
      name: name.text.trim(),
      email: email.text.trim(),
      phone: phone.text.trim(),
      location: location.text.trim(),
      linkedin: linkedin.text.trim(),
      summary: summary.text.trim(),
      skills: skills.text.trim(),
      // Education and experience keep blank entries; the PDF skips them.
      education: education.map((e) => Education.fromJson(textOf(e))).toList(),
      experience: readExperience(),
      projects: readEntries(projects, Project.fromJson),
      certifications: readEntries(certifications, Certification.fromJson),
      languages: readEntries(languages, LanguageSkill.fromJson),
    );

    Navigator.pop(context, result);
  }

  List<Experience> readExperience() =>
      experience.map((e) => Experience.fromJson(textOf(e))).toList();

  Map<String, String> textOf(Map<String, TextEditingController> entry) {
    return {for (final k in entry.keys) k: entry[k]!.text.trim()};
  }

  /// Typed entries for an optional section, without the completely blank ones.
  List<T> readEntries<T>(
    List<Map<String, TextEditingController>> entries,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    return entries
        .map(textOf)
        .where((e) => e.values.any((v) => v.isNotEmpty))
        .map(fromJson)
        .toList();
  }

  List<Widget> optionalSection(
    String heading,
    String item,
    IconData icon,
    List<Map<String, TextEditingController>> entries,
    Map<String, String> labels,
  ) {
    return [
      const SizedBox(height: 18),
      sectionHeader(heading, icon),
      const SizedBox(height: 15),
      for (var i = 0; i < entries.length; i++)
        KeyedSubtree(
          key: ObjectKey(entries[i]),
          child: entryCard(
            title: '$item ${i + 1}',
            onRemove: () {
              final entry = entries[i];
              setState(() => entries.removeAt(i));
              _disposeEntries([entry]);
            },
            children: [
              for (final k in labels.keys) field(labels[k]!, entries[i][k]!),
            ],
          ),
        ),
      addButton('Add $item', () {
        setState(
          () => entries.add({
            for (final k in labels.keys) k: TextEditingController(),
          }),
        );
      }),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<ResumeData>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: appBackground,
        appBar: AppBar(
          backgroundColor: appBackground,
          title: Text(
            widget.reviewNotice != null
                ? 'Review Resume'
                : widget.resume == null
                ? 'Create Resume'
                : 'Edit Resume',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            TextButton(onPressed: saveResume, child: const Text('Save')),
            const SizedBox(width: 8),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Let’s build your future.',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 7),
                Text(
                  widget.reviewNotice ??
                      widget.hint ??
                      'Add your details to create a professional resume.',
                  style: TextStyle(
                    color: widget.reviewNotice == null
                        ? appMuted
                        : const Color(0xFFFFB45E),
                  ),
                ),

                const SizedBox(height: 25),

                sectionHeader('Personal Information', Icons.person_outline),
                const SizedBox(height: 15),

                field('Full Name', name, required: true),
                field(
                  'Email Address',
                  email,
                  keyboard: TextInputType.emailAddress,
                  required: true,
                ),
                field(
                  'Phone Number',
                  phone,
                  keyboard: TextInputType.phone,
                  required: true,
                ),
                field('Location', location),
                field('LinkedIn Profile URL', linkedin),

                const SizedBox(height: 18),

                sectionHeader('Professional Summary', Icons.subject),
                const SizedBox(height: 15),
                field(
                  'Write a short professional introduction',
                  summary,
                  maxLines: 5,
                ),
                AiImproveButton(
                  controller: summary,
                  emptyLabel: 'Write with AI',
                  problem: () =>
                      summary.text.trim().isEmpty &&
                          skills.text.trim().isEmpty &&
                          readExperience().every((e) => e.isEmpty)
                      ? 'Write a few words, or add skills or experience first.'
                      : null,
                  request: (ai) => ai.improveSummary(
                    summary: summary.text.trim(),
                    skills: skills.text.trim(),
                    experience: readExperience(),
                  ),
                ),

                const SizedBox(height: 18),

                sectionHeader('Education', Icons.school_outlined),
                const SizedBox(height: 15),

                ...List.generate(education.length, (index) {
                  final entry = education[index];
                  return entryCard(
                    title: 'Education ${index + 1}',
                    onRemove: education.length > 1
                        ? () => removeEntry(education, index)
                        : null,
                    children: [
                      field('Institution', entry['institution']!),
                      field('Degree / Qualification', entry['degree']!),
                      field('Graduation Year', entry['year']!),
                    ],
                  );
                }),

                addButton('Add Education', addEducation),

                const SizedBox(height: 18),

                sectionHeader('Work Experience', Icons.work_outline),
                const SizedBox(height: 15),

                ...List.generate(experience.length, (index) {
                  final entry = experience[index];
                  // The key keeps each undo with its own job.
                  return KeyedSubtree(
                    key: ObjectKey(entry),
                    child: entryCard(
                      title: 'Experience ${index + 1}',
                      onRemove: experience.length > 1
                          ? () => removeEntry(experience, index)
                          : null,
                      children: [
                        field('Company Name', entry['company']!),
                        field('Job Title', entry['role']!),
                        field(
                          'Responsibilities and achievements',
                          entry['description']!,
                          maxLines: 4,
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: AiImproveButton(
                            controller: entry['description']!,
                            problem: () =>
                                entry['description']!.text.trim().isEmpty
                                ? 'Write what you did in this job first.'
                                : null,
                            request: (ai) => ai.improveBullets(
                              Experience.fromJson(textOf(entry)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                addButton('Add Experience', addExperience),

                const SizedBox(height: 18),

                sectionHeader('Skills', Icons.psychology_outlined),
                const SizedBox(height: 15),
                field('Enter skills separated by commas', skills, maxLines: 3),

                ...optionalSection(
                  'Projects',
                  'Project',
                  Icons.code,
                  projects,
                  {
                    'title': 'Project Title',
                    'link': 'Project Link',
                    'description': 'Description',
                  },
                ),
                ...optionalSection(
                  'Certifications',
                  'Certification',
                  Icons.verified_outlined,
                  certifications,
                  {
                    'name': 'Certification Name',
                    'issuer': 'Issued By',
                    'year': 'Year',
                  },
                ),
                ...optionalSection(
                  'Languages',
                  'Language',
                  Icons.translate,
                  languages,
                  {'name': 'Language', 'level': 'Proficiency (e.g. Fluent)'},
                ),

                const SizedBox(height: 28),

                AppButton(
                  label: 'Save Resume',
                  icon: Icons.save_outlined,
                  onPressed: saveResume,
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget sectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: appBlue, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    bool required = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboard,
        style: const TextStyle(fontSize: 14),
        validator: required
            ? (value) => value == null || value.trim().isEmpty
                  ? 'Please enter $label'
                  : null
            : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: appMuted),
          filled: true,
          fillColor: appSurface,
          contentPadding: const EdgeInsets.all(17),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF252E48)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF252E48)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: appBlue, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget entryCard({
    required String title,
    required List<Widget> children,
    VoidCallback? onRemove,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFF252E48)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Remove $title',
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget addButton(String title, VoidCallback onPressed) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add),
      label: Text(title),
      style: OutlinedButton.styleFrom(
        foregroundColor: appBlue,
        minimumSize: const Size(double.infinity, 48),
        side: const BorderSide(color: appBlue),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
    );
  }
}
