import 'package:budgetiser/budgets/screens/budget_form.dart';
import 'package:budgetiser/budgets/widgets/budget_item.dart';
import 'package:budgetiser/core/database/models/budget.dart';
import 'package:budgetiser/core/database/provider/budget_provider.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/shared/widgets/divider_with_text.dart';
import 'package:budgetiser/shared/widgets/empty_screen.dart';
import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:grouped_list/grouped_list.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({
    super.key,
    this.embedded = false,
  });

  static String routeID = 'budgets';

  final bool embedded;

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  BudgetModel? _budgetModel;
  TransactionModel? _transactionModel;
  CategoryModel? _categoryModel;
  late Future<List<Budget>> _budgetsFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final budgetModel = Provider.of<BudgetModel>(context);
    final transactionModel = Provider.of<TransactionModel>(context);
    final categoryModel = Provider.of<CategoryModel>(context);
    if (identical(_budgetModel, budgetModel) &&
        identical(_transactionModel, transactionModel) &&
        identical(_categoryModel, categoryModel)) {
      return;
    }

    _budgetModel?.removeListener(_reloadBudgets);
    _transactionModel?.removeListener(_reloadBudgets);
    _categoryModel?.removeListener(_reloadBudgets);
    _budgetModel = budgetModel..addListener(_reloadBudgets);
    _transactionModel = transactionModel..addListener(_reloadBudgets);
    _categoryModel = categoryModel..addListener(_reloadBudgets);
    _budgetsFuture = budgetModel.getAllBudgets();
  }

  void _reloadBudgets() {
    _budgetsFuture = _budgetModel!.getAllBudgets();
  }

  @override
  void dispose() {
    _budgetModel?.removeListener(_reloadBudgets);
    _transactionModel?.removeListener(_reloadBudgets);
    _categoryModel?.removeListener(_reloadBudgets);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<List<Budget>>(
      future: _budgetsFuture,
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
            onPressed: const BudgetForm(),
            type: 'budget',
          );
        }
        return _screenContent(snapshot.data!);
      },
    );

    if (widget.embedded) return body;

    return SafeScaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: const [],
      ),
      body: body,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const BudgetForm(),
            ),
          );
        },
        heroTag: 'create-budget',
        child: const Icon(
          Icons.add,
          semanticLabel: 'create budget',
        ),
      ),
    );
  }

  Widget _screenContent(List<Budget> budgets) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: GroupedListView<Budget, IntervalUnit>(
        elements: budgets,
        physics: const AlwaysScrollableScrollPhysics(),
        groupBy: (budget) => budget.intervalUnit,
        itemBuilder: (context, element) => BudgetItem(budget: element),
        groupSeparatorBuilder: (unit) => DividerWithText(unit.label),
        groupComparator: (value1, value2) =>
            Enum.compareByIndex(value1, value2),
      ),
    );
  }
}
