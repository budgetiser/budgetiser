import 'package:budgetiser/settings/services/settings_stream.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DarkModeSettingTile extends StatefulWidget {
  const DarkModeSettingTile({super.key});

  @override
  State<DarkModeSettingTile> createState() => _DarkModeSettingTileState();
}

class _DarkModeSettingTileState extends State<DarkModeSettingTile> {
  String _selectedDarkModeValue = 'system';

  static const Map<String, String> _darkModes = {
    'system': 'System',
    'light': 'Light',
    'dark': 'Dark',
  };

  @override
  void initState() {
    super.initState();
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _selectedDarkModeValue =
          preferences.getString('key-themeMode') ?? 'system';
    });
  }

  void _setDarkMode(String? value) {
    if (value == null) return;

    setState(() {
      _selectedDarkModeValue = value;
    });
    SettingsStreamClass.instance.setThemeModeFromString(value);
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: const Text('Dark mode'),
      subtitle: Text(_darkModes[_selectedDarkModeValue] ?? 'System'),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return SimpleDialog(
              title: const Text('Dark mode'),
              children: [
                RadioGroup<String>(
                  groupValue: _selectedDarkModeValue,
                  onChanged: (value) {
                    _setDarkMode(value);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        title: Text('System'),
                        leading: Radio<String>(value: 'system'),
                      ),
                      ListTile(
                        title: Text('Light'),
                        leading: Radio<String>(value: 'light'),
                      ),
                      ListTile(
                        title: Text('Dark'),
                        leading: Radio<String>(value: 'dark'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
