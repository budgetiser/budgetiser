import 'package:budgetiser/accounts/widgets/account_single_picker.dart';
import 'package:budgetiser/categories/picker/category_picker.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/models/external_account.dart';
import 'package:budgetiser/core/database/models/transaction.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/shared/services/recently_used.dart';
import 'package:budgetiser/shared/utils/data_types_utils.dart';
import 'package:budgetiser/shared/widgets/actionButtons/cancel_action_button.dart';

import 'package:budgetiser/shared/widgets/forms/custom_input_field.dart';
import 'package:budgetiser/shared/widgets/forms/screen_forms.dart';
import 'package:budgetiser/shared/widgets/picker/date_picker.dart';
import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:budgetiser/shared/widgets/selectable/selectable_icon_with_text.dart';
import 'package:budgetiser/transactions/widgets/visualize_transaction.dart';

import 'package:equations/equations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class TransactionForm extends StatefulWidget {
  /// A screen that allows the user to add a transaction
  /// or edit an existing one
  ///
  /// attributes:
  /// * optional [SingleTransaction] - edit this transaction
  /// * optional [initialBalance] - set initial balance
  /// * optional [SingleTransaction] - set initial selected account
  const TransactionForm({
    super.key,
    this.initialSingleTransactionData,
    this.initialBalance,
    this.initialSelectedAccount,
  });
  final SingleTransaction? initialSingleTransactionData;
  final String? initialBalance;
  final Account? initialSelectedAccount;

  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  Account? selectedAccount;
  Account? selectedAccount2 = ExternalAccount.destination;
  TransactionCategory? selectedCategory;
  DateTime transactionDate = DateTime.now();
  bool hasInitialData = false;

  var titleController = TextEditingController();
  var valueController = TextEditingController();
  var descriptionController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  final _valueKey = GlobalKey<FormState>();

  ScrollController listScrollController = ScrollController();
  ExpressionParser valueParser = const ExpressionParser();

  @override
  void initState() {
    if (widget.initialBalance != null) {
      final initialValue = double.tryParse(widget.initialBalance!);
      final isOutgoing = widget.initialBalance!.trim() == '-' ||
          (initialValue != null && initialValue < 0);
      valueController.text =
          initialValue == null ? '' : initialValue.abs().toStringAsFixed(2);
      if (widget.initialSelectedAccount != null) {
        selectedAccount =
            isOutgoing ? widget.initialSelectedAccount : ExternalAccount.source;
        selectedAccount2 = isOutgoing
            ? ExternalAccount.destination
            : widget.initialSelectedAccount;
      }
    }
    if (widget.initialSingleTransactionData != null) {
      final transaction = widget.initialSingleTransactionData!;
      hasInitialData = true;
      titleController.text = transaction.title;
      valueController.text = transaction.value.abs().toStringAsFixed(2);
      selectedCategory = transaction.category;
      if (transaction.account2 != null) {
        selectedAccount = transaction.account;
        selectedAccount2 = transaction.account2;
      } else if (transaction.value < 0) {
        selectedAccount = transaction.account;
        selectedAccount2 = ExternalAccount.destination;
      } else {
        selectedAccount = ExternalAccount.source;
        selectedAccount2 = transaction.account;
      }
      descriptionController.text = transaction.description ?? '';

      transactionDate = transaction.date;
    }
    if (widget.initialSelectedAccount != null) {
      if (widget.initialBalance == null) {
        selectedAccount = widget.initialSelectedAccount;
      }
    }

    setInitialSelections();

    super.initState();
  }

  @override
  void dispose() {
    titleController.dispose();
    valueController.dispose();
    descriptionController.dispose();
    listScrollController.dispose();
    super.dispose();
  }

  void setInitialSelections() async {
    if (selectedAccount == null) {
      final recentlyUsedAccount = RecentlyUsed<Account>();
      selectedAccount = await recentlyUsedAccount.getLastUsed();
    }
    if (selectedCategory == null) {
      final recentlyUsedCategory = RecentlyUsed<TransactionCategory>();
      selectedCategory = await recentlyUsedCategory.getLastUsed();
    }
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SafeScaffold(
      appBar: AppBar(
        title: hasInitialData
            ? const Text('Edit Transaction')
            : const Text('New Transaction'),
      ),
      body: ScrollViewWithDeadSpace(
        deadSpaceContent: VisualizeTransaction(
          account1: selectedAccount,
          account2: selectedAccount2,
          category: selectedCategory,
          isOutgoing: ExternalAccount.isExternal(selectedAccount2),
          value: tryValueParse(valueController.text),
        ),
        children: [_transactionFormContent(context)],
      ),
      floatingActionButton: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          CancelActionButton(
            isDeletion: hasInitialData,
            onSubmitCallback: () {
              Provider.of<TransactionModel>(context, listen: false)
                  .deleteSingleTransactionById(
                widget.initialSingleTransactionData!.id,
              );
            },
          ),
          const SizedBox(width: 5),
          // Save button
          FloatingActionButton.extended(
            onPressed: () async {
              if (_formKey.currentState!.validate() &&
                  _valueKey.currentState!.validate() &&
                  _hasValidAccountSelection) {
                final transactionModel =
                    Provider.of<TransactionModel>(context, listen: false);
                final transaction = _currentTransaction();
                final navigator = Navigator.of(context);
                if (hasInitialData) {
                  await transactionModel.updateSingleTransaction(transaction);
                  if (!mounted) return;
                  navigator.pop();
                } else {
                  await transactionModel.createSingleTransaction(transaction);
                  if (!mounted) return;
                  navigator.pop(true);
                }
              } else if (!_hasValidAccountSelection) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Select at least one real account.'),
                  ),
                );
              }
            },
            label: const Text('Save'),
            icon: const Icon(Icons.save),
          ),
        ],
      ),
    );
  }

  void setAccount(Account a) {
    if (mounted) {
      final shouldSwapAccounts = _accountsMatch(a, selectedAccount2);
      final previouslySelectedFrom = selectedAccount;
      setState(() {
        if (shouldSwapAccounts) {
          selectedAccount2 = previouslySelectedFrom;
        }
        selectedAccount = a;
      });
    }
  }

  void setAccount2(Account a) {
    if (mounted) {
      final shouldSwapAccounts = _accountsMatch(a, selectedAccount);
      final previouslySelectedTo = selectedAccount2;
      setState(() {
        if (shouldSwapAccounts) {
          selectedAccount = previouslySelectedTo;
        }
        selectedAccount2 = a;
      });
    }
  }

  bool _accountsMatch(Account? first, Account? second) {
    if (first == null || second == null) return false;
    if (ExternalAccount.isExternal(first) ||
        ExternalAccount.isExternal(second)) {
      return ExternalAccount.isExternal(first) &&
          ExternalAccount.isExternal(second);
    }
    return first.id == second.id;
  }

  bool get _hasValidAccountSelection =>
      selectedAccount != null &&
      selectedAccount2 != null &&
      !(ExternalAccount.isExternal(selectedAccount) &&
          ExternalAccount.isExternal(selectedAccount2));

  List<Account>? _blacklistForPicker(Account? selectedAccount) {
    if (selectedAccount == null ||
        ExternalAccount.isExternal(selectedAccount)) {
      return null;
    }
    return [selectedAccount];
  }

  void setCategory(TransactionCategory c) {
    if (mounted) {
      setState(() {
        selectedCategory = c;
      });
    }
  }

  Form _transactionFormContent(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          // value & date input
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: Form(
                  key: _valueKey,
                  child: Semantics(
                    label: 'amount of transaction',
                    child: TextFormField(
                      controller: valueController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        _valueKey.currentState!.validate();
                        setState(() {});
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a value';
                        }
                        try {
                          final parsedValue = valueParser.evaluate(value);
                          if (!parsedValue.isFinite) {
                            return 'Please enter a valid number';
                          }
                          if (parsedValue < 0) {
                            return 'Please enter a value that is zero or greater';
                          }
                        } catch (e) {
                          return 'Please enter a valid number';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Flexible(
                child: DatePicker(
                  label: 'Date',
                  initialDate: transactionDate,
                  onDateChangedCallback: (date) {
                    setState(() {
                      transactionDate = date;
                    });
                  },
                ),
              ),
            ],
          ),
          // title input
          const SizedBox(height: 18),
          TextFormField(
            onChanged: (value) {
              setState(() {});
            },
            controller: titleController,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: titleController.text == ''
                  ? 'Title: ${selectedCategory?.name}'
                  : 'Title',
              border: const OutlineInputBorder(),
            ),
          ),
          // category picker
          const SizedBox(height: 8),
          CustomInputFieldBorder(
            title: 'Category',
            onTap: () => showDialog(
              context: context,
              builder: (BuildContext context) {
                return CategoryPicker.single(
                  onCategoryPickedCallback: setCategory,
                );
              },
            ),
            child: InkWell(
              child: selectedCategory != null
                  ? SelectableIconWithText(selectedCategory!)
                  : const Text('Select Category'),
            ),
          ),
          // Source and destination account pickers
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: CustomInputFieldBorder(
                  title: 'From account',
                  onTap: () => showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AccountSinglePicker(
                        ignoreArchived: true,
                        additionalAccount: ExternalAccount.source,
                        blacklistedValues: _blacklistForPicker(selectedAccount),
                        onAccountPickedCallback: setAccount,
                      );
                    },
                  ),
                  child: InkWell(
                    child: selectedAccount != null
                        ? SelectableIconWithText(selectedAccount!)
                        : const Text('Select account'),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: CustomInputFieldBorder(
                  title: 'To account',
                  onTap: () => showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AccountSinglePicker(
                        ignoreArchived: true,
                        additionalAccount: ExternalAccount.destination,
                        blacklistedValues:
                            _blacklistForPicker(selectedAccount2),
                        onAccountPickedCallback: setAccount2,
                      );
                    },
                  ),
                  child: InkWell(
                    child: selectedAccount2 != null
                        ? SelectableIconWithText(selectedAccount2!)
                        : const Text('Select account'),
                  ),
                ),
              ),
            ],
          ),
          // notes input
          const SizedBox(height: 18),
          TextFormField(
            controller: descriptionController,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Notes',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }

  double? tryValueParse(String value) {
    try {
      return valueParser.evaluate(value);
    } catch (e) {
      return null;
    }
  }

  SingleTransaction _currentTransaction() {
    String description = '';
    if (double.tryParse(valueController.text) == null) {
      description =
          '${descriptionController.text.trim()}\nCalculated from: ${valueController.text.trim()}'
              .trim();
    } else {
      description = descriptionController.text.trim();
    }

    String title = titleController.text.trim();
    if (title == '') {
      title = selectedCategory!.name;
    }

    final enteredValue =
        roundDouble(valueParser.evaluate(valueController.text));
    final Account transactionAccount;
    final Account? transactionAccount2;
    final double transactionValue;

    if (ExternalAccount.isExternal(selectedAccount)) {
      transactionAccount = selectedAccount2!;
      transactionAccount2 = null;
      transactionValue = enteredValue;
    } else {
      transactionAccount = selectedAccount!;
      if (ExternalAccount.isExternal(selectedAccount2)) {
        transactionAccount2 = null;
        transactionValue = -enteredValue;
      } else {
        transactionAccount2 = selectedAccount2;
        transactionValue = enteredValue;
      }
    }

    SingleTransaction transaction = SingleTransaction(
      id: 0,
      title: title,
      value: transactionValue,
      category: selectedCategory!,
      account: transactionAccount,
      account2: transactionAccount2,
      description: parseNullableString(description),
      date: transactionDate,
    );

    if (hasInitialData) {
      transaction.id = widget.initialSingleTransactionData!.id;
    }

    return transaction;
  }
}
