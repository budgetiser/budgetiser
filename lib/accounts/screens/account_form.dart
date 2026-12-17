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
  const AccountForm({
    super.key,
    this.initialAccount,
    this.onViewTransactions,
  });
  final Account? initialAccount;
  final ValueChanged<Account>? onViewTransactions;

  @override
  State<AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<AccountForm> {
  var nameController = TextEditingController();
  var balanceController = TextEditingController();
  var descriptionController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  Color _color = randomColor();
  IconData _icon = Icons.abc;
  bool _isArchived = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialAccount != null) {
      nameController.text = widget.initialAccount!.name;
      balanceController.text =
          widget.initialAccount!.balance.toStringAsFixed(2);
      descriptionController.text = widget.initialAccount!.description ?? '';
      _color = widget.initialAccount!.color;
      _icon = widget.initialAccount!.icon;
      _isArchived = widget.initialAccount!.archived;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    balanceController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeScaffold(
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
                    const SizedBox(
                      width: 16,
                    ),
                    Flexible(
                      child: TextFormField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Account Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (data) {
                          if (data!.isEmpty) {
                            return 'Please enter a name';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(
                  height: 16,
                ),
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
                    if (data!.isEmpty) {
                      return 'Please enter a balance';
                    }
                    try {
                      double.parse(data);
                    } catch (e) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                const SizedBox(
                  height: 16,
                ),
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
                      const SizedBox(
                        height: 16,
                      ),
                      SwitchListTile(
                        title: const Text('Archive'),
                        value: _isArchived,
                        onChanged: archiveToggle,
                      ),
                      const SizedBox(
                        height: 16,
                      ),
                      FloatingActionButton.extended(
                        label: const Text('Set balance with transaction'),
                        icon: const Icon(Icons.keyboard_tab_rounded),
                        heroTag: 'setBalanceWithTransaction',
                        onPressed: (() {
                          showBalanceDialog(context);
                        }),
                      ),
                      const SizedBox(
                        height: 16,
                      ),
                      FloatingActionButton.extended(
                        label: const Text('View all transactions'),
                        icon: const Icon(Icons.list),
                        heroTag: 'viewTransactions',
                        onPressed: () {
                          if (widget.onViewTransactions != null) {
                            final account = widget.initialAccount!;
                            Navigator.of(context).popUntil(
                              (route) => route.isFirst,
                            );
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
            onSubmitCallback: () {
              Provider.of<AccountModel>(context, listen: false).deleteAccount(
                widget.initialAccount!.id,
              );
            },
          ),
          const SizedBox(
            width: 5,
          ),
          FloatingActionButton.extended(
            onPressed: () async {
              if (_formKey.currentState!.validate()) {
                final navigator = Navigator.of(context);
                Account a = Account(
                  name: nameController.text.trim(),
                  icon: _icon,
                  color: _color,
                  balance: double.parse(balanceController.text),
                  description: parseNullableString(descriptionController.text),
                  id: 0,
                  archived: _isArchived,
                );
                final accountModel =
                    Provider.of<AccountModel>(context, listen: false);
                if (widget.initialAccount != null) {
                  a.id = widget.initialAccount!.id;
                  await accountModel.updateAccount(a);
                } else {
                  await accountModel.createAccount(a);
                }
                if (!mounted) return;
                navigator.pop(true);
              }
            },
            label: const Text('Save'),
            icon: const Icon(Icons.save),
          ),
        ],
      ),
    );
  }

  void archiveToggle(dynamic value) {
    if (value == true) {
      showDialog(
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
                  Navigator.of(context).pop();
                  setState(() {
                    _isArchived = true;
                  });
                },
              ),
            ],
          );
        },
      );
    } else {
      setState(() {
        _isArchived = false;
      });
    }
  }

  Future<void> showBalanceDialog(BuildContext accountContext) async {
    final formKey = GlobalKey<FormState>();
    var inputController = TextEditingController();
    final navigator = Navigator.of(accountContext);
    final accountModel = Provider.of<AccountModel>(
      accountContext,
      listen: false,
    );
    await showDialog<void>(
      context: accountContext,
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
                if (value!.isEmpty) {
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
                  navigator.pop();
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
