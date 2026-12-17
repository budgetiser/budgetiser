import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/models/selectable.dart';
import 'package:budgetiser/core/database/models/transaction.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/shared/utils/date_utils.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

enum SankeyColorType {
  none,
  sankeyDiagramNet,
  sankeyMatic,
}

class Flow {
  Selectable source;
  Selectable target;
  double value;
  Color color;

  Flow({
    required this.source,
    required this.target,
    required this.value,
    required this.color,
  }) : assert(value >= 0);

  Flow copyWith({required Selectable source}) {
    return Flow(
      source: source,
      target: target,
      value: value,
      color: color,
    );
  }
}

class SankeyChartSettings {
  bool combineTransactions;
  bool applyCategoryHierarchy;
  bool includeTypeAnnotations;
  bool includeNodeColor;
  bool includeFlowColor;
  bool excludeUnusedNodeColors;
  SankeyColorType colorType;

  /// * [applyCategoryHierarchy] - If true, transactions apply to the category hierarchy. If false, transactions are direct from account to category.
  /// * [combineTransactions] - If true, transactions with the same source and target will be combined.
  /// * [includeFlowColor] - If true, the flow color is included in the output. Color is based on the source node.
  /// * [includeNodeColor] - If true, the account and category node colors are included in the output.
  /// * [excludeUnusedNodeColors] - If true, node colors are included only for nodes in non-zero flows.
  /// * [includeTypeAnnotations] - If true, the account and category names are appended with their type.
  SankeyChartSettings({
    this.applyCategoryHierarchy = true,
    this.combineTransactions = true,
    this.includeFlowColor = true,
    this.includeNodeColor = true,
    this.excludeUnusedNodeColors = true,
    this.includeTypeAnnotations = true,
    this.colorType = SankeyColorType.sankeyDiagramNet,
  }) : assert(
          (combineTransactions && applyCategoryHierarchy) ||
              (!combineTransactions && !applyCategoryHierarchy),
          'combineTransactions and applyCategoryHierarchy must both be true or both be false',
        );
}

class SankeyChart {
  SankeyChartSettings settings;

  /// Generates a string that can be used to generate a sankey chart.
  ///
  /// Use the [generateSankeyChart] method to generate a string that can be used to generate a sankey chart.
  SankeyChart({
    required this.settings,
  });

  /// Generates a string that can be used to generate a sankey chart.
  Future<String> generateSankeyChart(
    BuildContext context,
    List<Account> accounts,
    List<TransactionCategory> categories,
    DateTimeRange dateRange,
  ) async {
    final accountModel = Provider.of<AccountModel>(context, listen: false);
    final transactionModel =
        Provider.of<TransactionModel>(context, listen: false);
    final categoryModel = Provider.of<CategoryModel>(context, listen: false);

    final allAccounts = await accountModel.getAllAccounts();
    final transactions = await transactionModel.getFilteredTransactions(
      dateTimeRange: dateRange,
      accounts: accounts,
      categories: categories,
      fullAccountList: allAccounts,
    );
    final allCategories = await categoryModel.getAllCategories();
    final parentList = await categoryModel.getParentsList();

    return generateSankeyChartFromData(
      accounts: accounts,
      allAccounts: allAccounts,
      categories: categories,
      dateRange: dateRange,
      transactions: transactions,
      allCategories: allCategories,
      parentList: parentList,
    );
  }

  String generateSankeyChartFromData({
    required List<Account> accounts,
    required List<Account> allAccounts,
    required List<TransactionCategory> categories,
    required DateTimeRange dateRange,
    required List<SingleTransaction> transactions,
    required List<TransactionCategory> allCategories,
    required Map<int, List<int>> parentList,
  }) {
    final flows = _buildFlows(
      transactions,
      allCategories,
      parentList,
    );
    String returnString =
        '// Budgetiser export from ${dateAsDDMMYYYY(dateRange.start)} to ${dateAsDDMMYYYY(dateRange.end)}\n';
    if (settings.colorType != SankeyColorType.none &&
        settings.includeNodeColor) {
      var accountsToColor = accounts;
      var categoriesToColor = categories;
      if (settings.excludeUnusedNodeColors) {
        final usedAccountIds = <int>{};
        final usedCategoryIds = <int>{};
        for (final flow in flows.where((flow) => flow.value != 0)) {
          for (final node in [flow.source, flow.target]) {
            if (node is Account) {
              usedAccountIds.add(node.id);
            } else if (node is TransactionCategory) {
              usedCategoryIds.add(node.id);
            }
          }
        }
        accountsToColor = allAccounts
            .where((account) => usedAccountIds.contains(account.id))
            .toList();
        categoriesToColor = allCategories
            .where((category) => usedCategoryIds.contains(category.id))
            .toList();
      }
      returnString += settings.colorType == SankeyColorType.sankeyDiagramNet
          ? '\n// Node colors:\n'
          : '\n// Account colors:\n';
      returnString += _generateAccountList(accountsToColor);
      if (settings.colorType == SankeyColorType.sankeyMatic) {
        returnString += '\n// Category colors:\n';
      }
      returnString += _generateCategoryList(categoriesToColor);
    }
    returnString += '\n// Transactions:\n';
    returnString += _generateTransactionList(flows);

    return returnString;
  }

  /// Adds color declarations for each category in the selected color format.
  String _generateCategoryList(List<TransactionCategory> categories) {
    String returnString = '';
    for (TransactionCategory category in categories) {
      returnString += _generateNodeColorLine(category);
    }
    return returnString;
  }

  /// Adds color declarations for each account in the selected color format.
  String _generateAccountList(List<Account> accounts) {
    String returnString = '';
    for (Account account in accounts) {
      returnString += _generateNodeColorLine(account);
    }
    return returnString;
  }

  String _generateNodeColorLine(Selectable node) {
    final name = nodeName(node);
    final hexColor = _hexString(node.color);
    return switch (settings.colorType) {
      SankeyColorType.none => '',
      SankeyColorType.sankeyDiagramNet => '$name [${hexColor.toLowerCase()}]\n',
      SankeyColorType.sankeyMatic => ': $name $hexColor\n',
    };
  }

  /// Converts a [Color] to a hex string (#000000) without the alpha channel.
  String _hexString(Color color) {
    return colorToHex(
      color,
      enableAlpha: false,
      includeHashSign: true,
    );
  }

  /// Generates a list of transactions in the format:
  ///
  /// 'SourceNodeName [Amount] TargetNodeName'
  ///
  /// If [combineTransactions] is true, transactions with the same source and target will be combined.
  /// If [includeTypeAnnotations] is true, the account and category names are appended with their type.
  List<Flow> _buildFlows(
    List<SingleTransaction> allTransactions,
    List<TransactionCategory> allCategories,
    Map<int, List<int>> parentList,
  ) {
    List<SingleTransaction> mergedTransactions;
    if (settings.combineTransactions) {
      mergedTransactions = _mergeTransactions(allTransactions);
    } else {
      mergedTransactions = allTransactions;
    }

    List<Flow> finalTransactions;
    if (settings.applyCategoryHierarchy) {
      finalTransactions = _applyCategoryHierarchy(
        allCategories,
        parentList,
        mergedTransactions,
      );
    } else {
      finalTransactions = _toFlows(mergedTransactions);
    }
    return finalTransactions;
  }

  String _generateTransactionList(List<Flow> flows) {
    String returnString = '';
    // build the string
    for (Flow transaction in flows) {
      returnString += _generateTransactionString(
        transaction,
      );
    }
    return returnString;
  }

  String _generateTransactionString(
    Flow flow,
  ) {
    var returnString =
        '${nodeName(flow.source)} [${flow.value.toStringAsFixed(2)}] ${nodeName(flow.target)}';
    if (settings.includeFlowColor) {
      switch (settings.colorType) {
        case SankeyColorType.none:
          break;
        case SankeyColorType.sankeyDiagramNet:
          returnString += ' [${_hexString(flow.color).toLowerCase()}]';
        case SankeyColorType.sankeyMatic:
          returnString += ' ${_hexString(flow.color)}';
      }
    }
    returnString += '\n';
    return returnString;
  }

  /// Gets the name of a node with type annotations if [includeTypeAnnotations] is true.
  String nodeName(Selectable node) {
    return (settings.includeTypeAnnotations
            ? (node.runtimeType == TransactionCategory ? 'C - ' : 'A - ')
            : '') +
        node.name;
  }

  /// Merges transactions with the same source and target.
  List<SingleTransaction> _mergeTransactions(
    List<SingleTransaction> allTransactions,
  ) {
    Map<String, SingleTransaction> mergedTransactions = {};

    for (SingleTransaction transaction in allTransactions) {
      // Generate a key based on source and target to identify unique paths
      // also this way negative and positive transactions are kept separate
      String key = transaction.value <= 0
          ? '${transaction.account.name}=${transaction.category.name}'
          : '${transaction.category.name}=${transaction.account.name}';
      if (transaction.account2 != null) {
        key += '=${transaction.account2!.name}';
      }

      if (mergedTransactions.containsKey(key)) {
        mergedTransactions[key]!.value += transaction.value;
      } else {
        mergedTransactions[key] = transaction;
      }
    }

    return mergedTransactions.values.toList();
  }

  // Change signature to accept CategoryModel instead of BuildContext
  List<Flow> _applyCategoryHierarchy(
    List<TransactionCategory> allCategories,
    Map<int, List<int>> parentList,
    List<SingleTransaction> mergedTransactions,
  ) {
    List<Flow> finalTransactions = [];
    final categoriesById = {
      for (final category in allCategories) category.id: category,
    };
    for (SingleTransaction transaction in mergedTransactions) {
      if (transaction.account2 != null) {
        finalTransactions.add(
          Flow(
            source: transaction.account,
            target: transaction.account2!,
            value: transaction.value,
            color: transaction.category.color,
          ),
        );
        continue;
      }
      if (!parentList.containsKey(transaction.category.id)) {
        if (transaction.value < 0) {
          finalTransactions.add(
            Flow(
              source: transaction.account,
              target: transaction.category,
              value: transaction.value.abs(),
              color: transaction.category.color,
            ),
          );
        } else {
          finalTransactions.add(
            Flow(
              source: transaction.category,
              target: transaction.account,
              value: transaction.value,
              color: transaction.category.color,
            ),
          );
        }
      } else {
        final parents = parentList[transaction.category.id]!;
        if (transaction.value < 0) {
          Selectable lastSource = transaction.account;
          for (final parent in parents.reversed) {
            final parentCategory = categoriesById[parent]!;
            finalTransactions.add(
              Flow(
                source: lastSource,
                target: parentCategory,
                value: transaction.value.abs(),
                color: transaction.category.color,
              ),
            );
            lastSource = parentCategory;
          }
          finalTransactions.add(
            Flow(
              source: lastSource,
              target: transaction.category,
              value: transaction.value.abs(),
              color: transaction.category.color,
            ),
          );
        } else {
          Selectable lastTarget = transaction.category;
          for (final parent in parents) {
            final parentCategory = categoriesById[parent]!;
            finalTransactions.add(
              Flow(
                source: lastTarget,
                target: parentCategory,
                value: transaction.value.abs(),
                color: transaction.category.color,
              ),
            );
            lastTarget = parentCategory;
          }
          finalTransactions.add(
            Flow(
              source: lastTarget,
              target: transaction.account,
              value: transaction.value.abs(),
              color: transaction.category.color,
            ),
          );
        }
      }
    }
    return finalTransactions;
  }

  List<Flow> _toFlows(List<SingleTransaction> transactions) {
    List<Flow> flows = [];
    for (SingleTransaction transaction in transactions) {
      if (transaction.account2 != null) {
        flows.add(
          Flow(
            source: transaction.account,
            target: transaction.account2!,
            value: transaction.value.abs(),
            color: transaction.category.color,
          ),
        );
        continue;
      }
      if (transaction.value < 0) {
        flows.add(
          Flow(
            source: transaction.account,
            target: transaction.category,
            value: transaction.value.abs(),
            color: transaction.category.color,
          ),
        );
      } else {
        flows.add(
          Flow(
            source: transaction.category,
            target: transaction.account,
            value: transaction.value,
            color: transaction.category.color,
          ),
        );
      }
    }
    return flows;
  }
}
