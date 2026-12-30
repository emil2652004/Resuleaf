import 'package:material_ui/material_ui.dart';

import '../resume_builder/resume_builder_screen.dart';

/// "5 Jan 2027, 09:30" in the device's time zone.
String formatUpdated(DateTime time) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final t = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.day} ${months[t.month - 1]} ${t.year}, '
      '${two(t.hour)}:${two(t.minute)}';
}

/// One resume in a list: title, last update and template.
class ResumeTile extends StatelessWidget {
  final ResumeData resume;
  final VoidCallback onTap;
  final Widget? trailing;

  const ResumeTile({
    super.key,
    required this.resume,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final template =
        resumeTemplates[resume.templateIndex.clamp(
          0,
          resumeTemplates.length - 1,
        )];

    return Material(
      color: appSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: Color(0xFF252E48)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        leading: const Icon(Icons.description_outlined, color: appBlue),
        title: Text(
          resume.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Updated ${formatUpdated(resume.updatedAt)}\n$template',
          style: const TextStyle(color: appMuted, fontSize: 12),
        ),
        trailing: trailing,
      ),
    );
  }
}
