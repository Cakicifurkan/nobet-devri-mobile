// P-7.1 – Liste süzgeçleri
import 'package:flutter/material.dart';

import '../../core/theme.dart';

class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding:
              const EdgeInsets.symmetric(horizontal: Gap.l, vertical: Gap.xs),
          child: Row(spacing: Gap.s, children: children),
        ),
      );
}

/// Seçiliyken seçimi gösteren, "Hepsi" ile temizlenen süzgeç.
class FilterMenu<T extends Object> extends StatelessWidget {
  const FilterMenu({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => MenuAnchor(
        menuChildren: [
          MenuItemButton(
              onPressed: () => onChanged(null), child: const Text('Hepsi')),
          for (final entry in options.entries)
            MenuItemButton(
                onPressed: () => onChanged(entry.key),
                child: Text(entry.value)),
        ],
        builder: (context, menu, _) => FilterChip(
          label: Text(value == null ? label : '$label: ${options[value]}'),
          selected: value != null,
          showCheckmark: false,
          avatar: const Icon(Icons.arrow_drop_down),
          onSelected: (_) => menu.isOpen ? menu.close() : menu.open(),
        ),
      );
}
