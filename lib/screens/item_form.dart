import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../models/item.dart';
import '../widgets/common.dart';
import '../widgets/fmt.dart';
import '../widgets/item_visuals.dart';

/// يفتح شاشة إضافة عنصر جديد أو تعديل عنصر موجود.
Future<void> showItemForm(BuildContext context, {Item? item}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => ItemForm(item: item),
  );
}

class ItemForm extends StatefulWidget {
  const ItemForm({super.key, this.item});

  final Item? item;

  @override
  State<ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<ItemForm> {
  late final TextEditingController _name;
  late final TextEditingController _notes;
  final _nameFocus = FocusNode();
  late int _qty;
  late DateTime _entry;
  DateTime? _exit;
  bool _entryEdited = false;
  int _addedCount = 0;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    _name = TextEditingController(text: i?.name ?? '');
    _notes = TextEditingController(text: i?.notes ?? '');
    _qty = i?.quantity ?? 1;
    _entry = i?.entryAt ?? DateTime.now();
    _exit = i?.exitAt;
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _save({bool another = false}) async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final store = AppScope.of(context).store;
    if (_isEdit) {
      if (_exit != null && _exit!.isBefore(_entry)) {
        showSnack(context, 'وقت الخروج لازم يكون بعد وقت الدخول', error: true);
        return;
      }
      final updated = widget.item!.copy()
        ..name = name
        ..quantity = _qty
        ..notes = _notes.text.trim()
        ..entryAt = _entry
        ..exitAt = _exit;
      await store.update(updated);
      if (mounted) Navigator.pop(context);
      return;
    }
    await store.add(
      name: name,
      quantity: _qty,
      notes: _notes.text.trim(),
      entryAt: _entryEdited ? _entry : DateTime.now(),
    );
    if (!mounted) return;
    if (another) {
      setState(() {
        _addedCount++;
        _name.clear();
        _notes.clear();
        _qty = 1;
      });
      _nameFocus.requestFocus();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final insideNames = scope.store.inside.map((e) => e.name).toSet();
    final suggestions = _isEdit
        ? const <String>[]
        : scope.store.frequentNames
            .where((n) => !insideNames.contains(n))
            .where((n) =>
                _name.text.trim().isEmpty || n.contains(_name.text.trim()))
            .take(12)
            .toList();
    final canSave = _name.text.trim().isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_isEdit ? 'تعديل' : 'تسجيل متعلقات داخلة',
                style: text.titleMedium),
            if (_addedCount > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('اتسجل $_addedCount — كمّل اللي بعده',
                    style: TextStyle(color: scheme.primary)),
              ),
            if (_isEdit && scope.photos.supported) ...[
              const SizedBox(height: 14),
              _PhotoBox(item: widget.item!),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              focusNode: _nameFocus,
              autofocus: !_isEdit,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(another: !_isEdit),
              decoration: const InputDecoration(
                labelText: 'اسم الحاجة',
                hintText: 'مثلاً: لابتوب، شاحن، شنطة...',
                prefixIcon: Icon(Icons.inventory_2_outlined),
              ),
            ),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('من اللي سجلته قبل كده:',
                  style: text.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in suggestions)
                    ActionChip(
                      label: Text(s),
                      avatar: const Icon(Icons.history, size: 18),
                      onPressed: () {
                        _name.text = s;
                        _name.selection =
                            TextSelection.collapsed(offset: s.length);
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Text('العدد', style: text.titleSmall),
                const Spacer(),
                IconButton.filledTonal(
                  onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                  icon: const Icon(Icons.remove),
                ),
                SizedBox(
                  width: 48,
                  child: Text('$_qty',
                      textAlign: TextAlign.center, style: text.titleLarge),
                ),
                IconButton.filledTonal(
                  onPressed: () => setState(() => _qty++),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              maxLines: 2,
              minLines: 1,
              decoration: const InputDecoration(
                labelText: 'ملاحظات (اختياري)',
                hintText: 'لون، ماركة، رقم سيريال...',
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 8),
            _DateTile(
              icon: Icons.login_rounded,
              label: 'وقت الدخول',
              value: (_isEdit || _entryEdited)
                  ? Fmt.dateTime(_entry)
                  : 'دلوقتي (${Fmt.time(DateTime.now())})',
              onTap: () async {
                final d = await pickDateTime(context, _entry);
                if (d != null) {
                  setState(() {
                    _entry = d;
                    _entryEdited = true;
                  });
                }
              },
            ),
            if (_exit != null)
              _DateTile(
                icon: Icons.logout_rounded,
                label: 'وقت الخروج',
                value: Fmt.dateTime(_exit!),
                onTap: () async {
                  final d = await pickDateTime(context, _exit!);
                  if (d != null) setState(() => _exit = d);
                },
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: canSave ? () => _save() : null,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              icon: const Icon(Icons.check),
              label: Text(_isEdit ? 'حفظ التعديل' : 'تسجيل',
                  style: const TextStyle(fontSize: 16)),
            ),
            if (!_isEdit) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: canSave ? () => _save(another: true) : null,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                icon: const Icon(Icons.playlist_add),
                label: const Text('تسجيل وإضافة حاجة تانية'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile(
      {required this.icon,
      required this.label,
      required this.value,
      required this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
      trailing: const Icon(Icons.edit_calendar_outlined),
      onTap: onTap,
    );
  }
}

class _PhotoBox extends StatelessWidget {
  const _PhotoBox({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: scope.store,
      builder: (context, _) {
        final current = scope.store.all
            .where((i) => i.id == item.id)
            .firstOrNull;
        final file = scope.photos.file(current?.photo);
        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => editItemPhoto(context, current ?? item),
          child: Container(
            height: 150,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: .5),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: file == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_a_photo_outlined,
                          size: 34, color: scheme.primary),
                      const SizedBox(height: 6),
                      Text('إضافة صورة',
                          style: TextStyle(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700)),
                    ],
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(file, fit: BoxFit.cover, cacheWidth: 900),
                      PositionedDirectional(
                        bottom: 8,
                        end: 8,
                        child: FilledButton.tonalIcon(
                          onPressed: () =>
                              editItemPhoto(context, current ?? item),
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('تغيير'),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
