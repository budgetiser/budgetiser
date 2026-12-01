import 'package:badges/badges.dart' as badges;
import 'package:budgetiser/accounts/widgets/account_multi_picker.dart';
import 'package:budgetiser/categories/picker/category_picker.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/models/transaction.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/shared/widgets/empty_screen.dart';
import 'package:budgetiser/transactions/screens/transaction_form.dart';
import 'package:budgetiser/transactions/widgets/transaction_item.dart';
import 'package:intl/intl.dart';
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
                  transactionModel,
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
    Map<String, int> monthCounts,
    List<Account> fullAccountList,
    TransactionModel transactionModel,
  ) {
    final slivers = <Widget>[];
    final months = monthCounts.keys.toList()..sort((a, b) => b.compareTo(a));

    for (final monthKey in months) {
      final parts = monthKey.split('-');
      final month = DateTime(int.parse(parts[0]), int.parse(parts[1]));
      slivers.add(
        SliverMainAxisGroup(
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _MonthHeaderDelegate(DateFormat.yMMMM().format(month)),
            ),
            SliverLayoutBuilder(
              builder: (context, constraints) => _LazyMonthTransactions(
                key: ValueKey(monthKey),
                month: month,
                transactionModel: transactionModel,
                fullAccountList: fullAccountList,
                accountsFilter: _currentFilterAccounts,
                categoriesFilter: _currentFilterCategories,
              ),
            ),
          ],
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        ...slivers,
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }
}

class _LazyMonthTransactions extends StatefulWidget {
  const _LazyMonthTransactions({
    super.key,
    required this.month,
    required this.transactionModel,
    required this.fullAccountList,
    required this.accountsFilter,
    required this.categoriesFilter,
  });

  final DateTime month;
  final TransactionModel transactionModel;
  final List<Account> fullAccountList;
  final List<Account> accountsFilter;
  final List<TransactionCategory> categoriesFilter;

  @override
  State<_LazyMonthTransactions> createState() => _LazyMonthTransactionsState();
}

class _LazyMonthTransactionsState extends State<_LazyMonthTransactions> {
  late Future<List<SingleTransaction>> _transactionsFuture;
  List<Object>? _rows;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  @override
  void didUpdateWidget(covariant _LazyMonthTransactions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month != widget.month ||
        oldWidget.transactionModel != widget.transactionModel ||
        !identical(oldWidget.accountsFilter, widget.accountsFilter) ||
        !identical(oldWidget.categoriesFilter, widget.categoriesFilter)) {
      _loadTransactions();
      _rows = null;
    }
  }

  void _loadTransactions() {
    _transactionsFuture =
        widget.transactionModel.getFilteredTransactionsByMonth(
      inMonth: widget.month,
      fullAccountList: widget.fullAccountList,
      accounts: widget.accountsFilter,
      categories: widget.categoriesFilter,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<SingleTransaction>>(
      future: _transactionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SliverToBoxAdapter(
            child: SizedBox(
              height: 64,
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        if (snapshot.hasError) {
          return SliverToBoxAdapter(
            child: Text('Error: ${snapshot.error}'),
          );
        }
        if (snapshot.data!.isEmpty) {
          return const SliverToBoxAdapter(child: SizedBox.shrink());
        }

        final rows = _rows ??= _buildRows(snapshot.data!);
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final row = rows[index];
              if (row is String) {
                return Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    row,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                );
              }
              return TransactionItem(
                transactionData: row as SingleTransaction,
              );
            },
            childCount: rows.length,
          ),
        );
      },
    );
  }

  List<Object> _buildRows(List<SingleTransaction> transactions) {
    final rows = <Object>[];
    String? previousDay;
    for (final transaction in transactions) {
      final day = DateFormat('yyyy-MM-dd').format(transaction.date);
      if (day != previousDay) {
        rows.add(day);
        previousDay = day;
      }
      rows.add(transaction);
    }
    return rows;
  }
}

class _MonthHeaderDelegate extends SliverPersistentHeaderDelegate {
  _MonthHeaderDelegate(this.title);

  final String title;

  @override
  double get minExtent => 48;

  @override
  double get maxExtent => 48;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: overlapsContent ? 2 : 0,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MonthHeaderDelegate oldDelegate) =>
      title != oldDelegate.title;
}
