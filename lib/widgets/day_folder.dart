import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/item.dart';
import 'item_visuals.dart';
import 'ui.dart';

/// مجلد بيجمع حاجات اليوم الواحد، وبيعرض ملخص باللي جواه.
class DayFolder extends StatefulWidget {
  const DayFolder({
    super.key,
    required this.title,
    required this.items,
    required this.children,
    required this.accent,
    this.subtitle,
    this.initiallyExpanded = false,
    this.action,
  });

  final String title;
  final String? subtitle;
  final List<Item> items;
  final List<Widget> children;
  final Color accent;
  final bool initiallyExpanded;
  final Widget? action;

  @override
  State<DayFolder> createState() => _DayFolderState();
}

class _DayFolderState extends State<DayFolder> {
  late bool _open = widget.initiallyExpanded;

  String get _summary {
    final names = <String>[];
    for (final i in widget.items) {
      final n = i.quantity > 1 ? '${i.name} ×${i.quantity}' : i.name;
      if (!names.contains(n)) names.add(n);
    }
    if (names.length <= 3) return names.join('، ');
    final more = names.length - 3;
    return '${names.take(3).join('، ')} ${more == 1 ? 'وحاجة كمان' : 'و $more كمان'}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = widget.accent;
    final preview = widget.items.take(4).toList();

    return SoftCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _open = !_open);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                            _open
                                ? Icons.folder_open_rounded
                                : Icons.folder_rounded,
                            color: accent,
                            size: 26),
                      ),
                      PositionedDirectional(
                        top: -6,
                        end: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: scheme.surfaceContainerLow, width: 2),
                          ),
                          child: Text('${widget.items.length}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.title,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700)),
                        if (widget.subtitle != null)
                          Text(widget.subtitle!,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            SizedBox(
                              width: 18.0 * preview.length + 8,
                              height: 26,
                              child: Stack(
                                children: [
                                  for (var i = 0; i < preview.length; i++)
                                    PositionedDirectional(
                                      start: 18.0 * i,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(9),
                                          border: Border.all(
                                              color:
                                                  scheme.surfaceContainerLow,
                                              width: 1.5),
                                        ),
                                        child: ItemAvatar(
                                          name: preview[i].name,
                                          photo: preview[i].photo,
                                          size: 24,
                                          onTap: () => setState(
                                              () => _open = !_open),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _summary,
                                maxLines: 2,
                                style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.35,
                                    color: scheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? .5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.expand_more_rounded,
                        color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.action != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: widget.action!,
                          ),
                        for (final (i, c) in widget.children.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          c,
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
