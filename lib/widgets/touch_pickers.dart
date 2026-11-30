import 'package:flutter/material.dart';

import '../core/theme/stockflow_theme.dart';

class PickerOption<T> {
  final T value;
  final String title;
  final String? subtitle;

  const PickerOption({
    required this.value,
    required this.title,
    this.subtitle,
  });
}

/// Campo selector táctil para formularios móviles: al tocar abre una hoja inferior
/// buscable con filas amplias (mucho más cómodo que un Dropdown pequeño).
class TouchSelectorField<T> extends StatelessWidget {
  const TouchSelectorField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    this.errorText,
    this.searchable = true,
  });

  final String label;
  final String placeholder;
  final List<PickerOption<T>> options;
  final T? selectedValue;
  final ValueChanged<T> onChanged;
  final String? errorText;
  final bool searchable;

  @override
  Widget build(BuildContext context) {
    PickerOption<T>? current;
    for (final opt in options) {
      if (opt.value == selectedValue) {
        current = opt;
        break;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: StockFlowColors.codeText,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _openPicker(context),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: StockFlowColors.bgCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: errorText != null
                    ? StockFlowColors.danger
                    : StockFlowColors.inputBorder,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current?.title ?? placeholder,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: current != null
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: current != null
                              ? StockFlowColors.textMain
                              : StockFlowColors.textSidebarMuted,
                        ),
                      ),
                      if (current?.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          current!.subtitle!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: StockFlowColors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: StockFlowColors.textMuted,
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              errorText!,
              style: const TextStyle(
                color: StockFlowColors.danger,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openPicker(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final picked = await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: StockFlowColors.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _SearchablePickerSheet<T>(
        title: label,
        options: options,
        selectedValue: selectedValue,
        searchable: searchable,
      ),
    );
    if (picked != null) {
      onChanged(picked);
    }
  }
}

class _SearchablePickerSheet<T> extends StatefulWidget {
  const _SearchablePickerSheet({
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.searchable,
  });

  final String title;
  final List<PickerOption<T>> options;
  final T? selectedValue;
  final bool searchable;

  @override
  State<_SearchablePickerSheet<T>> createState() =>
      _SearchablePickerSheetState<T>();
}

class _SearchablePickerSheetState<T> extends State<_SearchablePickerSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.options.where((opt) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return opt.title.toLowerCase().contains(q) ||
          (opt.subtitle?.toLowerCase().contains(q) ?? false);
    }).toList();

    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: StockFlowColors.inputBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: StockFlowColors.textMain,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              if (widget.searchable && widget.options.length > 4)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: const InputDecoration(
                      hintText: 'Filtrar opciones...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
              const Divider(),
              Flexible(
                child: filtered.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No se encontraron opciones.',
                          style: TextStyle(color: StockFlowColors.textMuted),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (ctx, index) {
                          final opt = filtered[index];
                          final isSelected = opt.value == widget.selectedValue;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 6,
                            ),
                            selected: isSelected,
                            selectedTileColor: StockFlowColors.primarySoft,
                            title: Text(
                              opt.title,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? StockFlowColors.primaryDeep
                                    : StockFlowColors.textMain,
                              ),
                            ),
                            subtitle: opt.subtitle == null
                                ? null
                                : Text(
                                    opt.subtitle!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: StockFlowColors.textMuted,
                                    ),
                                  ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: StockFlowColors.primary,
                                  )
                                : null,
                            onTap: () => Navigator.of(context).pop(opt.value),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Contenedor estándar para formularios móviles en hoja inferior con manejo de teclado.
class MobileFormSheetScaffold extends StatelessWidget {
  const MobileFormSheetScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    required this.submitLabel,
    required this.onSubmit,
    this.isSubmitting = false,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final String submitLabel;
  final VoidCallback onSubmit;
  final bool isSubmitting;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: const BoxDecoration(
            color: StockFlowColors.bgCard,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: StockFlowColors.inputBorder,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontSize: 18.5,
                                fontWeight: FontWeight.w700,
                                color: StockFlowColors.textMain,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: StockFlowColors.textMuted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      16,
                      20,
                      20 + bottomInset,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        body,
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: isSubmitting ? null : onSubmit,
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(submitLabel),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Cancelar'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
