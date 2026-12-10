import 'package:budgetiser/settings/services/setting_app_color.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppColorSettingTile extends StatefulWidget {
  const AppColorSettingTile({super.key});

  @override
  State<AppColorSettingTile> createState() => _AppColorSettingTileState();
}

class _AppColorSettingTileState extends State<AppColorSettingTile> {
  String _selectedAppColor = 'system';

  static const Map<String, String> _appColors = {
    'system': 'System',
    'blue': 'Blue',
    'green': 'Green',
    'orange': 'Orange',
    'purple': 'Purple',
    'red': 'Red',
    'teal': 'Teal',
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
      _selectedAppColor = preferences.getString('key-app-color') ?? 'system';
    });
  }

  Future<void> _setAppColor(String? value) async {
    if (value == null) return;

    setState(() {
      _selectedAppColor = value;
    });
    await AppColorSetting.instance.setAppColor(value);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: const Text('App color'),
      subtitle: Text(_appColors[_selectedAppColor] ?? 'System'),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return SimpleDialog(
              title: const Text('App color'),
              children: [
                RadioGroup<String>(
                  groupValue: _selectedAppColor,
                  onChanged: _setAppColor,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _appColors.entries
                        .map(
                          (entry) => ListTile(
                            title: Text(entry.value),
                            leading: Semantics(
                              label: entry.value,
                              checked: _selectedAppColor == entry.key,
                              inMutuallyExclusiveGroup: true,
                              excludeSemantics: true,
                              child: Radio<String>(value: entry.key),
                            ),
                            onTap: () => _setAppColor(entry.key),
                          ),
                        )
                        .toList(),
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
