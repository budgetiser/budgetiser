import 'package:budgetiser/settings/services/setting_currency.dart';
import 'package:material_ui/material_ui.dart';

class SelectCurrencyListTile extends StatefulWidget {
  const SelectCurrencyListTile({super.key});

  @override
  State<SelectCurrencyListTile> createState() => _SelectCurrencyListTileState();
}

class _SelectCurrencyListTileState extends State<SelectCurrencyListTile> {
  final _currencyFormKey = GlobalKey<FormState>();
  final inputControllerCurrency = TextEditingController(text: '');

  @override
  void initState() {
    super.initState();
    SettingsCurrencyHandler.instance.loadCurrency();
  }

  @override
  void dispose() {
    inputControllerCurrency.dispose();
    super.dispose();
  }

  Future<void> _setCurrency(String currency) async {
    await SettingsCurrencyHandler.instance.setCurrency(currency);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: SettingsCurrencyHandler.instance.currencyNotifier,
      builder: (context, currency, child) {
        return ListTile(
          title: Text('Change Currency: $currency'),
          subtitle: const Text(
            'No effect on values',
          ),
          onTap: () async {
            await showDialog(
              context: context,
              builder: (BuildContext context) {
                return SimpleDialog(
                  title: const Text('Select Currency'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 25,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Has no effect on values',
                            style: TextStyle(fontSize: 16.0),
                          ),
                          const SizedBox(height: 8),
                          Semantics(
                            label: 'Currency',
                            textField: true,
                            child: TextFormField(
                              key: _currencyFormKey,
                              controller: inputControllerCurrency,
                              maxLength: 5,
                              decoration: const InputDecoration(
                                labelText: 'Currency',
                              ),
                              onFieldSubmitted: (value) async {
                                await _setCurrency(value);
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Semantics(
                                label: 'Cancel currency change',
                                button: true,
                                child: FloatingActionButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                  },
                                  backgroundColor: Colors.red,
                                  mini: true,
                                  child: const Icon(
                                    Icons.close,
                                    semanticLabel: 'Cancel',
                                  ),
                                ),
                              ),
                              Semantics(
                                label: 'Save currency',
                                button: true,
                                child: FloatingActionButton(
                                  onPressed: () async {
                                    await _setCurrency(
                                      inputControllerCurrency.text.toString(),
                                    );
                                    if (context.mounted) {
                                      Navigator.pop(context);
                                    }
                                  },
                                  backgroundColor: Colors.green,
                                  mini: true,
                                  child: const Icon(
                                    Icons.check,
                                    semanticLabel: 'Save',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
            inputControllerCurrency.clear();
          },
        );
      },
    );
  }
}
