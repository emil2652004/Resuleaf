import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../ui.dart';
import '../billing/billing_service.dart';
import '../billing/pro_screen.dart';
import 'ai_prefs.dart';
import 'ai_service.dart';

const aiPrivacyNotice =
    'AI features send the text of your resume, and any job description you '
    'paste, to our server and on to Google Gemini, an AI service. The name, '
    'contact fields and custom section are not passed on to Google, except '
    'when you upload a file, which is read as a whole. Our server does not '
    'keep your text.\n\n'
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
  bool aiLimitReached = false;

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
    var limitReached = false;
    try {
      result = await request(ai);
    } on AiFailure catch (e) {
      error = e.message;
      limitReached = e.limitReached;
    }
    if (!mounted) return null;
    setState(() {
      aiBusy = false;
      aiError = error;
      aiLimitReached = limitReached;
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
            const CircularProgressIndicator(),
            const SizedBox(height: 14),
            Text(label, style: const TextStyle(color: appMuted)),
          ],
        ),
      ),
    );
  }
}

class AiErrorText extends StatelessWidget {
  const AiErrorText(this.message, {super.key, this.limitReached = false});

  final String message;

  /// Offers Pro, if it can be bought.
  final bool limitReached;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    final billing = context.watch<BillingService>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Semantics(
        liveRegion: true,
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          borderColor: color.withValues(alpha: 0.35),
          child: Row(
            children: [
              Icon(Icons.error_outline, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(message, style: TextStyle(color: color)),
                ),
              ),
              if (limitReached && billing.available && !billing.isPro)
                TextButton(
                  onPressed: () => openPro(context),
                  child: const Text('See Pro'),
                ),
            ],
          ),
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
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  Text(
                    '${usage.used} of ${usage.limit} AI uses this month',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: appMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  // The text already says it.
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 160,
                      child: LinearProgressIndicator(
                        value: usage.limit > 0
                            ? (usage.used / usage.limit).clamp(0.0, 1.0)
                            : 1,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(3),
                        backgroundColor: appBorder,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

/// A titled box for one part of an AI answer.
class AiCard extends StatelessWidget {
  const AiCard({
    super.key,
    required this.title,
    required this.icon,
    this.color = appBlue,
    required this.children,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconBadge(icon, color: color, size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A small heading with text under it. A [suggestion] stands out from the
/// text it would replace.
class LabeledText extends StatelessWidget {
  const LabeledText(
    this.label,
    this.text, {
    super.key,
    this.suggestion = false,
  });

  final String label, text;
  final bool suggestion;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: suggestion ? appBlue.withValues(alpha: 0.1) : appField,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: suggestion ? appBlue.withValues(alpha: 0.4) : appBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: TextStyle(
              color: suggestion ? appLink : appMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text.trim().isEmpty ? '(empty)' : text,
            style: TextStyle(color: suggestion ? null : appMuted, height: 1.45),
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
