import 'package:badges/badges.dart' as badges;
import 'package:budgetiser/accounts/widgets/account_multi_picker.dart';
import 'package:budgetiser/categories/picker/category_picker.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/shared/widgets/empty_screen.dart';
import 'package:budgetiser/transactions/screens/transaction_form.dart';
import 'package:budgetiser/transactions/widgets/transaction_expansion_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    this.initialAccountsFilter,
    this.initialCategoriesFilter,
    this.embedded = false,
  });
  static String routeID = 'transactions';

  final List<Account>? initialAccountsFilter;
  final List<TransactionCategory>? initialCategoriesFilter;
  final bool embedded;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  List<Account> _currentFilterAccounts = [];
  List<TransactionCategory> _currentFilterCategories = [];

  void _showAccountFilter() {
    showDialog<void>(
      context: context,
      builder: (context) => AccountMultiPicker(
        onAccountsPickedCallback: (selected) {
          setState(() {
            _currentFilterAccounts = selected;
          });
        },
        initialValues: _currentFilterAccounts,
      ),
    );
  }

  void _showCategoryFilter() {
    showDialog<void>(
      context: context,
      builder: (context) => CategoryPicker.multi(
        onCategoryPickedCallbackMulti: (selected) {
          setState(() {
            _currentFilterCategories = selected;
          });
        },
        initialValues: _currentFilterCategories,
      ),
    );
  }

  List<Widget> _buildStandaloneAppBarActions() {
    return [
      Semantics(
        label: 'filter by category',
        child: IconButton(
          tooltip: 'Filter by category',
          icon: badges.Badge(
            badgeContent: Text(
              _currentFilterCategories.length.toString(),
              style: const TextStyle(fontSize: 12),
            ),
            showBadge: _currentFilterCategories.isNotEmpty,
            child: const Icon(
              Icons.filter_alt_sharp,
              semanticLabel: 'filter by category',
            ),
          ),
          onPressed: _showCategoryFilter,
        ),
      ),
      Semantics(
        label: 'filter by account',
        child: IconButton(
          tooltip: 'Filter by account',
          icon: badges.Badge(
            badgeContent: Text(
              _currentFilterAccounts.length.toString(),
              style: const TextStyle(fontSize: 12),
            ),
            showBadge: _currentFilterAccounts.isNotEmpty,
            child: const Icon(
              Icons.account_balance,
              semanticLabel: 'filter by account',
            ),
          ),
          onPressed: _showAccountFilter,
        ),
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialAccountsFilter != null) {
      _currentFilterAccounts = widget.initialAccountsFilter!;
    }
    if (widget.initialCategoriesFilter != null) {
      _currentFilterCategories = widget.initialCategoriesFilter!;
    }
  }

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(
      oldWidget.initialAccountsFilter,
      widget.initialAccountsFilter,
    )) {
      _currentFilterAccounts = widget.initialAccountsFilter ?? [];
    }
    if (!identical(
      oldWidget.initialCategoriesFilter,
      widget.initialCategoriesFilter,
    )) {
      _currentFilterCategories = widget.initialCategoriesFilter ?? [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Consumer2<TransactionModel, AccountModel>(
      builder: (context, transactionModel, accountModel, child) {
        return FutureBuilder<List<Account>>(
          future: accountModel.getAllAccounts(),
          builder: (context, accountSnapshot) {
            if (accountSnapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (accountSnapshot.hasError) {
              return Text('Error: ${accountSnapshot.error}');
            }

            return FutureBuilder<Map<String, int>>(
              future: transactionModel.getMonthlyCount(
                accounts: _currentFilterAccounts,
                categories: _currentFilterCategories,
              ),
              builder: (context, transactionSnapshot) {
                if (transactionSnapshot.connectionState !=
                    ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }
                if (transactionSnapshot.hasError) {
                  return Text('Error: ${transactionSnapshot.error}');
                }
                if (transactionSnapshot.data!.isEmpty) {
                  return EmptyScreen(
                    onPressed: const TransactionForm(),
                    type: 'transaction',
                  );
                }
                return _screenContent(
                  transactionSnapshot.data!,
                  accountSnapshot.data!,
                );
              },
            );
          },
        );
      },
    );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: _buildStandaloneAppBarActions(),
      ),
      body: body,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add transaction',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const TransactionForm(),
            ),
          );
        },
        child: const Icon(
          Icons.add,
          semanticLabel: 'add transaction',
        ),
      ),
    );
  }

  Widget _screenContent(
    Map<String, int> monthYearSnapshotData,
    List<Account> fullAccountList,
  ) {
    var keys = monthYearSnapshotData.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      itemCount: keys.length,
      padding: const EdgeInsets.only(bottom: 100),
      itemBuilder: (context, i) {
        return TransactionExpansionTile(
          date: keys[i],
          count: monthYearSnapshotData[keys[i]]!,
          allAccounts: fullAccountList,
          accountsFilter: _currentFilterAccounts,
          categoriesFilter: _currentFilterCategories,
          initiallyExpanded: monthYearSnapshotData.keys
              .toList()
              .sublist(
                0,
                monthYearSnapshotData[monthYearSnapshotData.keys.first]! > 10
                    ? 1
                    : 1,
              )
              .contains(keys[i]),
        );
      },
    );
  }
}
