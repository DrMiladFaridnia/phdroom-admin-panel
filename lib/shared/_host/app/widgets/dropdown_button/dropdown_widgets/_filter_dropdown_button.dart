part of '../_dropdown_button.dart';

class FilterDropdownButton<T> extends StatefulWidget {
  const FilterDropdownButton({
    super.key,
    this.value,
    this.items,
    this.onChanged,
    this.buttonDecoration,
  });

  final T? value;
  final List<DropdownMenuItem<T>>? items;
  final void Function(T? value)? onChanged;
  final BoxDecoration? buttonDecoration;

  @override
  State<FilterDropdownButton<T>> createState() =>
      _FilterDropdownButtonState<T>();
}

class _FilterDropdownButtonState<T> extends State<FilterDropdownButton<T>> {
  List<DropdownMenuItem<T>> items = [];
  T? selectedItem;

  void getItems() {
    if (widget.items == null) {
      items = [
        l.S.current.monthly,
        l.S.current.yearly,
      ]
          .asMap()
          .entries
          .map((e) => DropdownMenuItem(value: e.key as T, child: Text(e.value)))
          .cast<DropdownMenuItem<T>>()
          .toList();
    } else {
      items = widget.items ?? [];
    }

    if (widget.value != null &&
        items.any((item) => item.value == widget.value)) {
      selectedItem = widget.value;
    } else if (!items.any((item) => item.value == selectedItem)) {
      selectedItem = items.firstOrNull?.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _dropdownStyle = AcnooDropdownStyle(context);
    final primary = _theme.colorScheme.primary;

    getItems();

    final _selectedChild = items
        .firstWhereOrNull((element) => element.value == selectedItem)
        ?.child;

    final decoration = widget.buttonDecoration ??
        BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              primary.withValues(alpha: 0.14),
              primary.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primary.withValues(alpha: 0.38)),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        );

    final constrainedDropdown = _dropdownStyle.dropdownStyle.copyWith(
      maxHeight: 220,
      isOverButton: false,
      useRootNavigator: false,
      offset: const Offset(0, 6),
      elevation: 4,
      decoration: BoxDecoration(
        color: _theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
    );

    return DropdownButton2<T>(
      underline: const SizedBox.shrink(),
      isDense: true,
      isExpanded: true,
      customButton: OutlinedDropdownButton(
        decoration: decoration,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        trailingIcon: Icon(
          Icons.keyboard_arrow_down_rounded,
          size: 18,
          color: primary,
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            color: _theme.colorScheme.onSurface,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
          child: _selectedChild ?? const SizedBox.shrink(),
        ),
      ),
      style: _theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      iconStyleData: _dropdownStyle.iconStyle,
      dropdownStyleData: constrainedDropdown,
      menuItemStyleData: _dropdownStyle.menuItemStyle,
      value: selectedItem,
      items: items,
      onChanged: (value) {
        setState(() => selectedItem = value);
        widget.onChanged?.call(value);
      },
    );
  }
}
