import 'package:budgetiser/help/screens/help.dart';
import 'package:budgetiser/notes/screens/notes_screen.dart';
import 'package:budgetiser/settings/appearance/appearance_screen.dart';
import 'package:budgetiser/settings/screens/about.dart';
import 'package:budgetiser/settings/screens/danger_zone.dart';
import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:material_ui/material_ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
  });
  static String routeID = 'settings';

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final body = ListView(
      children: <Widget>[
        ListTile(
          title: const Text('Appearance'),
          subtitle: const Text('Dark mode, app color and currency'),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const AppearanceScreen(),
              ),
            );
          },
        ),
        ListTile(
          title: const Text('Notes'),
          subtitle: const Text('View and edit your notes'),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => NotesScreen(),
              ),
            );
          },
        ),
        ListTile(
          title: const Text('Help'),
          subtitle: const Text('How to use Budgetiser'),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const HelpScreen(),
              ),
            );
          },
        ),
        ListTile(
          title: const Text(
            'Danger Zone',
            style: TextStyle(
              color: Colors.red,
            ),
          ),
          subtitle: const Text(
            'Manage stored data (im-/export)',
          ),
          onTap: () async {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const DangerZone(),
              ),
            );
          },
        ),
        ListTile(
          title: const Text('About'),
          subtitle: const Text(
            'Version, Source code, Website',
          ),
          onTap: () async {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const AboutScreen(),
              ),
            );
          },
        ),
      ],
    );

    return SafeScaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: body,
    );
  }
}
