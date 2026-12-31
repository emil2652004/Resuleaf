import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui.dart';
import '../ai/ai_improve_button.dart';
import 'resume_model.dart';
export 'resume_model.dart';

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
  final jobTitle = TextEditingController();
  final website = TextEditingController();
  final customTitle = TextEditingController();
  final customText = TextEditingController();

  final List<Map<String, TextEditingController>> education = [];
  final List<Map<String, TextEditingController>> experience = [];
  final List<Map<String, TextEditingController>> projects = [];
  final List<Map<String, TextEditingController>> certifications = [];
  final List<Map<String, TextEditingController>> languages = [];
  final List<Map<String, TextEditingController>> awards = [];
  final List<Map<String, TextEditingController>> volunteering = [];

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
    final texts = [
      name,
      jobTitle,
      email,
      phone,
      location,
      linkedin,
      website,
      summary,
      skills,
      customTitle,
      customText,
    ];
    return jsonEncode([
      for (final field in texts) field.text.trim(),
      for (final entries in [
        education,
        experience,
        projects,
        certifications,
        languages,
        awards,
        volunteering,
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
    jobTitle.text = resume.jobTitle;
    website.text = resume.website;
    customTitle.text = resume.customTitle;
    customText.text = resume.customText;

    education.addAll(resume.education.map((e) => _controllers(e.toJson())));
    experience.addAll(resume.experience.map((e) => _controllers(e.toJson())));
    projects.addAll(resume.projects.map((e) => _controllers(e.toJson())));
    certifications.addAll(
      resume.certifications.map((e) => _controllers(e.toJson())),
    );
    languages.addAll(resume.languages.map((e) => _controllers(e.toJson())));
    awards.addAll(resume.awards.map((e) => _controllers(e.toJson())));
    volunteering.addAll(
      resume.volunteering.map((e) => _controllers(e.toJson())),
    );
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
    jobTitle.dispose();
    website.dispose();
    customTitle.dispose();
    customText.dispose();
    _disposeEntries(education);
    _disposeEntries(experience);
    _disposeEntries(projects);
    _disposeEntries(certifications);
    _disposeEntries(languages);
    _disposeEntries(awards);
    _disposeEntries(volunteering);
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
      education.add(_controllers(const Education().toJson()));
    });
  }

  void addExperience() {
    setState(() {
      experience.add(_controllers(const Experience().toJson()));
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
      jobTitle: jobTitle.text.trim(),
      website: website.text.trim(),
      awards: readEntries(awards, Award.fromJson),
      volunteering: readEntries(volunteering, Volunteering.fromJson),
      customTitle: customTitle.text.trim(),
      customText: customText.text.trim(),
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

  Widget optionalSection(
    String heading,
    String item,
    IconData icon,
    Color color,
    List<Map<String, TextEditingController>> entries,
    Map<String, String> labels,
  ) {
    return section(heading, icon, color, [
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
              for (final k in labels.keys)
                field(
                  labels[k]!,
                  entries[i][k]!,
                  maxLines: k == 'description' ? 3 : 1,
                ),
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
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<ResumeData>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.reviewNotice != null
                ? 'Review Resume'
                : widget.resume == null
                ? 'Create Resume'
                : 'Edit Resume',
          ),
          actions: [
            TextButton(onPressed: saveResume, child: const Text('Save')),
            const SizedBox(width: 8),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.reviewNotice != null)
                  InfoNote(
                    widget.reviewNotice!,
                    icon: Icons.fact_check_outlined,
                    color: appAmber,
                  )
                else if (widget.hint != null)
                  InfoNote(
                    widget.hint!,
                    icon: Icons.auto_awesome,
                    color: appLink,
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4),
                    child: PageHeading(
                      'Let’s build your future.',
                      subtitle:
                          'Add your details to create a professional resume.',
                    ),
                  ),
                const SizedBox(height: 18),

                section('Personal Information', Icons.person_outline, appBlue, [
                  field('Full Name', name, required: true),
                  field(
                    'Professional Title (e.g. Flutter Developer)',
                    jobTitle,
                  ),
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
                  field('Portfolio, GitHub or Website URL', website),
                ]),

                section('Professional Summary', Icons.subject, appPurple, [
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
                ]),

                section('Education', Icons.school_outlined, appGreen, [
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
                        field('Year (e.g. 2022 – 2026)', entry['year']!),
                        field('Grade (e.g. CGPA 8.6/10)', entry['grade']!),
                      ],
                    );
                  }),
                  addButton('Add Education', addEducation),
                ]),

                section('Work Experience', Icons.work_outline, appAmber, [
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
                            'Job Location (e.g. Kochi or Remote)',
                            entry['location']!,
                          ),
                          ...jobDates(entry),
                          field(
                            'Responsibilities and achievements',
                            entry['description']!,
                            maxLines: 4,
                          ),
                          AiImproveButton(
                            controller: entry['description']!,
                            problem: () =>
                                entry['description']!.text.trim().isEmpty
                                ? 'Write what you did in this job first.'
                                : null,
                            request: (ai) => ai.improveBullets(
                              Experience.fromJson(textOf(entry)),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  addButton('Add Experience', addExperience),
                ]),

                section('Skills', Icons.psychology_outlined, appBlue, [
                  field(
                    'Enter skills separated by commas',
                    skills,
                    maxLines: 3,
                  ),
                ]),

                optionalSection(
                  'Projects',
                  'Project',
                  Icons.code,
                  appPurple,
                  projects,
                  {
                    'title': 'Project Title',
                    'link': 'Project Link',
                    'description': 'Description',
                  },
                ),
                optionalSection(
                  'Certifications',
                  'Certification',
                  Icons.verified_outlined,
                  appGreen,
                  certifications,
                  {
                    'name': 'Certification Name',
                    'issuer': 'Issued By',
                    'year': 'Year',
                  },
                ),
                optionalSection(
                  'Languages',
                  'Language',
                  Icons.translate,
                  appAmber,
                  languages,
                  {'name': 'Language', 'level': 'Proficiency (e.g. Fluent)'},
                ),
                optionalSection(
                  'Awards & Achievements',
                  'Award',
                  Icons.emoji_events_outlined,
                  appPurple,
                  awards,
                  {
                    'title': 'Award or Achievement',
                    'issuer': 'Awarded By',
                    'year': 'Year',
                    'description': 'Description',
                  },
                ),
                optionalSection(
                  'Volunteering & Activities',
                  'Activity',
                  Icons.volunteer_activism_outlined,
                  appGreen,
                  volunteering,
                  {
                    'role': 'Role',
                    'organization': 'Organization',
                    'period': 'Dates (e.g. 2023 – 2024)',
                    'description': 'Description',
                  },
                ),
                section('Custom Section', Icons.post_add, appBlue, [
                  field(
                    'Heading (e.g. Publications)',
                    customTitle,
                    maxLength: maxCustomTitle,
                  ),
                  field('Content', customText, maxLines: 4),
                ]),

                const SizedBox(height: 8),
                AppButton(
                  label: 'Save Resume',
                  icon: Icons.save_outlined,
                  onPressed: saveResume,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// When a job started and ended. A job the person still has ends at
  /// [presentDate].
  List<Widget> jobDates(Map<String, TextEditingController> entry) {
    final end = entry['end']!;
    final current = end.text.trim().toLowerCase() == presentDate.toLowerCase();
    return [
      field('Start Date (e.g. Jan 2022)', entry['start']!),
      if (!current) field('End Date (e.g. Mar 2024)', end),
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        // The card behind it would hide the tap effect.
        child: Material(
          type: MaterialType.transparency,
          child: CheckboxListTile(
            value: current,
            onChanged: (value) =>
                setState(() => end.text = value == true ? presentDate : ''),
            title: const Text(
              'I currently work here',
              style: TextStyle(fontSize: 14),
            ),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ),
    ];
  }

  /// One part of the form in a card.
  Widget section(
    String title,
    IconData icon,
    Color color,
    List<Widget> children,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconBadge(icon, color: color, size: 38),
                const SizedBox(width: 12),
                Expanded(child: SectionHeading(title)),
              ],
            ),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    int? maxLength,
    bool required = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboard,
        inputFormatters: [
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ],
        style: const TextStyle(fontSize: 14),
        validator: required
            ? (value) => value == null || value.trim().isEmpty
                  ? 'Please enter $label'
                  : null
            : null,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: maxLines > 1,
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
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        color: appSurfaceHigh,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
    );
  }
}
