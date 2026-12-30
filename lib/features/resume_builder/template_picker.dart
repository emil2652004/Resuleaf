import 'package:material_ui/material_ui.dart';

import '../../ui.dart';
import 'resume_model.dart';

/// A row of small page drawings, one for each template. It scrolls sideways.
class TemplatePicker extends StatefulWidget {
  final int selected;
  final ValueChanged<int> onSelected;

  /// Marks the templates that need Pro.
  final bool showLocks;

  const TemplatePicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.showLocks = false,
  });

  @override
  State<TemplatePicker> createState() => _TemplatePickerState();
}

class _TemplatePickerState extends State<TemplatePicker> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(TemplatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected != widget.selected) _reveal();
  }

  /// Scrolls to the selected template, which may be off the screen.
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final item = _selectedKey.currentContext;
    if (item == null) return;
    Scrollable.ensureVisible(
      item,
      alignment: 0.5,
      duration: const Duration(milliseconds: 200),
    );
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          for (final (index, name) in resumeTemplates.indexed)
            _item(index, name),
        ],
      ),
    );
  }

  Widget _item(int index, String name) {
    final selected = index == widget.selected;
    final locked = widget.showLocks && isProTemplate(index);
    return Semantics(
      key: selected ? _selectedKey : null,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () => widget.onSelected(index),
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 90,
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
          decoration: BoxDecoration(
            color: selected ? appBlue.withValues(alpha: 0.14) : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Stack(
                children: [
                  TemplateThumbnail(index, selected: selected),
                  if (locked)
                    const Positioned(right: 5, bottom: 5, child: _ProBadge()),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: selected ? Colors.white : appMuted,
                  fontWeight: selected ? FontWeight.bold : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: const BoxDecoration(
        color: appBackground,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.lock,
        size: 12,
        color: appAmber,
        semanticLabel: 'Needs Pro',
      ),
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
        1 => _sidebar(const Color(0xFFD9E5FC), _grey, _blue, _blue),
        2 => _minimal(),
        3 => _executive(),
        4 => _sidebar(_slate, const Color(0xFF8A98A8), _slate, _slate),
        5 => _timeline(),
        6 => _sidebar(
          const Color(0xFFFFE9E3),
          const Color(0xFFDDB5AB),
          Colors.black87,
          _coral,
          onRight: true,
        ),
        7 => _emerald(),
        _ => _professional(),
      },
    );
  }

  static const _indigo = Color(0xFF27346B);
  static const _blue = Color(0xFF1D56C9);
  static const _navy = Color(0xFF14233F);
  static const _gold = Color(0xFFC29A4B);
  static const _slate = Color(0xFF263140);
  static const _teal = Color(0xFF0F766E);
  static const _coral = Color(0xFFE4573D);
  static const _green = Color(0xFF047857);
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
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: 2),
            Align(alignment: Alignment.centerLeft, child: _line(18, _indigo)),
            _line(46, _indigo, 1),
            _line(46),
          ],
        ],
      ),
    );
  }

  Widget _sidebar(
    Color fill,
    Color fillLines,
    Color name,
    Color accent, {
    bool onRight = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      textDirection: onRight ? TextDirection.rtl : TextDirection.ltr,
      children: [
        Container(
          width: 21,
          color: fill,
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 7; i++) _line(i.isEven ? 13 : 10, fillLines),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 9, 5, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _line(26, name, 4),
              for (var i = 0; i < 3; i++) ...[
                const SizedBox(height: 3),
                _line(16, accent),
                _line(31),
                _line(27),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _executive() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 22,
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 0),
          decoration: const BoxDecoration(
            color: _navy,
            border: Border(bottom: BorderSide(color: _gold, width: 2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_line(28, Colors.white, 4), _line(38, _grey, 1)],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(7, 5, 7, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 3; i++) ...[
                _line(18, _navy),
                _line(8, _gold, 1),
                _line(46),
                const SizedBox(height: 2),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _timeline() {
    return Padding(
      padding: const EdgeInsets.all(7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _line(28, Colors.black87, 4),
          _line(48, _teal),
          const SizedBox(height: 3),
          for (var i = 0; i < 3; i++)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 9,
                  height: 16,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 2,
                        child: Container(
                          width: 1,
                          height: 16,
                          color: const Color(0xFFB5DAD5),
                        ),
                      ),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: _teal,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_line(20, Colors.black54), _line(37), _line(32)],
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _emerald() {
    return Padding(
      padding: const EdgeInsets.all(7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_line(24, Colors.black87, 4), _line(30, _grey, 1)],
              ),
            ],
          ),
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: 2),
            Container(
              width: 48,
              height: 6,
              margin: const EdgeInsets.only(bottom: 3),
              padding: const EdgeInsets.only(left: 2, top: 2),
              color: const Color(0xFFD3EDE2),
              alignment: Alignment.topLeft,
              child: Container(width: 16, height: 2, color: _green),
            ),
            _line(44),
          ],
        ],
      ),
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
