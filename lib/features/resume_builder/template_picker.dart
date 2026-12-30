import 'package:material_ui/material_ui.dart';

import '../../ui.dart';
import 'resume_model.dart';

/// A row of small page drawings, one for each template.
class TemplatePicker extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;

  const TemplatePicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, name) in resumeTemplates.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: index == selected,
              child: InkWell(
                onTap: () => onSelected(index),
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                  decoration: BoxDecoration(
                    color: index == selected
                        ? appBlue.withValues(alpha: 0.14)
                        : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      TemplateThumbnail(index, selected: index == selected),
                      const SizedBox(height: 7),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: index == selected ? Colors.white : appMuted,
                          fontWeight: index == selected
                              ? FontWeight.bold
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A small drawing of a page in one of the designs.
class TemplateThumbnail extends StatelessWidget {
  const TemplateThumbnail(this.index, {super.key, this.selected = false});

  final int index;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 62,
      height: 82,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: selected ? appBlue : appBorder,
          width: selected ? 3 : 1,
        ),
      ),
      child: switch (index) {
        1 => _modern(),
        2 => _minimal(),
        _ => _professional(),
      },
    );
  }

  static const _indigo = Color(0xFF283593);
  static const _blue = Color(0xFF1565C0);
  static const _grey = Color(0xFFBDBDBD);

  /// A stand-in for a line of text.
  Widget _line(double width, [Color color = _grey, double height = 2]) {
    return Container(
      width: width,
      height: height,
      margin: const EdgeInsets.only(bottom: 3),
      color: color,
    );
  }

  Widget _professional() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          _line(30, _indigo, 4),
          _line(36),
          _line(46, _indigo),
          for (var i = 0; i < 2; i++) ...[
            const SizedBox(height: 5),
            Align(alignment: Alignment.centerLeft, child: _line(18, _indigo)),
            _line(46),
            _line(46),
          ],
        ],
      ),
    );
  }

  Widget _modern() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 21,
          color: const Color(0xFFD6E0FA),
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (var i = 0; i < 7; i++) _line(i.isEven ? 13 : 10)],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 9, 0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _line(26, _blue, 4),
              for (var i = 0; i < 3; i++) ...[
                const SizedBox(height: 3),
                _line(16, _blue),
                _line(31),
                _line(27),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _minimal() {
    return Padding(
      padding: const EdgeInsets.all(7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _line(28, Colors.black87, 4),
          for (var i = 0; i < 2; i++) ...[
            const SizedBox(height: 5),
            _line(48, _grey, 1),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _line(10, Colors.black54),
                const SizedBox(width: 5),
                Column(children: [_line(33), _line(33), _line(33)]),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
