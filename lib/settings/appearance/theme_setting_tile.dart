import 'package:budgetiser/settings/services/settings_stream.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeSettingTile extends StatefulWidget {
  const ThemeSettingTile({super.key});

  @override
  State<ThemeSettingTile> createState() => _ThemeSettingTileState();
}

class _ThemeSettingTileState extends State<ThemeSettingTile> {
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
      title: const Text('Theme'),
      subtitle: Text(_darkModes[_selectedDarkModeValue] ?? 'System'),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return SimpleDialog(
              title: const Text('Theme'),
              children: [
                RadioGroup<String>(
                  groupValue: _selectedDarkModeValue,
                  onChanged: (value) {
                    _setDarkMode(value);
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        title: const Text('System'),
                        leading: Semantics(
                          label: 'System',
                          checked: _selectedDarkModeValue == 'system',
                          inMutuallyExclusiveGroup: true,
                          excludeSemantics: true,
                          child: const Radio<String>(value: 'system'),
                        ),
                        onTap: () {
                          _setDarkMode('system');
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                        },
                      ),
                      ListTile(
                        title: const Text('Light'),
                        leading: Semantics(
                          label: 'Light',
                          checked: _selectedDarkModeValue == 'light',
                          inMutuallyExclusiveGroup: true,
                          excludeSemantics: true,
                          child: const Radio<String>(value: 'light'),
                        ),
                        onTap: () {
                          _setDarkMode('light');
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                        },
                      ),
                      ListTile(
                        title: const Text('Dark'),
                        leading: Semantics(
                          label: 'Dark',
                          checked: _selectedDarkModeValue == 'dark',
                          inMutuallyExclusiveGroup: true,
                          excludeSemantics: true,
                          child: const Radio<String>(value: 'dark'),
                        ),
                        onTap: () {
                          _setDarkMode('dark');
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                        },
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
