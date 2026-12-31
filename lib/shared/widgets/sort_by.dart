import 'package:budgetiser/shared/widgets/divider_with_text.dart';
import 'package:material_ui/material_ui.dart';

enum SortedByEnum {
  nameAscending,
  nameDescending,
  numberAscending,
  numberDescending,
}

SortedByEnum stringToEnumSortedByEnum(String stringValue) {
  return SortedByEnum.values.firstWhere(
    (enumValue) => enumValue.toString() == stringValue,
  );
}

class SortByIconWidget extends StatelessWidget {
  /// Clickable Icon with dialog
  ///
  /// calls [onChangedCallback] after a new sort is selected
  ///
  /// uses [SortedByEnum]
  const SortByIconWidget({
    required this.onChangedCallback,
    this.initialSort = SortedByEnum.nameAscending,
    super.key,
  });

  final ValueChanged<SortedByEnum> onChangedCallback;
  final SortedByEnum initialSort;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(
        Icons.sort,
        semanticLabel: 'Sort by',
      ),
      tooltip: 'Sort by',
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => _SortByDialog(
          initialSort: initialSort,
          onChanged: onChangedCallback,
        ),
      ),
    );
  }
}

class _SortByDialog extends StatefulWidget {
  const _SortByDialog({
    required this.initialSort,
    required this.onChanged,
  });

  final SortedByEnum initialSort;
  final ValueChanged<SortedByEnum> onChanged;

  @override
  State<_SortByDialog> createState() => _SortByDialogState();
}

class _SortByDialogState extends State<_SortByDialog> {
  late SortedByEnum _selectedSort = widget.initialSort;

  bool get _isAscending =>
      _selectedSort == SortedByEnum.nameAscending ||
      _selectedSort == SortedByEnum.numberAscending;

  bool get _isSortedByName =>
      _selectedSort == SortedByEnum.nameAscending ||
      _selectedSort == SortedByEnum.nameDescending;

  void _updateSort({bool? isAscending, bool? isSortedByName}) {
    final ascending = isAscending ?? _isAscending;
    final sortedByName = isSortedByName ?? _isSortedByName;
    final nextSort = sortedByName
        ? ascending
            ? SortedByEnum.nameAscending
            : SortedByEnum.nameDescending
        : ascending
            ? SortedByEnum.numberAscending
            : SortedByEnum.numberDescending;

    if (nextSort == _selectedSort) return;
    setState(() {
      _selectedSort = nextSort;
    });
    widget.onChanged(nextSort);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      title: const Text('Sort by'),
      alignment: Alignment.topRight,
      children: [
        RadioGroup<bool>(
          groupValue: _isSortedByName,
          onChanged: (value) {
            if (value != null) _updateSort(isSortedByName: value);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                title: const Text('Name'),
                leading: const Radio<bool>(value: true),
              ),
              ListTile(
                title: const Text('Balance'),
                leading: const Radio<bool>(value: false),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: DividerWithText('Order'),
        ),
        RadioGroup<bool>(
          groupValue: _isAscending,
          onChanged: (value) {
            if (value != null) _updateSort(isAscending: value);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                title: const Text('Ascending'),
                leading: const Radio<bool>(value: true),
              ),
              ListTile(
                title: const Text('Descending'),
                leading: const Radio<bool>(value: false),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
