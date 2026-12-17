import 'package:budgetiser/core/database/models/transaction.dart';
import 'package:budgetiser/shared/widgets/balance_text.dart';
import 'package:budgetiser/shared/widgets/selectable/selectable_icon.dart';
import 'package:budgetiser/transactions/screens/transaction_form.dart';
import 'package:budgetiser/transactions/widgets/visualize_transaction_small.dart';
import 'package:material_ui/material_ui.dart';

class TransactionItem extends StatelessWidget {
  static const double dayLabelExtent = 24;

  /// Displays a transaction as widget
  const TransactionItem({
    super.key,
    required this.transactionData,
    this.dayLabel,
  });

  final SingleTransaction transactionData;
  final String? dayLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'transaction named ${transactionData.title}',
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => TransactionForm(
                initialSingleTransactionData: transactionData,
              ),
            ),
          ),
        },
        child: Container(
          margin: EdgeInsets.fromLTRB(
            8,
            dayLabel == null ? 8 : 4,
            8,
            dayLabel == null ? 8 : 4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dayLabel != null)
                SizedBox(
                  height: dayLabelExtent,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        dayLabel!,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  SelectableIcon(
                    transactionData.category,
                    size: 40,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                transactionData.title,
                                maxLines: 1,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyLarge!
                                    .copyWith(overflow: TextOverflow.ellipsis),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TransactionAccountVisualizationSmall(
                              transaction: transactionData,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 16),
                                child: Text(
                                  transactionData.description ?? '',
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  textWidthBasis: TextWidthBasis.parent,
                                ),
                              ),
                            ),
                            BalanceText(
                              transactionData.value,
                              isColored: transactionData.account2 == null &&
                                  transactionData.value != 0,
                              hasPrefix: transactionData.account2 == null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
