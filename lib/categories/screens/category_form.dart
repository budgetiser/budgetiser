import 'package:budgetiser/categories/picker/category_picker.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:budgetiser/shared/utils/color_utils.dart';
import 'package:budgetiser/shared/utils/data_types_utils.dart';
import 'package:budgetiser/shared/widgets/actionButtons/cancel_action_button.dart';
import 'package:budgetiser/shared/widgets/forms/custom_input_field.dart';
import 'package:budgetiser/shared/widgets/forms/screen_forms.dart';
import 'package:budgetiser/shared/widgets/picker/icon_color/icon_color_picker.dart';
import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:budgetiser/shared/widgets/selectable/selectable_icon_with_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CategoryForm extends StatefulWidget {
  const CategoryForm({
    super.key,
    this.categoryData,
  }) : initialParentID = null;
  const CategoryForm.prefilledParent({
    super.key,
    required this.initialParentID,
  }) : categoryData = null;
  final TransactionCategory? categoryData;
  final int? initialParentID;

  @override
  State<CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<CategoryForm> {
  var nameController = TextEditingController();
  var descriptionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  Color _color = randomColor();
  IconData _icon = Icons.abc;
  TransactionCategory? _parentCategory;
  TransactionCategory? _initialParentCategory;
  late final Color _initialColor;
  late final IconData _initialIcon;
  late final int? _initialParentId;
  int? _parentId;
  Future<List<TransactionCategory>>? _childrenFuture;
  bool? _hasChildren;
  bool _isReparenting = false;
  bool _allowPop = false;
  List<TransactionCategory>? _allCategories;

  double maxHeaderHeight = 200;
  final ValueNotifier<double> opacity = ValueNotifier(0);
  String? _nameError;

  @override
  void initState() {
    if (widget.categoryData != null) {
      nameController.text = widget.categoryData!.name;
      descriptionController.text = widget.categoryData!.description ?? '';
      _color = widget.categoryData!.color;
      _icon = widget.categoryData!.icon;
      _childrenFuture = _loadChildren();
      if (widget.categoryData!.parentID != null) {
        // fetch full parent if category has one
        fetchParentCategory(widget.categoryData!.parentID!);
      }
    }
    if (widget.initialParentID != null) {
      fetchParentCategory(widget.initialParentID!);
    }
    _initialColor = _color;
    _initialIcon = _icon;
    _initialParentId = widget.categoryData?.parentID ?? widget.initialParentID;
    _parentId = _initialParentId;
    fetchAllCategories(); // Load all categories

    nameController.addListener(_validateName);
    descriptionController.addListener(_onDescriptionChanged);

    super.initState();
  }

  void fetchParentCategory(int parentID) {
    CategoryModel().getCategory(parentID).then(
      (value) {
        if (!mounted) return;
        setState(() {
          _initialParentCategory = value;
          if (_parentId == parentID) _parentCategory = value;
        });
      },
    );
  }

  void fetchAllCategories() async {
    List<TransactionCategory> categories =
        await CategoryModel().getAllCategories();
    if (!mounted) return;
    setState(() {
      _allCategories = categories;
    });
  }

  Future<List<TransactionCategory>> _loadChildren() async {
    final categoryData = widget.categoryData;
    if (categoryData == null) return [];

    final categories = await CategoryModel().getAllCategories();
    final children = categories
        .where((category) => category.parentID == categoryData.id)
        .toList();
    if (mounted) {
      setState(() {
        _hasChildren = children.isNotEmpty;
      });
    }
    return children;
  }

  List<TransactionCategory> _getDescendants(int? parentID) {
    if (parentID == null) return [];

    // Fetch all categories and filter by transitive closure
    // For now, returning empty list - implement recursive query in database layer
    return [];
  }

  bool _hasUnsavedChanges() {
    return nameController.text.trim() !=
            (widget.categoryData?.name.trim() ?? '') ||
        parseNullableString(descriptionController.text) !=
            parseNullableString(widget.categoryData?.description) ||
        _color.toInt32 != _initialColor.toInt32 ||
        _icon != _initialIcon ||
        _parentId != _initialParentId;
  }

  void _onDescriptionChanged() => setState(() {});

  Future<bool?> _confirmDiscard() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your unsaved changes will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }

  Future<void> _discardChanges() async {
    final discard = await _confirmDiscard();
    if (!mounted || discard != true) return;
    nameController.text = widget.categoryData?.name ?? '';
    descriptionController.text = widget.categoryData?.description ?? '';
    setState(() {
      _color = _initialColor;
      _icon = _initialIcon;
      _parentId = _initialParentId;
      _parentCategory = _initialParentCategory;
    });
  }

  Future<void> _cancelForm() async {
    final hasUnsavedChanges = _hasUnsavedChanges();
    if (hasUnsavedChanges && await _confirmDiscard() != true) return;
    if (!mounted) return;
    if (hasUnsavedChanges) {
      setState(() {
        _allowPop = true;
      });
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    Navigator.of(context).pop();
  }

  void _validateName() {
    final value = nameController.text.trim().toLowerCase();
    if (_allCategories != null &&
        _allCategories!.any(
          (category) =>
              category.id != widget.categoryData?.id &&
              category.name.toLowerCase() == value,
        )) {
      setState(() {
        _nameError = 'This category name already exists';
      });
    } else {
      setState(() {
        _nameError = null;
      });
    }
  }

  @override
  void dispose() {
    nameController
      ..removeListener(_validateName)
      ..dispose();
    descriptionController
      ..removeListener(_onDescriptionChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: _allowPop || !_hasUnsavedChanges(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancelForm();
      },
      child: SafeScaffold(
        appBar: AppBar(
          title: Text(
            widget.categoryData == null ? 'Create a Category' : 'Edit Category',
          ),
          actions: [
            if (_hasUnsavedChanges())
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Discard changes',
                onPressed: _discardChanges,
              ),
          ],
        ),
        body: _screenContent(context),
        floatingActionButton: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            CancelActionButton(
              isDeletion: widget.categoryData != null && _hasChildren == false,
              onSubmitCallback: () {
                Provider.of<CategoryModel>(context, listen: false)
                    .deleteCategory(widget.categoryData!.id);
              },
              onCancelCallback: _cancelForm,
            ),
            const SizedBox(
              width: 5,
            ),
            FloatingActionButton.extended(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;

                final navigator = Navigator.of(context);
                TransactionCategory a = TransactionCategory(
                  name: nameController.text.trim(),
                  icon: _icon,
                  color: _color,
                  description: parseNullableString(
                    descriptionController.text,
                  ),
                  archived: false,
                  parentID: _parentId,
                  id: 0,
                );
                final categoryModel =
                    Provider.of<CategoryModel>(context, listen: false);
                if (widget.categoryData != null) {
                  a.id = widget.categoryData!.id;
                  await categoryModel.updateCategory(a);
                } else {
                  await categoryModel.createCategory(a);
                }
                if (!mounted) return;
                navigator.pop(true);
              },
              label: const Text('Save'),
              icon: const Icon(Icons.check),
            ),
          ],
        ),
      ),
    );
  }

  Widget _screenContent(BuildContext context) {
    return ScrollViewWithDeadSpace(
      deadSpaceContent: _deadSpaceContent(),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconColorPicker(
                initialIcon: _icon,
                initialColor: _color,
                onSelection: (IconData selectedIcon, Color selectedColor) {
                  setState(() {
                    _icon = selectedIcon;
                    _color = selectedColor;
                  });
                },
              ),
              const SizedBox(
                width: 16,
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: TextFormField(
                    controller: nameController,
                    cursorColor: _color,
                    autofocus: widget.categoryData == null,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      labelText: 'Name',
                      errorText: _nameError,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a value';
                      }
                      return null;
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        CustomInputFieldBorder(
          title: 'Parent',
          onTap: () => showDialog(
            context: context,
            builder: (BuildContext context) {
              return CategoryPicker.singleNullable(
                blacklistedValues: [
                  widget.categoryData ??
                      TransactionCategory(
                        id: 0,
                        name: '',
                        icon: Icons.help,
                        color: Colors.grey,
                      ), // Can't select self,
                  ...(_getDescendants(
                    widget.categoryData?.id,
                  )), // Can't select descendants,
                ],
                onCategoryPickedCallbackNullable:
                    (TransactionCategory? selectedCategory) {
                  setState(() {
                    _parentCategory = selectedCategory;
                    _parentId = selectedCategory?.id;
                  });
                },
              );
            },
          ),
          child: InkWell(
            child: _parentCategory != null
                ? SelectableIconWithText(_parentCategory!)
                : const Text('Select Parent'),
          ),
        ),
        const SizedBox(
          height: 16,
        ),
        TextFormField(
          controller: descriptionController,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Description (optional)',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(
          height: 16,
        ),
        childrenOverview(),
      ],
    );
  }

  Widget _deadSpaceContent() {
    if (_parentCategory == null) {
      return const Center(
        child: Text('No parent'),
      );
    }
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Parent:'),
          SelectableIconWithText(
            _parentCategory!,
            size: 30,
          ),
        ],
      ),
    );
  }

  Widget childrenOverview() {
    if (widget.categoryData == null) {
      return Container(); // new category
    }
    return FutureBuilder(
      future: _childrenFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return Text('Error: ${snapshot.error}');
        }
        final children = snapshot.data ?? [];
        final hasChildren = children.isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Child categories:'),
                const SizedBox(width: 8),
                if (hasChildren) _buildManageButton(),
              ],
            ),
            const SizedBox(height: 8),
            hasChildren ? _buildChildList(children) : _buildAddChildRow(),
          ],
        );
      },
    );
  }

  Widget _buildChildList(List<TransactionCategory> children) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: children.length + 1, // children + add row
      itemBuilder: (context, index) {
        if (index < children.length) {
          return _buildChildTile(children[index]);
        }
        return _buildAddChildRow();
      },
    );
  }

  Widget _buildChildTile(TransactionCategory child) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: child.color,
        child: Icon(child.icon, color: Colors.white),
      ),
      title: Text(
        child.name,
        style: const TextStyle(fontSize: 14),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.edit, size: 18),
            tooltip: 'Edit',
            onPressed: () async {
              final navigator = Navigator.of(context);
              await navigator.push(
                MaterialPageRoute(
                  builder: (context) => CategoryForm(categoryData: child),
                ),
              );
              if (mounted) {
                setState(() {
                  _childrenFuture = _loadChildren();
                });
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete, size: 18, color: Colors.red),
            tooltip: 'Delete',
            onPressed: () async {
              await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Delete child category'),
                  content: const Text(
                    'Are you sure you want to delete this category?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await Provider.of<CategoryModel>(context, listen: false)
                            .deleteCategory(child.id);
                        if (mounted) {
                          setState(() {
                            _childrenFuture = _loadChildren();
                          });
                        }
                        Navigator.pop(context, true);
                      },
                      child: const Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      onTap: () async {
        final navigator = Navigator.of(context);
        await navigator.push(
          MaterialPageRoute(
            builder: (context) => CategoryForm(categoryData: child),
          ),
        );
        if (mounted) {
          setState(() {
            _childrenFuture = _loadChildren();
          });
        }
      },
    );
  }

  Widget _buildAddChildRow() {
    return ListTile(
      leading: const Icon(Icons.add_circle_outline),
      title: const Text('Add child category'),
      onTap: () async {
        final navigator = Navigator.of(context);
        await navigator.push(
          MaterialPageRoute(
            builder: (context) => CategoryForm.prefilledParent(
              initialParentID: widget.categoryData!.id,
            ),
          ),
        );
        if (mounted) {
          setState(() {
            _childrenFuture = _loadChildren();
          });
        }
      },
    );
  }

  Widget _buildManageButton() {
    return TextButton(
      onPressed: _isReparenting
          ? null
          : () async {
              final children = await _childrenFuture ?? [];
              if (!mounted) return;
              final action = await showDialog<String>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Manage Children'),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Select an action:'),
                      const SizedBox(height: 16),
                      ListTile(
                        leading: const Icon(Icons.swap_horiz),
                        title: const Text('Reparent children'),
                        subtitle: const Text(
                          'Move all children to a different parent',
                        ),
                        onTap: () => Navigator.pop(context, 'reparent'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.palette),
                        title: const Text('Color children'),
                        subtitle: const Text(
                          'Set color of all child categories to parent\'s color',
                        ),
                        onTap: () async {
                          final navigator = Navigator.of(context);
                          final categoryModel = Provider.of<CategoryModel>(
                            context,
                            listen: false,
                          );
                          final color = _color;
                          await categoryModel.updateDescendantsColor(
                            widget.categoryData!.id,
                            color.toInt32,
                          );
                          if (!mounted || !context.mounted) return;
                          navigator.pop();
                          setState(() {
                            _childrenFuture = _loadChildren();
                          });
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.delete_outline),
                        title: const Text('Remove all children'),
                        onTap: () async {
                          await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Bulk Remove Children'),
                              content: const Text(
                                'Are you sure you want to remove all child categories?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    for (var child in children) {
                                      await Provider.of<CategoryModel>(
                                        context,
                                        listen: false,
                                      ).deleteCategory(child.id);
                                    }
                                    if (mounted) {
                                      setState(() {
                                        _childrenFuture = _loadChildren();
                                      });
                                    }
                                    Navigator.pop(context, true);
                                  },
                                  child: const Text(
                                    'Remove',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              );
              if (action == 'reparent' && mounted) {
                await _reparentChildren();
              }
            },
      child: const Text('Manage', style: TextStyle(fontSize: 14)),
    );
  }

  Future<void> _reparentChildren() async {
    final categoryModel = Provider.of<CategoryModel>(context, listen: false);
    try {
      final categories = await categoryModel.getAllCategories();
      final parents = await categoryModel.getParentsList();
      if (!mounted) return;
      final sourceId = widget.categoryData!.id;
      final excluded = categories
          .where(
            (category) =>
                category.id == sourceId ||
                (parents[category.id]?.contains(sourceId) ?? false),
          )
          .toList();
      var selected = false;
      TransactionCategory? destination;
      await showDialog<void>(
        context: context,
        builder: (context) => CategoryPicker.singleNullable(
          blacklistedValues: excluded,
          onCategoryPickedCallbackNullable: (category) {
            selected = true;
            destination = category;
          },
        ),
      );
      if (!mounted || !selected) return;
      setState(() {
        _isReparenting = true;
      });
      final count =
          await categoryModel.reparentChildren(sourceId, destination?.id);
      if (!mounted) return;
      setState(() {
        _childrenFuture = _loadChildren();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Moved $count child${count == 1 ? '' : 'ren'}')),
      );
    } catch (error, stackTrace) {
      debugPrint('Failed to reparent children: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not move children: $error')),
      );
    } finally {
      if (mounted && _isReparenting) {
        setState(() {
          _isReparenting = false;
        });
      }
    }
  }
}
