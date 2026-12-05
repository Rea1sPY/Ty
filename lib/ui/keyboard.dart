import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../game/models.dart';

const faRows = [
  ['ض', 'ص', 'ث', 'ق', 'ف', 'غ', 'ع', 'ه', 'خ', 'ح', 'ج'],
  ['ش', 'س', 'ی', 'ب', 'ل', 'ا', 'ت', 'ن', 'م', 'ک', 'گ'],
  ['ظ', 'ط', 'ز', 'ر', 'ذ', 'د', 'پ', 'و', 'چ', 'ژ', 'آ'],
];

const enRows = [
  ['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'],
  ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'],
  ['z', 'x', 'c', 'v', 'b', 'n', 'm'],
];

List<List<String>> rowsFor(Lang l) => l == Lang.fa ? faRows : enRows;

/// In-game keyboard. It is drawn by the game so both layouts always exist,
/// whatever keyboards are installed on the phone. Keys fire on touch-down.
class TypeKeyboard extends StatelessWidget {
  const TypeKeyboard({super.key, required this.lang, required this.onKey, required this.onCancel});
  final Lang lang;
  final void Function(String) onKey;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final rows = rowsFor(lang);
    final maxKeys = lang == Lang.fa ? 11 : 10;
    return Directionality(
      textDirection: lang == Lang.fa ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xEE0A1230), Color(0xFF060B1E)]),
          border: Border(top: BorderSide(color: Color(0x33FFFFFF))),
        ),
        child: LayoutBuilder(builder: (context, box) {
          const gap = 4.0;
          final kw = ((box.maxWidth - 8) - gap * (maxKeys - 1)) / maxKeys;
          final kh = (kw * 1.5).clamp(38.0, 50.0).toDouble();
          return Column(mainAxisSize: MainAxisSize.min, children: [
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: gap),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (final k in row)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: gap / 2),
                      child: _Key(label: k, width: kw, height: kh, onKey: onKey),
                    ),
                ]),
              ),
            Directionality(
              textDirection: TextDirection.rtl,
              child: _CancelKey(onCancel: onCancel),
            ),
          ]);
        }),
      ),
    );
  }
}

class _Key extends StatefulWidget {
  const _Key({required this.label, required this.width, required this.height, required this.onKey});
  final String label;
  final double width;
  final double height;
  final void Function(String) onKey;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) {
          setState(() => _down = true);
          widget.onKey(widget.label);
        },
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 70),
          width: widget.width,
          height: widget.height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _down ? const [Color(0xFF22D8FF), Color(0xFF2B6CFF)] : const [Color(0xFF26356B), Color(0xFF18234B)],
            ),
            border: Border.all(color: _down ? Colors.white54 : const Color(0x33FFFFFF)),
            boxShadow: _down ? null : const [BoxShadow(color: Colors.black38, blurRadius: 2, offset: Offset(0, 2))],
          ),
          child: Text(widget.label, style: ts(widget.width > 30 ? 19 : 16, w: FontWeight.w700, color: Colors.white, h: 1.0)),
        ),
      );
}

class _CancelKey extends StatelessWidget {
  const _CancelKey({required this.onCancel});
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => onCancel(),
        child: Container(
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            color: const Color(0x33FF4D67),
            border: Border.all(color: const Color(0x55FF4D67)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.backspace_outlined, size: 16, color: Color(0xFFFFB3BF)),
            const SizedBox(width: 8),
            Text('لغو هدف', style: ts(12, color: const Color(0xFFFFB3BF), w: FontWeight.w700)),
          ]),
        ),
      );
}
