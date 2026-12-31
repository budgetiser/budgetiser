import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/shared/utils/color_utils.dart';
import 'package:budgetiser/shared/utils/data_types_utils.dart';
import 'package:budgetiser/shared/widgets/actionButtons/cancel_action_button.dart';
import 'package:budgetiser/shared/widgets/forms/screen_forms.dart';
import 'package:budgetiser/shared/widgets/picker/icon_color/icon_color_picker.dart';
import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:budgetiser/transactions/screens/transaction_form.dart';
import 'package:budgetiser/transactions/screens/transactions_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class AccountForm extends StatefulWidget {
  const AccountForm({super.key, this.initialAccount, this.onViewTransactions});
  final Account? initialAccount;
  final ValueChanged<Account>? onViewTransactions;

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController balanceController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  Color _color = randomColor();
  IconData _icon = Icons.abc;
  bool _isArchived = false;
  late final Color _initialColor;
  late final IconData _initialIcon;
  late final bool _initialArchived;
  double? _savedBalance;
  bool _allowPop = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialAccount != null) {
      nameController.text = widget.initialAccount!.name;
      balanceController.text = widget.initialAccount!.balance.toStringAsFixed(
        2,
      );
      descriptionController.text = widget.initialAccount!.description ?? '';
      _color = widget.initialAccount!.color;
      _icon = widget.initialAccount!.icon;
      _isArchived = widget.initialAccount!.archived;
      _savedBalance = widget.initialAccount!.balance;
    }
    _initialColor = _color;
    _initialIcon = _icon;
    _initialArchived = _isArchived;
    nameController.addListener(_onFormChanged);
    balanceController.addListener(_onFormChanged);
    descriptionController.addListener(_onFormChanged);
  }

  bool _hasUnsavedChanges() {
    final account = widget.initialAccount;
    return nameController.text.trim() != (account?.name.trim() ?? '') ||
        balanceController.text.trim() !=
            (_savedBalance?.toStringAsFixed(2) ?? '') ||
        parseNullableString(descriptionController.text) !=
            parseNullableString(account?.description) ||
        _color.toInt32 != _initialColor.toInt32 ||
        _icon != _initialIcon ||
        _isArchived != _initialArchived;
  }

  void _onFormChanged() => setState(() {});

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

  Future<void> _popForm([Object? result]) async {
    if (!_allowPop) {
      setState(() {
        _allowPop = true;
      });
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    Navigator.of(context).pop(result);
  }

  Future<void> _allowPopForDestructiveAction() async {
    setState(() {
      _allowPop = true;
    });
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _cancelForm() async {
    if (_hasUnsavedChanges() && await _confirmDiscard() != true) return;
    if (!mounted) return;
    await _popForm();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final initialAccount = widget.initialAccount;
    final account = Account(
      name: nameController.text.trim(),
      icon: _icon,
      color: _color,
      balance: double.parse(balanceController.text),
      description: parseNullableString(descriptionController.text),
      id: initialAccount?.id ?? 0,
      archived: _isArchived,
    );
    final accountModel = context.read<AccountModel>();
    if (initialAccount == null) {
      await accountModel.createAccount(account);
    } else {
      await accountModel.updateAccount(account);
    }

    if (!mounted) return;
    await _popForm(true);
  }

  @override
  void dispose() {
    nameController
      ..removeListener(_onFormChanged)
      ..dispose();
    balanceController
      ..removeListener(_onFormChanged)
      ..dispose();
    descriptionController
      ..removeListener(_onFormChanged)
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
          title: widget.initialAccount != null
              ? const Text('Edit Account')
              : const Text('Add Account'),
        ),
        body: ScrollViewWithDeadSpace(
          deadSpaceContent: Container(),
          deadSpaceSize: 150,
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // icon and name
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconColorPicker(
                        initialIcon: _icon,
                        initialColor: _color,
                        onSelection: (selectedIcon, selectedColor) {
                          setState(() {
                            _icon = selectedIcon;
                            _color = selectedColor;
                          });
                        },
                      ),
                      const SizedBox(width: 16),
                      Flexible(
                        child: TextFormField(
                          controller: nameController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Account Name',
                            border: OutlineInputBorder(),
                          ),
                          validator: (data) {
                            if (data == null || data.isEmpty) {
                              return 'Please enter a name';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: balanceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Balance',
                      border: OutlineInputBorder(),
                    ),
                    validator: (data) {
                      if (data == null || data.isEmpty) {
                        return 'Please enter a balance';
                      }
                      if (double.tryParse(data) == null) {
                        return 'Please enter a valid number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  // account action buttons
                  if (widget.initialAccount != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const SizedBox(height: 16),
                        SwitchListTile(
                          title: const Text('Archive'),
                          value: _isArchived,
                          onChanged: _archiveToggle,
                        ),
                        const SizedBox(height: 16),
                        FloatingActionButton.extended(
                          label: const Text('Set balance with transaction'),
                          icon: const Icon(Icons.keyboard_tab_rounded),
                          heroTag: 'setBalanceWithTransaction',
                          onPressed: _showBalanceDialog,
                        ),
                        const SizedBox(height: 16),
                        FloatingActionButton.extended(
                          label: const Text('View all transactions'),
                          icon: const Icon(Icons.list),
                          heroTag: 'viewTransactions',
                          onPressed: () async {
                            if (widget.onViewTransactions != null) {
                              if (_hasUnsavedChanges() &&
                                  await _confirmDiscard() != true) {
                                return;
                              }
                              if (!context.mounted) return;
                              final account = widget.initialAccount!;
                              Navigator.of(context)
                                  .popUntil((route) => route.isFirst);
                              widget.onViewTransactions!(account);
                              return;
                            }

                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) => TransactionsScreen(
                                  initialAccountsFilter:
                                      widget.initialAccount != null
                                          ? [widget.initialAccount!]
                                          : [],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            CancelActionButton(
              isDeletion: widget.initialAccount != null,
              onCancelCallback: _cancelForm,
              onSubmitCallback: () async {
                await context
                    .read<AccountModel>()
                    .deleteAccount(widget.initialAccount!.id);
                if (!mounted) return;
                await _allowPopForDestructiveAction();
              },
            ),
            const SizedBox(width: 5),
            FloatingActionButton.extended(
              onPressed: _save,
              label: const Text('Save'),
              icon: const Icon(Icons.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _archiveToggle(bool value) async {
    if (!value) {
      setState(() {
        _isArchived = false;
      });
      return;
    }

    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Archive'),
          content: const Text(
            'Archiving an account removes the account from selections in the Transactions forms.\nThis does not affect any statistics.',
          ),
          actions: [
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Ok'),
              onPressed: () {
                Navigator.of(context).pop(true);
              },
            ),
          ],
        );
      },
    );

    if (!mounted || shouldArchive != true) return;
    setState(() {
      _isArchived = true;
    });
  }

  Future<void> _showBalanceDialog() async {
    final inputController = TextEditingController();
    try {
      await _showBalanceDialogContent(inputController);
    } finally {
      inputController.dispose();
    }
  }

  Future<void> _showBalanceDialogContent(
    TextEditingController inputController,
  ) async {
    final formKey = GlobalKey<FormState>();
    final navigator = Navigator.of(context);
    final accountModel = context.read<AccountModel>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Set balance'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: inputController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              autofocus: true,
              textAlign: TextAlign.center,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Enter number';
                }
                return null;
              },
            ),
          ),
          actions: <Widget>[
            FloatingActionButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              backgroundColor: Colors.red,
              mini: true,
              child: const Icon(Icons.close),
            ),
            FloatingActionButton.extended(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final targetBalance = roundString(inputController.text);
                  final balanceChange =
                      targetBalance - roundString(balanceController.text);
                  Navigator.pop(dialogContext);
                  final wasCreated = await navigator.push<bool>(
                    MaterialPageRoute(
                      builder: (BuildContext context) => TransactionForm(
                        initialBalance: balanceChange.toStringAsFixed(2),
                        initialSelectedAccount: widget.initialAccount,
                      ),
                    ),
                  );
                  if (!mounted || wasCreated != true) return;

                  await accountModel.setAccountBalance(
                    widget.initialAccount!.id,
                    targetBalance,
                  );
                  if (!mounted) return;
                  _savedBalance = targetBalance;
                  balanceController.text = targetBalance.toStringAsFixed(2);
                  await _cancelForm();
                }
              },
              label: const Text('Set'),
              icon: const Icon(Icons.check),
            ),
          ],
        );
      },
    );
  }
}
