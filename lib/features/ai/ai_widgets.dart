import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../resume_builder/resume_builder_screen.dart';
import 'ai_prefs.dart';
import 'ai_service.dart';

const Color appBorder = Color(0xFF252E48);
const Color appGreen = Color(0xFF28D49B);
const Color appAmber = Color(0xFFFFB45E);

const aiPrivacyNotice =
    'AI features send the text of your resume, and any job description you '
    'paste, to our server and on to Google Gemini, an AI service. The name '
    'and contact fields are not passed on to Google, except when you upload '
    'a file, which is read as a whole. Our server does not keep your text.\n\n'
    'AI can make mistakes. Check every suggestion before you use it.';

/// Shows the privacy notice before the first use of AI. Returns false if the
/// user does not agree.
Future<bool> confirmAiNotice(BuildContext context) async {
  final prefs = context.read<AiPrefs>();
  if (await prefs.noticeAccepted()) return true;
  if (!context.mounted) return false;

  final accepted = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      backgroundColor: appSurface,
      scrollable: true,
      title: const Text('Before you use AI'),
      content: const Text(aiPrivacyNotice),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Not now'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Agree and continue'),
        ),
      ],
    ),
  );
  if (accepted != true) return false;
  await prefs.acceptNotice();
  return true;
}

/// For screens that wait for the AI: keeps track of progress and errors.
mixin AiRequestState<W extends StatefulWidget> on State<W> {
  bool aiBusy = false;
  String? aiError;

  /// Returns null if [request] failed or the screen has been closed.
  Future<T?> runAi<T extends Object>(
    Future<T> Function(AiService ai) request,
  ) async {
    final ai = context.read<AiService>();
    setState(() {
      aiBusy = true;
      aiError = null;
    });
    T? result;
    String? error;
    try {
      result = await request(ai);
    } on AiFailure catch (e) {
      error = e.message;
    }
    if (!mounted) return null;
    setState(() {
      aiBusy = false;
      aiError = error;
    });
    return result;
  }
}

class AiProgress extends StatelessWidget {
  const AiProgress(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Column(
          children: [
            const CircularProgressIndicator(color: appBlue),
            const SizedBox(height: 14),
            Text(label, style: const TextStyle(color: appMuted)),
          ],
        ),
      ),
    );
  }
}

class AiErrorText extends StatelessWidget {
  const AiErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Icon(Icons.error_outline, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: TextStyle(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

/// "3 of 10 AI uses this month", once known.
class AiUsageText extends StatelessWidget {
  const AiUsageText({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: context.read<AiService>().usage,
      builder: (context, usage, _) => usage == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                '${usage.used} of ${usage.limit} AI uses this month',
                textAlign: TextAlign.center,
                style: const TextStyle(color: appMuted, fontSize: 12),
              ),
            ),
    );
  }
}

/// A titled box for one part of an AI answer.
class AiCard extends StatelessWidget {
  const AiCard({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: appBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

/// A small heading with text under it.
class LabeledText extends StatelessWidget {
  const LabeledText(this.label, this.text, {super.key, this.muted = false});

  final String label, text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: appMuted, fontSize: 12)),
          const SizedBox(height: 4),
          SelectableText(
            text.trim().isEmpty ? '(empty)' : text,
            style: TextStyle(color: muted ? appMuted : null, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class KeywordChips extends StatelessWidget {
  const KeywordChips(this.words, {super.key, required this.color});

  final List<String> words;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final word in words)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(word, style: TextStyle(color: color, fontSize: 13)),
          ),
      ],
    );
  }
}

/// The main button of an AI screen.
class AiButton extends StatelessWidget {
  const AiButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: appBlue,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }
}
