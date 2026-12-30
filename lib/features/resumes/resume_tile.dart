import 'package:material_ui/material_ui.dart';

import '../../ui.dart';
import '../resume_builder/resume_model.dart';
import '../resume_builder/template_picker.dart';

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
    final template = resume.templateIndex.clamp(0, resumeTemplates.length - 1);

    return AppTile(
      onTap: onTap,
      leading: SizedBox(
        width: 44,
        height: 58,
        child: FittedBox(child: TemplateThumbnail(template)),
      ),
      title: resume.title,
      titleLines: 2,
      subtitle: 'Updated ${formatUpdated(resume.updatedAt)}',
      below: AppPill(resumeTemplates[template]),
      trailing: trailing,
    );
  }
}
