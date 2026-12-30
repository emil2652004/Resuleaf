import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../billing/pro_screen.dart';
import '../../ui.dart';
import '../resume_builder/resume_model.dart';
import 'resume_actions.dart';
import 'resume_list_notifier.dart';
import 'resume_tile.dart';

enum _Action { open, edit, rename, duplicate, delete }

/// The Resumes tab.
class ResumesScreen extends StatelessWidget {
  const ResumesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notifier = context.watch<ResumeListNotifier>();
    final resumes = notifier.resumes;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 16, 14),
          child: PageHeading(
            'My Resumes',
            subtitle: resumes.isEmpty
                ? null
                : 'Tap one to preview and share it.',
            trailing: IconButton.filled(
              tooltip: 'New resume',
              onPressed: () => openResumeBuilder(context),
              icon: const Icon(Icons.add),
            ),
          ),
        ),
        if (notifier.syncFailed)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
              borderColor: appAmber.withValues(alpha: 0.35),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off_outlined, color: appAmber),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Not synced. Your resumes are saved on this device.',
                      style: TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ),
                  TextButton(
                    onPressed: notifier.isSyncing ? null : notifier.sync,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: notifier.isLoading || (resumes.isEmpty && notifier.isSyncing)
              ? const Center(child: CircularProgressIndicator())
              : notifier.loadFailed
              ? _message(
                  Icons.error_outline,
                  'Could not load your resumes',
                  'Your saved files have not been changed.',
                  'Try again',
                  notifier.load,
                )
              : resumes.isEmpty
              ? _message(
                  Icons.description_outlined,
                  'No resumes yet',
                  'Your created resumes will appear here.',
                  'Create your first resume',
                  () => openResumeBuilder(context),
                )
              : RefreshIndicator(
                  onRefresh: notifier.sync,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: resumes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, index) => _row(context, resumes[index]),
                  ),
                ),
        ),
      ],
    );
  }

  /// [context] is the screen's, which outlives a row that gets deleted.
  Widget _row(BuildContext context, ResumeData resume) {
    return Dismissible(
      key: ValueKey(resume.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context, resume),
      onDismissed: (_) => _delete(context, resume),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      child: ResumeTile(
        resume: resume,
        onTap: () => openResumePreview(context, resume),
        trailing: PopupMenuButton<_Action>(
          tooltip: 'Resume actions',
          onSelected: (action) => _perform(context, action, resume),
          itemBuilder: (_) => const [
            PopupMenuItem(value: _Action.open, child: Text('Open preview')),
            PopupMenuItem(value: _Action.edit, child: Text('Edit')),
            PopupMenuItem(value: _Action.rename, child: Text('Rename')),
            PopupMenuItem(value: _Action.duplicate, child: Text('Duplicate')),
            PopupMenuItem(value: _Action.delete, child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  Future<void> _perform(
    BuildContext context,
    _Action action,
    ResumeData resume,
  ) async {
    final notifier = context.read<ResumeListNotifier>();
    final messenger = ScaffoldMessenger.of(context);

    switch (action) {
      case _Action.open:
        await openResumePreview(context, resume);
      case _Action.edit:
        await openResumeBuilder(context, existing: resume);
      case _Action.rename:
        var title = resume.title;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: const Text('Rename resume'),
            content: TextFormField(
              initialValue: title,
              autofocus: true,
              maxLength: 60,
              onChanged: (value) => title = value,
              onFieldSubmitted: (_) => Navigator.pop(dialog, true),
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Rename'),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await runStorageAction(
            messenger,
            () => notifier.rename(resume.id, title),
          );
        }
      case _Action.duplicate:
        if (!await ensureRoomForResume(context)) return;
        await runStorageAction(messenger, () => notifier.duplicate(resume.id));
      case _Action.delete:
        if (await _confirmDelete(context, resume) && context.mounted) {
          await _delete(context, resume);
        }
    }
  }

  Future<bool> _confirmDelete(BuildContext context, ResumeData resume) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete resume?'),
        content: Text('"${resume.title}" will be permanently deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _delete(BuildContext context, ResumeData resume) {
    final notifier = context.read<ResumeListNotifier>();
    return runStorageAction(
      ScaffoldMessenger.of(context),
      () => notifier.delete(resume.id),
    );
  }

  Widget _message(
    IconData icon,
    String title,
    String text,
    String button,
    VoidCallback onPressed,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: EmptyState(
          icon: icon,
          title: title,
          text: text,
          button: button,
          onPressed: onPressed,
        ),
      ),
    );
  }
}
