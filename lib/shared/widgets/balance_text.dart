import 'package:budgetiser/settings/services/setting_currency.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class BalanceText extends StatelessWidget {
  /// Widget to display a currency number with the correct currency symbol.
  /// Number is colored based on the [value]
  const BalanceText(
    this.value, {
    this.hasPrefix = true,
    this.isColored = true,
    super.key,
  });

  final double value;
  final bool hasPrefix;
  final bool isColored;

  static final NumberFormat _numberFormat = NumberFormat('#,##0.00', 'de_DE');

  @override
  Widget build(BuildContext context) {
    TextStyle textStyle = Theme.of(context).textTheme.bodyMedium!;
    String prefix = '';
    if (value >= 0) {
      if (isColored) {
        textStyle = textStyle.copyWith(
          color: Colors.green,
        );
      }
      if (hasPrefix) {
        prefix = '+ ';
      }
    } else {
      if (isColored) {
        textStyle = textStyle.copyWith(
          color: Colors.red,
        );
      }
      if (hasPrefix) {
        prefix = '- ';
      }
    }
    return ValueListenableBuilder<String>(
      valueListenable: SettingsCurrencyHandler.instance.currencyNotifier,
      builder: (context, currency, child) {
        return Text(
          '$prefix${_numberFormat.format(value.abs())} $currency',
          style: textStyle,
        );
      },
    );
  }
}
