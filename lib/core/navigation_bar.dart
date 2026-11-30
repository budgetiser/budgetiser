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

class _NavBarState extends State<NavBar> {
  int _selectedIndex = 0;
  _ManageScreen _selectedManageScreen = _ManageScreen.accounts;
  _AnalyzeScreen _selectedAnalyzeScreen = _AnalyzeScreen.statistics;
  SortedByEnum _accountSort = SortedByEnum.numberDescending;
  List<Account> _transactionAccountsFilter = [];
  List<TransactionCategory> _transactionCategoriesFilter = [];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _loadAccountSort();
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

    if (_selectedIndex == 1 &&
        _selectedManageScreen == _ManageScreen.accounts) {
      return [
        SortByIconWidget(
          initialSort: _accountSort,
          onChangedCallback: _setAccountSort,
        ),
      ];
    }

    if (_selectedIndex == 2) {
      return [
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

    return const [];
  }

  Widget _buildManageScreenSelector() {
    return SegmentedButton<_ManageScreen>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: _ManageScreen.accounts,
          icon: Icon(Icons.account_balance),
          label: Text('Accounts'),
        ),
        ButtonSegment(
          value: _ManageScreen.categories,
          icon: Icon(Icons.category_outlined),
          label: Text('Categories'),
        ),
      ],
      selected: {_selectedManageScreen},
      onSelectionChanged: (selection) {
        setState(() {
          _selectedManageScreen = selection.first;
        });
      },
    );
  }

  Widget _buildAnalyzeScreenSelector() {
    return SegmentedButton<_AnalyzeScreen>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: _AnalyzeScreen.statistics,
          icon: Icon(Icons.bar_chart),
          label: Text('Statistics'),
        ),
        ButtonSegment(
          value: _AnalyzeScreen.budgets,
          icon: Icon(Icons.account_balance_wallet),
          label: Text('Budgets'),
        ),
      ],
      selected: {_selectedAnalyzeScreen},
      onSelectionChanged: (selection) {
        setState(() {
          _selectedAnalyzeScreen = selection.first;
        });
      },
    );
  }

  // Different FABs depending on the screen:
  Widget? _buildFab() {
    switch (_selectedIndex) {
      case 1 when _selectedManageScreen == _ManageScreen.accounts:
        return FloatingActionButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const AccountForm(),
              ),
            );
          },
          heroTag: 'create-account',
          child: const Icon(Icons.add),
        );
      case 1 when _selectedManageScreen == _ManageScreen.categories:
        return FloatingActionButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const CategoryForm(),
              ),
            );
          },
          tooltip: 'Create a new category',
          heroTag: 'create-category',
          child: const Icon(
            Icons.add,
            semanticLabel: 'create category',
          ),
        );
      case 3 when _selectedAnalyzeScreen == _AnalyzeScreen.budgets:
        return FloatingActionButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const BudgetForm(),
              ),
            );
          },
          tooltip: 'Create a new budget',
          heroTag: 'create-budget',
          child: const Icon(
            Icons.add,
            semanticLabel: 'create budget',
          ),
        );
      case 2:
        return FloatingActionButton(
          child: const Icon(
            Icons.add,
            semanticLabel: 'add transaction',
          ),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const TransactionForm(),
              ),
            );
          },
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _selectedIndex == 1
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
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.manage_accounts),
            label: 'Manage',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.swap_horiz),
            label: 'Transactions',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Analyze',
          ),
        ],
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        onTap: (index) {
          setState(() => _selectedIndex = index);
        },
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            const HomeScreen(),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Center(
                    child: _buildManageScreenSelector(),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedManageScreen.index,
                    children: [
                      AccountScreen(currentSort: _accountSort),
                      const CategoriesScreen(embedded: true),
                    ],
                  ),
                ),
              ],
            ),
            TransactionsScreen(
              initialAccountsFilter: _transactionAccountsFilter,
              initialCategoriesFilter: _transactionCategoriesFilter,
              embedded: true,
            ),
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Center(
                    child: _buildAnalyzeScreenSelector(),
                  ),
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedAnalyzeScreen.index,
                    children: [
                      const StatsOverview(),
                      const BudgetScreen(embedded: true),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFab(),
    );
  }
}
