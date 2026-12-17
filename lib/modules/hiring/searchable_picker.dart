import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Read-only field that looks like a dropdown and opens a searchable dialog.
class PickerField extends StatelessWidget {
  final String label;
  final String? hint;
  final String? value;
  final IconData? icon;
  final VoidCallback onTap;

  const PickerField({
    super.key,
    required this.label,
    required this.onTap,
    this.value,
    this.hint,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && value!.isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: icon == null ? null : Icon(icon, size: 18),
          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
        child: Text(
          hasValue ? value! : (hint ?? 'Select'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            color: hasValue ? AppColors.dark : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

String prettyLabel(String v) => v
    .split('_')
    .where((e) => e.isNotEmpty)
    .map((e) => e[0].toUpperCase() + e.substring(1))
    .join(' ');

/// Single select with search. Returns the chosen value, or null if dismissed.
Future<String?> showSearchPicker(
  BuildContext context, {
  required String title,
  required List<String> options,
  String? selected,
  String Function(String)? labelOf,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _PickerDialog(
      title: title,
      options: options,
      initial: {if (selected != null && selected.isNotEmpty) selected},
      multi: false,
      allowCustom: false,
      labelOf: labelOf,
    ),
  ).then((r) => r);
}

/// Multi select with search and optional custom entries.
/// Returns the chosen set, or null if dismissed.
Future<Set<String>?> showMultiSearchPicker(
  BuildContext context, {
  required String title,
  required List<String> options,
  required Set<String> selected,
  bool allowCustom = true,
}) {
  return showDialog<Set<String>>(
    context: context,
    builder: (_) => _PickerDialog(
      title: title,
      options: options,
      initial: selected,
      multi: true,
      allowCustom: allowCustom,
    ),
  );
}

class _PickerDialog extends StatefulWidget {
  final String title;
  final List<String> options;
  final Set<String> initial;
  final bool multi;
  final bool allowCustom;
  final String Function(String)? labelOf;

  const _PickerDialog({
    required this.title,
    required this.options,
    required this.initial,
    required this.multi,
    required this.allowCustom,
    this.labelOf,
  });

  @override
  State<_PickerDialog> createState() => _PickerDialogState();
}

class _PickerDialogState extends State<_PickerDialog> {
  final _searchCtrl = TextEditingController();
  late final Set<String> _chosen = {...widget.initial};
  String _q = '';

  String _label(String v) => widget.labelOf?.call(v) ?? v;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Cap the height so the dialog never fills the whole screen
    // and still shrinks when the keyboard is open.
    final maxH = ((media.size.height - media.viewInsets.bottom) * 0.6)
        .clamp(280.0, 520.0);

    final q = _q.trim().toLowerCase();
    final filtered = widget.options
        .where((o) => q.isEmpty || _label(o).toLowerCase().contains(q))
        .toList();
    final canAddCustom = widget.multi &&
        widget.allowCustom &&
        q.isNotEmpty &&
        !widget.options.any((o) => o.toLowerCase() == q) &&
        !_chosen.any((o) => o.toLowerCase() == q);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH, maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.dark,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchCtrl,
                autofocus: false,
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                  hintText: 'Search…',
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _q.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _q = '');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  if (canAddCustom)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.add_circle_outline,
                          color: AppColors.primary),
                      title: Text('Add "${_searchCtrl.text.trim()}"'),
                      onTap: () => setState(() {
                        _chosen.add(_searchCtrl.text.trim());
                        _searchCtrl.clear();
                        _q = '';
                      }),
                    ),
                  if (filtered.isEmpty && !canAddCustom)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('No results',
                            style: TextStyle(color: AppColors.textMuted)),
                      ),
                    ),
                  ...filtered.map((o) {
                    final on = _chosen.contains(o);
                    if (widget.multi) {
                      return CheckboxListTile(
                        dense: true,
                        value: on,
                        activeColor: AppColors.primary,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(_label(o)),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _chosen.add(o);
                          } else {
                            _chosen.remove(o);
                          }
                        }),
                      );
                    }
                    return ListTile(
                      dense: true,
                      title: Text(_label(o)),
                      trailing: on
                          ? const Icon(Icons.check_rounded,
                              color: AppColors.primary)
                          : null,
                      onTap: () => Navigator.pop(context, o),
                    );
                  }),
                ],
              ),
            ),
            if (widget.multi)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, _chosen),
                    child: Text('Done (${_chosen.length} selected)'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}