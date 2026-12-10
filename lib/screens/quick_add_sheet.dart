import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../widgets/common.dart';
import '../widgets/fmt.dart';
import '../widgets/item_visuals.dart';

/// شاشة تسجيل الدخول السريع: تختار كذا حاجة مرة واحدة.
Future<void> showQuickAdd(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const QuickAddSheet(),
  );
}

class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({super.key});

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  static const _starter = [
    'لابتوب',
    'شاحن',
    'موبايل',
    'سماعة',
    'شنطة',
    'مفاتيح',
    'محفظة',
    'باور بانك',
  ];

  final _text = TextEditingController();
  final _focus = FocusNode();
  final List<String> _custom = [];
  final Set<String> _selected = {};
  DateTime? _entryAt;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _addTyped() {
    final name = _text.text.trim();
    if (name.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (!_custom.contains(name)) _custom.insert(0, name);
      _selected.add(name);
      _text.clear();
    });
    _focus.requestFocus();
  }

  Future<void> _save() async {
    final pending = _text.text.trim();
    if (pending.isNotEmpty) _addTyped();
    if (_selected.isEmpty) return;
    setState(() => _saving = true);
    final store = AppScope.of(context).store;
    final names = [
      ..._custom.where(_selected.contains),
      ..._selected.where((n) => !_custom.contains(n)),
    ];
    final added = await store.addMany(names, entryAt: _entryAt);
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(added.length == 1
          ? 'اتسجل دخول "${added.first.name}"'
          : 'اتسجل دخول ${added.length} حاجات'),
      action: SnackBarAction(
        label: 'تراجع',
        onPressed: () => store.deleteMany(added.map((e) => e.id)),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).store;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final insideNames = store.inside.map((e) => e.name).toSet();
    final frequent = store.frequentNames;
    final suggestions = [
      ...frequent,
      ..._starter.where((s) => !frequent.contains(s)),
    ];
    final chips = <String>[
      ..._custom,
      ...suggestions.where(
          (n) => !_custom.contains(n) && !insideNames.contains(n)),
    ].take(24).toList();

    final count = _selected.length;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('تسجيل دخول متعلقات', style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text('اختار الحاجات اللي معاك، أو اكتب حاجة جديدة',
                      style: text.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _text,
                    focusNode: _focus,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addTyped(),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'اسم الحاجة...',
                      prefixIcon: const Icon(Icons.edit_outlined),
                      suffixIcon: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: IconButton.filled(
                          onPressed:
                              _text.text.trim().isEmpty ? null : _addTyped,
                          icon: const Icon(Icons.add),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Icon(Icons.bolt_rounded,
                          size: 18, color: scheme.primary),
                      const SizedBox(width: 4),
                      Text('اختيار سريع',
                          style: text.labelLarge
                              ?.copyWith(color: scheme.primary)),
                      const Spacer(),
                      if (count > 0)
                        TextButton(
                          onPressed: () => setState(_selected.clear),
                          child: const Text('إلغاء الاختيار'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final name in chips)
                        _SelectChip(
                          name: name,
                          photo: store.latestPhotoFor(name),
                          selected: _selected.contains(name),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              if (!_selected.remove(name)) _selected.add(name);
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Material(
                    color: scheme.surfaceContainerHighest.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(14),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      leading: Icon(Icons.schedule_rounded,
                          color: scheme.primary),
                      title: const Text('وقت الدخول',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(_entryAt == null
                          ? 'دلوقتي (${Fmt.time(DateTime.now())})'
                          : Fmt.dateTime(_entryAt!)),
                      trailing: const Icon(Icons.chevron_left_rounded),
                      onTap: () async {
                        final d = await pickDateTime(
                            context, _entryAt ?? DateTime.now());
                        if (d != null) setState(() => _entryAt = d);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton.icon(
                onPressed: (count == 0 && _text.text.trim().isEmpty) || _saving
                    ? null
                    : _save,
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56)),
                icon: const Icon(Icons.login_rounded),
                label: Text(count <= 1
                    ? 'تسجيل الدخول'
                    : 'تسجيل دخول $count حاجات'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectChip extends StatelessWidget {
  const _SelectChip(
      {required this.name,
      required this.selected,
      required this.onTap,
      this.photo});

  final String name;
  final String? photo;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final v = ItemVisual.of(name);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? scheme.primary : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected)
                Icon(Icons.check_circle_rounded,
                    size: 20, color: scheme.onPrimary)
              else if (AppScope.of(context).photos.file(photo) != null)
                ItemAvatar(name: name, photo: photo, size: 22, onTap: onTap)
              else
                Icon(v.icon, size: 18, color: v.color),
              const SizedBox(width: 6),
              Text(name,
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: selected ? scheme.onPrimary : scheme.onSurface)),
            ],
          ),
        ),
      ),
    );
  }
}
