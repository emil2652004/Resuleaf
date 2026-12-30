import 'package:material_ui/material_ui.dart';

import '../resume_builder/resume_builder_screen.dart';
import 'ai_service.dart';
import 'ai_widgets.dart';

/// Offers an AI rewrite of the text in [controller], and undoes it.
class AiImproveButton extends StatefulWidget {
  const AiImproveButton({
    super.key,
    required this.controller,
    required this.request,
    this.problem,
    this.emptyLabel = 'Improve with AI',
  });

  final TextEditingController controller;
  final Future<String> Function(AiService ai) request;

  /// Why the AI cannot be asked yet, or null if it can.
  final String? Function()? problem;

  /// The button's label while the field is empty.
  final String emptyLabel;

  @override
  State<AiImproveButton> createState() => _AiImproveButtonState();
}

class _AiImproveButtonState extends State<AiImproveButton> {
  String? _before;
  String? _accepted;

  Future<void> _improve() async {
    FocusScope.of(context).unfocus();
    final problem = widget.problem?.call();
    if (problem != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(problem), behavior: SnackBarBehavior.floating),
      );
      return;
    }
    if (!await confirmAiNotice(context) || !mounted) return;

    final original = widget.controller.text;
    final accepted = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: appBackground,
      builder: (_) =>
          _SuggestionSheet(original: original, request: widget.request),
    );
    if (accepted == null || !mounted) return;
    setState(() {
      _before = original;
      _accepted = accepted;
    });
    widget.controller.text = accepted;
  }

  void _undo() {
    widget.controller.text = _before!;
    setState(() => _before = _accepted = null);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final text = widget.controller.text;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: _improve,
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: Text(
                  text.trim().isEmpty ? widget.emptyLabel : 'Improve with AI',
                ),
              ),
              // Gone once the text is edited: undoing would lose those edits.
              if (_before != null && text == _accepted)
                TextButton.icon(
                  onPressed: _undo,
                  icon: const Icon(Icons.undo, size: 18),
                  label: const Text('Undo'),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Closes with the suggestion if the user accepts it.
class _SuggestionSheet extends StatefulWidget {
  const _SuggestionSheet({required this.original, required this.request});

  final String original;
  final Future<String> Function(AiService ai) request;

  @override
  State<_SuggestionSheet> createState() => _SuggestionSheetState();
}

class _SuggestionSheetState extends State<_SuggestionSheet>
    with AiRequestState {
  String? _suggestion;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  Future<void> _ask() async {
    final suggestion = await runAi(widget.request);
    // After an error the earlier suggestion can still be accepted.
    if (suggestion != null) setState(() => _suggestion = suggestion);
  }

  @override
  Widget build(BuildContext context) {
    final suggestion = _suggestion;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'AI suggestion',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LabeledText('Your text', widget.original, muted: true),
                  if (aiBusy)
                    const AiProgress('Writing…')
                  else if (suggestion != null)
                    LabeledText('Suggestion', suggestion),
                  if (aiError != null)
                    AiErrorText(aiError!, limitReached: aiLimitReached),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (suggestion != null && !aiBusy)
            AppButton(
              label: 'Accept',
              icon: Icons.check,
              onPressed: () => Navigator.pop(context, suggestion),
            ),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Dismiss'),
                ),
              ),
              Expanded(
                child: TextButton(
                  onPressed: aiBusy ? null : _ask,
                  child: const Text('Retry'),
                ),
              ),
            ],
          ),
          const AiUsageText(),
        ],
      ),
    );
  }
}
