import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:flutter/services.dart';
import 'package:markdown_widget/widget/markdown.dart';
import 'package:material_ui/material_ui.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  static String routeID = 'help';

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  late Future<String> _helpContent;

  @override
  void initState() {
    super.initState();
    _loadHelpContent();
  }

  void _loadHelpContent() {
    _helpContent = rootBundle.loadString('assets/how-to.md');
  }

  void _retryLoadingHelp() {
    setState(_loadHelpContent);
  }

  @override
  Widget build(BuildContext context) {
    return SafeScaffold(
      appBar: AppBar(
        title: const Text(
          'Help',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: FutureBuilder<String>(
          future: _helpContent,
          builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Unable to load help content: ${snapshot.error}'),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _retryLoadingHelp,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }
            String data = snapshot.data!
                .replaceAll('](images/', '](resource:assets/images/');
            return MarkdownWidget(
              data: data,
              selectable: false,
            );
          },
        ),
      ),
    );
  }
}
