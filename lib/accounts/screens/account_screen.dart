import 'package:budgetiser/accounts/screens/account_form.dart';
import 'package:budgetiser/accounts/widgets/account_item.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/shared/widgets/divider_with_text.dart';
import 'package:budgetiser/shared/widgets/empty_screen.dart';
import 'package:budgetiser/shared/widgets/sort_by.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    this.currentSort = SortedByEnum.numberDescending,
    this.onViewTransactions,
  });

  static String routeID = 'account';

  final SortedByEnum currentSort;
  final ValueChanged<Account>? onViewTransactions;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  void _refreshAccountList() {
    if (mounted) setState(() {});
  }

  int sortFunction(Account a, Account b) {
    switch (widget.currentSort) {
      case SortedByEnum.nameDescending:
        return b.name.compareTo(a.name);
      case SortedByEnum.nameAscending:
        return a.name.compareTo(b.name);
      case SortedByEnum.numberDescending:
        return b.balance.compareTo(a.balance);
      case SortedByEnum.numberAscending:
        return a.balance.compareTo(b.balance);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: screenContent(),
    );
  }

  Widget screenContent() {
    return Consumer2<AccountModel, TransactionModel>(
      builder: (context, model, transactionModel, child) {
        return FutureBuilder<List<Account>>(
          future: model.getAllAccounts(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }
            if (snapshot.hasError) {
              return const Text('Oops!');
            }
            if (snapshot.data!.isEmpty) {
              return EmptyScreen(
                onPressed: const AccountForm(),
                type: 'account',
              );
            }
            snapshot.data!.sort(sortFunction);
            var accountList =
                snapshot.data!.where((element) => !element.archived).toList();
            var archivedAccountList =
                snapshot.data!.where((element) => element.archived).toList();
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    padding: archivedAccountList.isEmpty
                        ? const EdgeInsets.only(bottom: 80)
                        : const EdgeInsets.only(bottom: 0),
                    itemCount: accountList.length,
                    itemBuilder: (BuildContext context, int index) {
                      return AccountItem(
                        accountData: accountList[index],
                        onAccountChanged: _refreshAccountList,
                        onViewTransactions: widget.onViewTransactions,
                      );
                    },
                  ),
                  ...archivedAccounts(archivedAccountList),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<Widget> archivedAccounts(List<Account> archivedAccountList) {
    if (archivedAccountList.isEmpty) return [];
    return [
      const Padding(
        padding: EdgeInsets.all(8.0),
        child: DividerWithText('Archived'),
      ),
      ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: true,
        itemCount: archivedAccountList.length,
        padding: const EdgeInsets.only(bottom: 80),
        itemBuilder: (BuildContext context, int index) {
          return AccountItem(
            accountData: archivedAccountList[index],
            onAccountChanged: _refreshAccountList,
            onViewTransactions: widget.onViewTransactions,
          );
        },
      ),
    ];
  }
}
