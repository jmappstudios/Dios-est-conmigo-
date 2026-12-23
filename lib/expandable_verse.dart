import 'package:flutter/material.dart';

/// Keep the reading card compact, but never hide a long verse permanently.
class ExpandableVerse extends StatefulWidget {
  const ExpandableVerse(this.verse, {super.key, required this.style});

  final String verse;
  final TextStyle style;

  @override
  State<ExpandableVerse> createState() => _ExpandableVerseState();
}

class _ExpandableVerseState extends State<ExpandableVerse> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = DefaultTextStyle.of(context).style.merge(widget.style);
      final painter = TextPainter(
        text: TextSpan(text: widget.verse, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 5,
      )..layout(maxWidth: constraints.maxWidth);
      final canExpand = painter.didExceedMaxLines;
      painter.dispose();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.verse, style: widget.style,
            maxLines: expanded ? null : 5,
            overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis),
          if (canExpand)
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xffffe1a6),
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
              ),
              onPressed: () => setState(() => expanded = !expanded),
              icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
              label: Text(expanded ? 'Mostrar menos' : 'Leer versículo completo'),
            ),
        ],
      );
    },
  );
}
