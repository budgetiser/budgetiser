import 'package:budgetiser/categories/widgets/category_item.dart';
import 'package:budgetiser/categories/widgets/category_tree_tile.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:material_ui/material_ui.dart';

class CategoryTree extends StatefulWidget {
  const CategoryTree({
    super.key,
    required this.categories,
    this.onTap,
    this.selectedCategoryIds,
    this.onSelectionChanged,
    this.expanded = false,
    this.padding = const EdgeInsets.only(bottom: 80),
  });

  @override
  State<CategoryTree> createState() => _CategoryTreeState();

  final bool expanded;
  final List<TransactionCategory> categories;
  final ValueChanged<TransactionCategory>? onTap;
  final Set<int>? selectedCategoryIds;
  final void Function(TransactionCategory category, bool selected)?
      onSelectionChanged;

  final EdgeInsetsGeometry? padding;
}

class _CategoryTreeState extends State<CategoryTree> {
  @override
  Widget build(BuildContext context) {
    final List<RecursiveCategoryModel> categoryTree =
        getCategoryTree(widget.categories, null);
    if (widget.categories.isEmpty) {
      return const Center(child: Text('No Categories'));
    }
    return getListView(context, categoryTree);
  }

  ListView getListView(
    BuildContext context,
    List<RecursiveCategoryModel> categoryTree,
  ) {
    return ListView.builder(
      shrinkWrap: true,
      padding: widget.padding,
      itemCount: (categoryTree.length),
      itemBuilder: (BuildContext context, int index) {
        return RecursiveWidget(
          model: categoryTree[index],
          level: 0,
          initiallyExpanded: widget.expanded,
          onTap: widget.onTap,
          categories: widget.categories,
          selectedCategoryIds: widget.selectedCategoryIds,
          onSelectionChanged: widget.onSelectionChanged,
        );
      },
    );
  }
}

class RecursiveCategoryModel {
  final TransactionCategory current;
  final List<RecursiveCategoryModel>? children;

  RecursiveCategoryModel({required this.current, this.children});
}

class RecursiveWidget extends StatefulWidget {
  const RecursiveWidget({
    super.key,
    required this.model,
    required this.level,
    required this.initiallyExpanded,
    required this.categories,
    this.onTap,
    this.selectedCategoryIds,
    this.onSelectionChanged,
  });

  final RecursiveCategoryModel model;
  final bool initiallyExpanded;
  final int level;
  final List<TransactionCategory> categories;
  final ValueChanged<TransactionCategory>? onTap;
  final Set<int>? selectedCategoryIds;
  final void Function(TransactionCategory category, bool selected)?
      onSelectionChanged;

  @override
  State<RecursiveWidget> createState() => _RecursiveWidgetState();
}

class _RecursiveWidgetState extends State<RecursiveWidget> {
  bool isExpanded = false;

  @override
  void initState() {
    super.initState();
    isExpanded = widget.initiallyExpanded;
  }

  bool? _selectionState() {
    if (widget.selectedCategoryIds == null ||
        widget.onSelectionChanged == null) {
      return null;
    }

    final descendantIds = <int>{};
    void addCategoryAndChildren(TransactionCategory category) {
      descendantIds.add(category.id);
      for (final child
          in widget.categories.where((item) => item.parentID == category.id)) {
        addCategoryAndChildren(child);
      }
    }

    addCategoryAndChildren(widget.model.current);
    final selectedCount =
        descendantIds.where(widget.selectedCategoryIds!.contains).length;
    if (selectedCount == 0) return false;
    if (selectedCount == descendantIds.length) return true;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selectionState = _selectionState();
    void onSelectionChanged(bool selected) {
      widget.onSelectionChanged?.call(widget.model.current, selected);
    }

    if (widget.model.children == null || widget.model.children!.isEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(widget.level * 12, 0, 24, 0),
        child: CategoryItem(
          categoryData: widget.model.current,
          onTap: widget.onTap,
          showDescription: true,
          selectionState: selectionState,
          onSelectionChanged:
              widget.onSelectionChanged == null ? null : onSelectionChanged,
        ),
      );
    } else {
      return Theme(
        // Theme override needed to hide divider bars: https://github.com/flutter/flutter/issues/67459
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: Padding(
          padding: EdgeInsets.fromLTRB(widget.level * 12, 0, 0, 0),
          child: CategoryTreeTile(
            onTap: widget.onTap,
            selectionState: selectionState,
            onSelectionChanged:
                widget.onSelectionChanged == null ? null : onSelectionChanged,
            initiallyExpanded: isExpanded,
            categoryData: widget.model.current,
            children: [
              Column(
                children: widget.model.children!.map((child) {
                  return RecursiveWidget(
                    model: child,
                    initiallyExpanded: widget.initiallyExpanded,
                    level: widget.level + 1,
                    onTap: widget.onTap,
                    categories: widget.categories,
                    selectedCategoryIds: widget.selectedCategoryIds,
                    onSelectionChanged: widget.onSelectionChanged,
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      );
    }
  }
}

List<RecursiveCategoryModel> getCategoryTree(
  List<TransactionCategory> categories,
  int? parentID,
) {
  List<RecursiveCategoryModel> categoryModel = [];

  List<TransactionCategory> topLevelCategories = categories
      .where(
        (element) => element.parentID == parentID,
      )
      .toList();

  for (var topLevelCategory in topLevelCategories) {
    categoryModel.add(
      RecursiveCategoryModel(
        current: topLevelCategory,
        children: getCategoryTree(categories, topLevelCategory.id),
      ),
    );
  }

  return categoryModel;
}
