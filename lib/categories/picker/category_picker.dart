import 'package:budgetiser/categories/picker/category_picker_single.dart';
import 'package:budgetiser/categories/screens/category_form.dart';
import 'package:budgetiser/categories/widgets/category_tree.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:budgetiser/shared/widgets/picker/selectable/multi_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CategoryPicker extends StatefulWidget {
  const CategoryPicker.single({
    super.key,
    required this.onCategoryPickedCallback,
    this.blacklistedValues,
  })  : assert(onCategoryPickedCallback != null),
        onCategoryPickedCallbackNullable = null,
        onCategoryPickedCallbackMulti = null,
        initialValues = null,
        showHierarchy = false;

  const CategoryPicker.singleNullable({
    super.key,
    required this.onCategoryPickedCallbackNullable,
    this.blacklistedValues,
  })  : assert(onCategoryPickedCallbackNullable != null),
        onCategoryPickedCallback = null,
        onCategoryPickedCallbackMulti = null,
        initialValues = null,
        showHierarchy = false;

  const CategoryPicker.multi({
    super.key,
    required this.onCategoryPickedCallbackMulti,
    this.blacklistedValues,
    this.initialValues,
  })  : assert(onCategoryPickedCallbackMulti != null),
        onCategoryPickedCallback = null,
        onCategoryPickedCallbackNullable = null,
        showHierarchy = false;

  const CategoryPicker.multiTree({
    super.key,
    required this.onCategoryPickedCallbackMulti,
    this.blacklistedValues,
    this.initialValues,
  })  : assert(onCategoryPickedCallbackMulti != null),
        onCategoryPickedCallback = null,
        onCategoryPickedCallbackNullable = null,
        showHierarchy = true;

  final Function(TransactionCategory)? onCategoryPickedCallback;
  final Function(TransactionCategory? selected)?
      onCategoryPickedCallbackNullable;
  final Function(List<TransactionCategory> selected)?
      onCategoryPickedCallbackMulti;

  final List<TransactionCategory>? blacklistedValues;
  final List<TransactionCategory>? initialValues;
  final bool showHierarchy;

  @override
  State<CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<CategoryPicker> {
  // TODO:
  // return Consumer<CategoryModel>(
  // builder: (context, model, child) {

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<TransactionCategory>>(
      future:
          Provider.of<CategoryModel>(context, listen: false).getAllCategories(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        var availableCategories = snapshot.data!;
        // apply blacklist if needed
        if (widget.blacklistedValues != null) {
          List<int> blacklistedIDs =
              widget.blacklistedValues!.map((e) => e.id).toList();

          availableCategories = snapshot.data!.where(
            (element) {
              return !blacklistedIDs.contains(element.id);
            },
          ).toList();
        }

        if (widget.onCategoryPickedCallbackMulti != null) {
          if (widget.showHierarchy) {
            return _CategoryTreeMultiPicker(
              heading: 'Select Categories',
              onPickedCallback: widget.onCategoryPickedCallbackMulti!,
              possibleValues: availableCategories,
              initialValues: widget.initialValues,
              noDataButton: availableCategories.isEmpty
                  ? createCategoryButton(context)
                  : null,
            );
          }
          return GeneralMultiPicker<TransactionCategory>(
            heading: 'Select Categories',
            onPickedCallback: widget.onCategoryPickedCallbackMulti!,
            possibleValues: availableCategories,
            initialValues: widget.initialValues,
            noDataButton: availableCategories.isEmpty
                ? createCategoryButton(context)
                : null,
          );
        }

        if (widget.onCategoryPickedCallbackNullable != null) {
          return CategoryPickerSingle.nullable(
            onPickedCallbackNullable: widget.onCategoryPickedCallbackNullable!,
            possibleValues: availableCategories,
            noDataButton: createCategoryButton(context),
          );
        }

        if (widget.onCategoryPickedCallback != null) {
          return CategoryPickerSingle(
            onPickedCallback: widget.onCategoryPickedCallback!,
            possibleValues: availableCategories,
            noDataButton: createCategoryButton(context),
          );
        }

        throw Exception(
          'Error in named constructor of CategoryPicker: impossible state reached!',
        );
      },
    );
  }

  /// Button showed in dialog when no category is available
  TextButton createCategoryButton(BuildContext context) {
    return TextButton(
      onPressed: () {
        Navigator.of(context)
            .pop(); // pop dialog, so that after creation the not reloaded dialog is not visible (todo: reload dialog directly)
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const CategoryForm(),
          ),
        );
      },
      child: const Text(
        'Create a Category',
      ),
    );
  }
}

class _CategoryTreeMultiPicker extends StatefulWidget {
  const _CategoryTreeMultiPicker({
    required this.heading,
    required this.onPickedCallback,
    required this.possibleValues,
    this.initialValues,
    this.noDataButton,
  });

  final String heading;
  final Function(List<TransactionCategory> selected) onPickedCallback;
  final List<TransactionCategory> possibleValues;
  final List<TransactionCategory>? initialValues;
  final TextButton? noDataButton;

  @override
  State<_CategoryTreeMultiPicker> createState() =>
      _CategoryTreeMultiPickerState();
}

class _CategoryTreeMultiPickerState extends State<_CategoryTreeMultiPicker> {
  late final Set<int> _selectedCategoryIds;
  late final Map<int?, List<TransactionCategory>> _categoriesByParent;
  late final Map<int, TransactionCategory> _categoriesById;

  @override
  void initState() {
    super.initState();
    _categoriesByParent = {};
    _categoriesById = {};
    for (final category in widget.possibleValues) {
      _categoriesByParent
          .putIfAbsent(category.parentID, () => [])
          .add(category);
      _categoriesById[category.id] = category;
    }

    _selectedCategoryIds = (widget.initialValues ?? <TransactionCategory>[])
        .map((category) => category.id)
        .where(_categoriesById.containsKey)
        .toSet();
  }

  void _setCategorySelection(TransactionCategory category, bool selected) {
    setState(() => _updateCategoryAndChildren(category, selected));
  }

  void _updateCategoryAndChildren(
    TransactionCategory category,
    bool selected,
  ) {
    if (selected) {
      _selectedCategoryIds.add(category.id);
    } else {
      _selectedCategoryIds.remove(category.id);
    }
    for (final child
        in _categoriesByParent[category.id] ?? const <TransactionCategory>[]) {
      _updateCategoryAndChildren(child, selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allSelected = widget.possibleValues.isNotEmpty &&
        widget.possibleValues
            .every((category) => _selectedCategoryIds.contains(category.id));
    final someSelected = widget.possibleValues
        .any((category) => _selectedCategoryIds.contains(category.id));

    return AlertDialog(
      title: Text(widget.heading),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      actions: [
        if (widget.possibleValues.isEmpty && widget.noDataButton != null)
          widget.noDataButton!,
        if (widget.possibleValues.isNotEmpty)
          TextButton(
            onPressed: () {
              widget.onPickedCallback(
                widget.possibleValues
                    .where(
                      (category) => _selectedCategoryIds.contains(category.id),
                    )
                    .toList(),
              );
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
      ],
      content: widget.possibleValues.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                height: 30,
                child: Center(child: Text('Nothing to select!')),
              ),
            )
          : SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CheckboxListTile(
                    tristate: true,
                    value: allSelected
                        ? true
                        : someSelected
                            ? null
                            : false,
                    title: const Text('All'),
                    onChanged: (_) {
                      setState(() {
                        if (allSelected) {
                          _selectedCategoryIds.clear();
                        } else {
                          _selectedCategoryIds
                            ..clear()
                            ..addAll(
                              widget.possibleValues
                                  .map((category) => category.id),
                            );
                        }
                      });
                    },
                  ),
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.55,
                    child: CategoryTree(
                      categories: widget.possibleValues,
                      selectedCategoryIds: _selectedCategoryIds,
                      onSelectionChanged: _setCategorySelection,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
