import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/models/transaction.dart';
import 'package:budgetiser/statistics/screens/sankey_chart/sankey_char_generator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:test/test.dart';

void main() {
  final dateRange = DateTimeRange(
    start: DateTime(2026),
    end: DateTime(2026, 12, 31),
  );
  final checking = Account(
    id: 1,
    name: 'Checking',
    icon: Icons.account_balance,
    color: const Color(0xff006600),
    balance: 0,
  );
  final savings = Account(
    id: 2,
    name: 'Savings',
    icon: Icons.savings,
    color: const Color(0xff000066),
    balance: 0,
  );
  final income = TransactionCategory(
    id: 1,
    name: 'Salary',
    icon: Icons.payments,
    color: const Color(0xff009900),
  );
  final expenses = TransactionCategory(
    id: 2,
    name: 'Expenses',
    icon: Icons.category,
    color: const Color(0xffcc3333),
  );

  SingleTransaction transaction({
    required int id,
    required double value,
    required TransactionCategory category,
    Account? account,
    Account? account2,
  }) {
    return SingleTransaction(
      id: id,
      title: 'Test $id',
      value: value,
      category: category,
      account: account ?? checking,
      account2: account2,
      description: null,
      date: DateTime(2026, 6, 1),
    );
  }

  String generate({
    required SankeyChartSettings settings,
    required List<SingleTransaction> transactions,
    List<Account>? selectedAccounts,
    List<Account>? allAccounts,
    List<TransactionCategory>? selectedCategories,
    List<TransactionCategory>? allCategories,
    Map<int, List<int>> parentList = const {},
  }) {
    return SankeyChart(settings: settings).generateSankeyChartFromData(
      accounts: selectedAccounts ?? [checking, savings],
      allAccounts: allAccounts ?? [checking, savings],
      categories: selectedCategories ?? [income, expenses],
      dateRange: dateRange,
      transactions: transactions,
      allCategories: allCategories ?? [income, expenses],
      parentList: parentList,
    );
  }

  test('generates income, expense, and transfer directions for SankeyMATIC',
      () {
    final output = generate(
      settings: SankeyChartSettings(
        applyCategoryHierarchy: false,
        combineTransactions: false,
        includeNodeColor: false,
        includeFlowColor: false,
        includeTypeAnnotations: false,
      ),
      transactions: [
        transaction(id: 1, value: 2000, category: income),
        transaction(id: 2, value: -500, category: expenses),
        transaction(
          id: 3,
          value: 1000,
          category: expenses,
          account2: savings,
        ),
      ],
    );

    expect(output, contains('Salary [2000.00] Checking\n'));
    expect(output, contains('Checking [500.00] Expenses\n'));
    expect(output, contains('Checking [1000.00] Savings\n'));
    expect(output, isNot(contains('transactions len:')));
  });

  test('routes hierarchical income and expense through ancestors', () {
    final incomeGroup = TransactionCategory(
      id: 3,
      name: 'Income',
      icon: Icons.category,
      color: const Color(0xff00aa00),
    );
    final living = TransactionCategory(
      id: 4,
      name: 'Living',
      icon: Icons.category,
      color: const Color(0xffaa0000),
    );
    final housing = TransactionCategory(
      id: 5,
      name: 'Housing',
      icon: Icons.category,
      color: const Color(0xffbb0000),
    );
    final rent = TransactionCategory(
      id: 6,
      name: 'Rent',
      icon: Icons.home,
      color: const Color(0xffcc0000),
    );
    final hierarchicalIncome = TransactionCategory(
      id: 7,
      name: 'Salary',
      icon: Icons.payments,
      color: const Color(0xff009900),
    );
    final output = generate(
      settings: SankeyChartSettings(
        includeNodeColor: false,
        includeFlowColor: false,
        includeTypeAnnotations: false,
      ),
      allCategories: [
        incomeGroup,
        living,
        housing,
        rent,
        hierarchicalIncome,
      ],
      parentList: {
        hierarchicalIncome.id: [incomeGroup.id],
        rent.id: [housing.id, living.id],
      },
      transactions: [
        transaction(id: 1, value: 1300, category: hierarchicalIncome),
        transaction(id: 2, value: -800, category: rent),
        transaction(
          id: 3,
          value: 500,
          category: expenses,
          account2: savings,
        ),
      ],
    );

    expect(output, contains('Salary [1300.00] Income\n'));
    expect(output, contains('Income [1300.00] Checking\n'));
    expect(output, contains('Checking [800.00] Living\n'));
    expect(output, contains('Living [800.00] Housing\n'));
    expect(output, contains('Housing [800.00] Rent\n'));
    expect(output, contains('Checking [500.00] Savings\n'));
  });

  test('combines matching transactions into one flow', () {
    final output = generate(
      settings: SankeyChartSettings(
        includeNodeColor: false,
        includeFlowColor: false,
        includeTypeAnnotations: false,
      ),
      transactions: [
        transaction(id: 1, value: -200, category: expenses),
        transaction(id: 2, value: -300, category: expenses),
      ],
    );

    expect(output, contains('Checking [500.00] Expenses\n'));
    expect(output.split('Checking [500.00] Expenses\n'), hasLength(2));
  });

  test('uses SankeyMATIC node and flow color syntax', () {
    final output = generate(
      settings: SankeyChartSettings(
        colorType: SankeyColorType.sankeyMatic,
        includeTypeAnnotations: false,
      ),
      transactions: [
        transaction(id: 1, value: 2000, category: income),
        transaction(id: 2, value: -2000, category: expenses),
      ],
    );

    expect(output, contains(': Checking #006600\n'));
    expect(output, contains(': Salary #009900\n'));
    expect(output, contains('Salary [2000.00] Checking #009900\n'));
    expect(output, contains('Checking [2000.00] Expenses #CC3333\n'));
    expect(output, isNot(contains('[#')));
  });

  test('defaults to SankeyDiagram.net color syntax', () {
    final output = generate(
      settings: SankeyChartSettings(
        includeTypeAnnotations: false,
      ),
      transactions: [
        transaction(id: 1, value: 2000, category: income),
        transaction(id: 2, value: -2000, category: expenses),
      ],
    );

    expect(output, contains('Salary [#009900]\n'));
    expect(output, contains('Expenses [#cc3333]\n'));
    expect(output, contains('Salary [2000.00] Checking [#009900]\n'));
    expect(output, contains('Checking [2000.00] Expenses [#cc3333]\n'));
    expect(output, isNot(contains(': Checking #')));
  });

  test('omits color output when color type is none', () {
    final output = generate(
      settings: SankeyChartSettings(
        colorType: SankeyColorType.none,
        includeTypeAnnotations: false,
      ),
      transactions: [
        transaction(id: 1, value: 2000, category: income),
        transaction(id: 2, value: -2000, category: expenses),
      ],
    );

    expect(output, contains('Salary [2000.00] Checking\n'));
    expect(output, contains('Checking [2000.00] Expenses\n'));
    expect(output, isNot(contains('#')));
  });

  test('labels account and category nodes with readable prefixes', () {
    final output = generate(
      settings: SankeyChartSettings(
        includeNodeColor: false,
        includeFlowColor: false,
      ),
      transactions: [
        transaction(id: 1, value: 2000, category: income),
        transaction(id: 2, value: -2000, category: expenses),
      ],
    );

    expect(output, contains('C - Salary [2000.00] A - Checking\n'));
    expect(output, contains('A - Checking [2000.00] C - Expenses\n'));
    expect(output, isNot(contains('[A]')));
    expect(output, isNot(contains('[C]')));
  });

  test('excludes unused node colors but includes hierarchy and transfer nodes',
      () {
    final emptyAccount = Account(
      id: 3,
      name: 'Empty account',
      icon: Icons.account_balance,
      color: const Color(0xff777777),
      balance: 0,
    );
    final root = TransactionCategory(
      id: 3,
      name: 'Housing',
      icon: Icons.home,
      color: const Color(0xffbb0000),
    );
    final rent = TransactionCategory(
      id: 4,
      name: 'Rent',
      icon: Icons.home,
      color: const Color(0xffcc0000),
    );
    final unusedCategory = TransactionCategory(
      id: 5,
      name: 'Unused',
      icon: Icons.category,
      color: const Color(0xff555555),
    );

    final output = generate(
      settings: SankeyChartSettings(
        colorType: SankeyColorType.sankeyMatic,
        includeTypeAnnotations: false,
      ),
      selectedAccounts: [checking],
      allAccounts: [checking, savings, emptyAccount],
      selectedCategories: [rent, unusedCategory],
      allCategories: [income, expenses, root, rent, unusedCategory],
      parentList: {
        rent.id: [root.id],
      },
      transactions: [
        transaction(id: 1, value: -800, category: rent),
        transaction(
          id: 2,
          value: 500,
          category: expenses,
          account2: savings,
        ),
      ],
    );

    expect(output, contains(': Checking #006600\n'));
    expect(output, contains(': Savings #000066\n'));
    expect(output, contains(': Housing #BB0000\n'));
    expect(output, contains(': Rent #CC0000\n'));
    expect(output, isNot(contains(':Empty account ')));
    expect(output, isNot(contains(':Unused ')));
  });
}
