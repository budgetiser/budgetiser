import 'package:badges/badges.dart' as badges;
import 'package:budgetiser/accounts/screens/account_form.dart';
import 'package:budgetiser/accounts/screens/account_screen.dart';
import 'package:budgetiser/accounts/widgets/account_multi_picker.dart';
import 'package:budgetiser/budgets/screens/budget_form.dart';
import 'package:budgetiser/budgets/screens/budgets_screen.dart';
import 'package:budgetiser/categories/picker/category_picker.dart';
import 'package:budgetiser/categories/screens/categories_screen.dart';
import 'package:budgetiser/categories/screens/category_form.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/home/screens/home_screen.dart';
import 'package:budgetiser/settings/screens/settings_screen.dart';
import 'package:budgetiser/shared/widgets/sort_by.dart';
import 'package:budgetiser/statistics/screens/stats_overview.dart';
import 'package:budgetiser/transactions/screens/transaction_form.dart';
import 'package:budgetiser/transactions/screens/transactions_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _ManageScreen { accounts, categories }

enum _AnalyzeScreen { statistics, budgets }

class NavBar extends StatefulWidget {
  const NavBar({
    super.key,
    this.initialIndex = 0,
  });

  final int initialIndex;

  @override
  State<NavBar> createState() => _NavBarState();
}

class _NavBarState extends State<NavBar> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  _ManageScreen _selectedManageScreen = _ManageScreen.accounts;
  late final TabController _manageTabController;
  _AnalyzeScreen _selectedAnalyzeScreen = _AnalyzeScreen.statistics;
  late final TabController _analyzeTabController;
  SortedByEnum _accountSort = SortedByEnum.numberDescending;
  List<Account> _transactionAccountsFilter = [];
  List<TransactionCategory> _transactionCategoriesFilter = [];
  final TextEditingController _transactionSearchController =
      TextEditingController();
  String _transactionSearchQuery = '';
  bool _isTransactionSearchOpen = false;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _manageTabController = TabController(
      length: _ManageScreen.values.length,
      vsync: this,
    );
    _manageTabController.addListener(_syncManageScreenSelection);
    _manageTabController.animation!.addListener(_syncManageScreenSelection);
    _analyzeTabController = TabController(
      length: _AnalyzeScreen.values.length,
      vsync: this,
    );
    _analyzeTabController.addListener(_syncAnalyzeScreenSelection);
    _analyzeTabController.animation!.addListener(_syncAnalyzeScreenSelection);
    _loadAccountSort();
  }

  void _selectMainIndex(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  void dispose() {
    _manageTabController.removeListener(_syncManageScreenSelection);
    _manageTabController.animation!.removeListener(_syncManageScreenSelection);
    _manageTabController.dispose();
    _analyzeTabController.removeListener(_syncAnalyzeScreenSelection);
    _analyzeTabController.animation!
        .removeListener(_syncAnalyzeScreenSelection);
    _analyzeTabController.dispose();
    _transactionSearchController.dispose();
    super.dispose();
  }

  void _syncManageScreenSelection() {
    final selectedIndex = _manageTabController.indexIsChanging
        ? _manageTabController.index
        : _manageTabController.animation?.value.round() ??
            _manageTabController.index;
    final selectedScreen = _ManageScreen.values[selectedIndex];
    if (_selectedManageScreen == selectedScreen) {
      return;
    }
    setState(() {
      _selectedManageScreen = selectedScreen;
    });
  }

  void _syncAnalyzeScreenSelection() {
    final selectedIndex = _analyzeTabController.indexIsChanging
        ? _analyzeTabController.index
        : _analyzeTabController.animation?.value.round() ??
            _analyzeTabController.index;
    final selectedScreen = _AnalyzeScreen.values[selectedIndex];
    if (_selectedAnalyzeScreen == selectedScreen) {
      return;
    }
    setState(() {
      _selectedAnalyzeScreen = selectedScreen;
    });
  }

  void _onTransactionSearchChanged(String value) {
    final searchQuery = value.trim();
    if (searchQuery == _transactionSearchQuery) {
      return;
    }
    setState(() {
      _transactionSearchQuery = searchQuery;
    });
  }

  void _closeTransactionSearch() {
    _transactionSearchController.clear();
    setState(() {
      _transactionSearchQuery = '';
      _isTransactionSearchOpen = false;
    });
  }

  void _showTransactionsForAccount(Account account) {
    _transactionAccountsFilter = [account];
    _transactionCategoriesFilter = [];
    _selectMainIndex(2);
  }

  Future<void> _loadAccountSort() async {
    final preferences = await SharedPreferences.getInstance();
    final savedSort = preferences.getString('key-account-screen-sorted-by');
    if (savedSort == null || !mounted) return;

    setState(() {
      _accountSort = stringToEnumSortedByEnum(savedSort);
    });
  }

  Future<void> _setAccountSort(SortedByEnum sort) async {
    setState(() {
      _accountSort = sort;
    });
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'key-account-screen-sorted-by',
      sort.toString(),
    );
  }

  void _showAccountFilter() {
    showDialog<void>(
      context: context,
      builder: (context) => AccountMultiPicker(
        onAccountsPickedCallback: (selected) {
          setState(() {
            _transactionAccountsFilter = selected;
          });
        },
        initialValues: _transactionAccountsFilter,
      ),
    );
  }

  void _showCategoryFilter() {
    showDialog<void>(
      context: context,
      builder: (context) => CategoryPicker.multi(
        onCategoryPickedCallbackMulti: (selected) {
          setState(() {
            _transactionCategoriesFilter = selected;
          });
        },
        initialValues: _transactionCategoriesFilter,
      ),
    );
  }

  List<Widget> _buildAppBarActions() {
    if (_selectedIndex == 0) {
      return [
        IconButton(
          tooltip: 'Settings',
          icon: const Icon(Icons.settings),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const SettingsScreen(),
              ),
            );
          },
        ),
      ];
    }

    if (_selectedIndex == 1) {
      return [
        if (_selectedManageScreen == _ManageScreen.accounts)
          SortByIconWidget(
            initialSort: _accountSort,
            onChangedCallback: _setAccountSort,
          ),
        IconButton(
          tooltip: _selectedManageScreen == _ManageScreen.accounts
              ? 'Create account'
              : 'Create category',
          icon: const Icon(Icons.add),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) =>
                    _selectedManageScreen == _ManageScreen.accounts
                        ? const AccountForm()
                        : const CategoryForm(),
              ),
            );
          },
        ),
      ];
    }

    if (_selectedIndex == 2) {
      return [
        if (_isTransactionSearchOpen)
          IconButton(
            tooltip: 'Close search',
            icon: const Icon(Icons.close),
            onPressed: _closeTransactionSearch,
          )
        else
          IconButton(
            tooltip: 'Search transactions',
            icon: const Icon(Icons.search),
            onPressed: () {
              setState(() => _isTransactionSearchOpen = true);
            },
          ),
        Semantics(
          label: 'filter by category',
          child: IconButton(
            tooltip: 'Filter by category',
            icon: badges.Badge(
              badgeContent: Text(
                _transactionCategoriesFilter.length.toString(),
                style: const TextStyle(fontSize: 12),
              ),
              showBadge: _transactionCategoriesFilter.isNotEmpty,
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
                _transactionAccountsFilter.length.toString(),
                style: const TextStyle(fontSize: 12),
              ),
              showBadge: _transactionAccountsFilter.isNotEmpty,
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

    if (_selectedIndex == 3 &&
        _selectedAnalyzeScreen == _AnalyzeScreen.budgets) {
      return [
        IconButton(
          tooltip: 'Create a new budget',
          icon: const Icon(Icons.add),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const BudgetForm(),
              ),
            );
          },
        ),
      ];
    }

    return const [];
  }

  Widget _buildManageScreenSelector() {
    return TabBar(
      controller: _manageTabController,
      tabs: const [
        Tab(
          height: 48,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_balance),
              SizedBox(width: 8),
              Text('Accounts'),
            ],
          ),
        ),
        Tab(
          height: 48,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.category_outlined),
              SizedBox(width: 8),
              Text('Categories'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyzeScreenSelector() {
    return TabBar(
      controller: _analyzeTabController,
      tabs: const [
        Tab(
          height: 48,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bar_chart),
              SizedBox(width: 8),
              Text('Statistics'),
            ],
          ),
        ),
        Tab(
          height: 48,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_balance_wallet),
              SizedBox(width: 8),
              Text('Budgets'),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _addTransaction() async {
    final wasCreated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => const TransactionForm(),
      ),
    );
    if (!mounted || wasCreated != true) return;

    _selectMainIndex(2);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaction saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _selectedIndex == 2 && _isTransactionSearchOpen
            ? TextField(
                controller: _transactionSearchController,
                autofocus: true,
                textAlignVertical: TextAlignVertical.center,
                decoration: const InputDecoration(
                  hintText: 'Search transactions',
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
                onChanged: _onTransactionSearchChanged,
              )
            : _selectedIndex == 1
                ? const Text('Manage')
                : Text(
                    [
                      'Home',
                      'Manage',
                      'Transactions',
                      'Analyze',
                    ][_selectedIndex],
                  ),
        actions: _buildAppBarActions(),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
            tooltip: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.manage_accounts),
            label: 'Manage',
            tooltip: 'Manage',
          ),
          BottomNavigationBarItem(
            icon: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.add,
                color: Theme.of(context).colorScheme.onPrimary,
                semanticLabel: 'Add transaction',
              ),
            ),
            label: 'Add',
            tooltip: 'Add transaction',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.swap_horiz),
            label: 'Transactions',
            tooltip: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Analyze',
            tooltip: 'Analyze',
          ),
        ],
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex < 2
            ? _selectedIndex
            : (_selectedIndex == 2 || _selectedIndex == 3
                ? _selectedIndex + 1
                : 4),
        selectedItemColor: Theme.of(context).colorScheme.primary,
        onTap: (index) {
          if (index == 2) {
            _addTransaction();
            return;
          }

          _selectMainIndex(index < 2 ? index : index - 1);
        },
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            HomeScreen(
              onViewTransactions: _showTransactionsForAccount,
            ),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: _buildManageScreenSelector(),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _manageTabController,
                    children: [
                      _KeepAlivePage(
                        key: const ValueKey(_ManageScreen.accounts),
                        child: AccountScreen(
                          currentSort: _accountSort,
                          onViewTransactions: _showTransactionsForAccount,
                        ),
                      ),
                      const _KeepAlivePage(
                        key: ValueKey(_ManageScreen.categories),
                        child: CategoriesScreen(embedded: true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            TransactionsScreen(
              initialAccountsFilter: _transactionAccountsFilter,
              initialCategoriesFilter: _transactionCategoriesFilter,
              searchQuery: _transactionSearchQuery,
              onSearchQueryChanged: _onTransactionSearchChanged,
              embedded: true,
            ),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: _buildAnalyzeScreenSelector(),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _analyzeTabController,
                    children: [
                      _KeepAlivePage(
                        key: const ValueKey(_AnalyzeScreen.statistics),
                        child: StatsOverview(
                          onViewTransactions: _showTransactionsForAccount,
                        ),
                      ),
                      const _KeepAlivePage(
                        key: ValueKey(_AnalyzeScreen.budgets),
                        child: BudgetScreen(embedded: true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin<_KeepAlivePage> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
