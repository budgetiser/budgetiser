import 'package:budgetiser/settings/appearance/select_currency_list_tile.dart';
import 'package:budgetiser/settings/appearance/app_color_setting_tile.dart';
import 'package:budgetiser/settings/appearance/dark_mode_setting_tile.dart';
import 'package:material_ui/material_ui.dart';

class AppearanceScreen extends StatefulWidget {
  const AppearanceScreen({super.key});

  @override
  State<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends State<AppearanceScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(
        children: [
          const DarkModeSettingTile(),
          const AppColorSettingTile(),
          const SelectCurrencyListTile(),
        ],
      ),
    );
  }
}
