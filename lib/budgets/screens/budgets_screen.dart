import 'package:budgetiser/budgets/screens/budget_form.dart';
import 'package:budgetiser/budgets/widgets/budget_item.dart';
import 'package:budgetiser/core/database/models/budget.dart';
import 'package:budgetiser/core/database/provider/budget_provider.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/shared/widgets/divider_with_text.dart';
import 'package:budgetiser/shared/widgets/empty_screen.dart';
import 'package:grouped_list/grouped_list.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class BudgetScreen extends StatelessWidget {
  const BudgetScreen({
    super.key,
    this.embedded = false,
  });

  static String routeID = 'budgets';

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final body = Consumer3<BudgetModel, TransactionModel, CategoryModel>(
      builder: (context, model, transactionModel, categoryModel, child) {
        return FutureBuilder<List<Budget>>(
          future: model.getAllBudgets(),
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
      },
    );

    if (embedded) {
      return body;
    }

    return Scaffold(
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
        groupBy: (budget) => budget.intervalUnit,
        itemBuilder: (context, element) => BudgetItem(budget: element),
        groupSeparatorBuilder: (unit) => DividerWithText(unit.label),
        groupComparator: (value1, value2) =>
            Enum.compareByIndex(value1, value2),
      ),
    );
  }
}
