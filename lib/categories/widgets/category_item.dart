import 'package:budgetiser/core/database/models/category.dart';
import 'package:material_ui/material_ui.dart';

class CategoryItem extends StatelessWidget {
  const CategoryItem({
    required this.categoryData,
    super.key,
    this.onTap,
    this.showDescription = false,
    this.selectionState,
    this.onSelectionChanged,
  });
  final TransactionCategory categoryData;
  final ValueChanged<TransactionCategory>? onTap;
  final bool showDescription;
  final bool? selectionState;
  final ValueChanged<bool>? onSelectionChanged;

  @override
  Widget build(BuildContext context) {
    final isSelectable = onSelectionChanged != null;

    return Semantics(
      label: isSelectable
          ? 'Select ${categoryData.name} category'
          : 'category named: ${categoryData.name}',
      checked: isSelectable ? selectionState == true : null,
      mixed: isSelectable ? selectionState == null : null,
      button: isSelectable,
      excludeSemantics: true,
      onTap: isSelectable
          ? () => onSelectionChanged!(selectionState != true)
          : () => onTap?.call(categoryData),
      child: ListTile(
        leading: onSelectionChanged == null
            ? Icon(categoryData.icon)
            : ExcludeSemantics(
                child: Checkbox(
                  tristate: true,
                  value: selectionState,
                  onChanged: (selected) =>
                      onSelectionChanged!(selected ?? false),
                ),
              ),
        title: onSelectionChanged == null
            ? Text(categoryData.name)
            : Row(
                children: [
                  Icon(categoryData.icon),
                  const SizedBox(width: 8),
                  Flexible(child: Text(categoryData.name)),
                ],
              ),
        iconColor: categoryData.color,
        textColor: categoryData.color,
        subtitle: (showDescription &&
                (categoryData.description?.trim().isNotEmpty ?? false))
            ? Text(
                categoryData.description!.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        enabled: onSelectionChanged != null || categoryData.archived == false,
        contentPadding: const EdgeInsets.fromLTRB(8, 0, -8, 0),
        onTap: onSelectionChanged == null
            ? () => onTap?.call(categoryData)
            : () => onSelectionChanged!(selectionState != true),
      ),
    );
  }
}
