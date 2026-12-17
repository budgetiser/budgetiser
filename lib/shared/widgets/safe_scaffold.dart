import 'package:material_ui/material_ui.dart';

class SafeScaffold extends StatelessWidget {
  const SafeScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: SafeArea(
        top: appBar == null,
        child: body,
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}
