import 'package:material_ui/material_ui.dart';

import '../../domain/marked_text.dart';

/// Teks dengan bagian `**penting**` ditebalkan.
class MarkedText extends StatelessWidget {
  const MarkedText(
    this.text, {
    super.key,
    this.rtl = false,
    this.style,
    this.textAlign,
  });
  final String text;
  final bool rtl;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (final (part, bold) in boldParts(text))
          TextSpan(
            text: part,
            style: bold ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
      ],
    ),
    style: style ?? Theme.of(context).textTheme.bodyLarge,
    textAlign: textAlign,
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  );
}
