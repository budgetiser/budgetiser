import 'dart:typed_data';

import 'package:budgetiser/core/database/database.dart';
import 'package:budgetiser/core/database/temporary_data/dataset.dart';
import 'package:budgetiser/shared/widgets/dialogs/confirmation_dialog.dart';
import 'package:budgetiser/shared/widgets/divider_with_text.dart';
import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class DangerZone extends StatelessWidget {
  const DangerZone({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeScaffold(
      appBar: AppBar(
        title: const Text(
          'Danger Zone',
        ),
      ),
      body: Center(
        child: ListView(
          children: [
            const DividerWithText('Backup'),
            ListTile(
              title: const Text('Backup data'),
              subtitle: const Text(
                'Generates a \'.json\' file with all app data.',
              ),
              onTap: () async {
                DateTime now = DateTime.now();
                String dtSuffix = DateFormat('yyyyMMdd_HHmm').format(now);
                Uint8List databaseContent =
                    await DatabaseHelper.instance.getDatabaseContentAsJson();

                Uri? outputFile = await FilePicker.saveFile(
                  fileName: 'budgetiser_$dtSuffix.json',
                  bytes: databaseContent,
                );

                if (outputFile == null) {
                  // User canceled the picker
                }
              },
            ),
            ListTile(
              title: const Text('Export data (JSON)'),
              subtitle: const Text(
                'Export app data to easy to read json format. (no import supported)',
              ),
              onTap: () async {
                DateTime now = DateTime.now();
                String dtSuffix = DateFormat('yyyyMMdd_HHmm').format(now);
                Uint8List databaseContent = await DatabaseHelper.instance
                    .getDatabaseContentAsPrettyJson();

                Uri? outputFile = await FilePicker.saveFile(
                  fileName: 'budgetiser_pretty_$dtSuffix.json',
                  bytes: databaseContent,
                );

                if (outputFile == null) {
                  // User canceled the picker
                }
              },
            ),
            ListTile(
              title: const Text('Backup database'),
              subtitle: const Text(
                'Exports the database file. No app settings included. Also works with corrupted data.',
              ),
              onTap: () async {
                DateTime now = DateTime.now();
                String dtSuffix = DateFormat('yyyyMMdd_HHmm').format(now);
                Uint8List databaseContent =
                    await DatabaseHelper.instance.getDatabaseContent();

                Uri? outputFile = await FilePicker.saveFile(
                  fileName: 'budgetiser_data_$dtSuffix.db',
                  bytes: databaseContent,
                );

                if (outputFile == null) {
                  // User canceled the picker
                }
              },
            ),
            const DividerWithText('Restore'),
            ListTile(
              title: const Text(
                'Restore data',
                style: TextStyle(
                  color: Colors.red,
                ),
              ),
              subtitle: const Text(
                'Imports a compatible \'.json\' data file. App settings included.',
              ),
              onTap: () {
                showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext context) {
                    return ConfirmationDialog(
                      title: 'Attention',
                      description:
                          'Importing a json file will overwrite all existing data in the app. This action cannot be undone!',
                      onSubmitCallback: () async {
                        PlatformFile? pickedFile = await FilePicker.pickFile(
                          allowedExtensions: ['json'],
                          type: FileType.custom,
                        );

                        if (pickedFile == null) {
                          return false;
                        }
                        String? filePath = pickedFile.path;
                        if (filePath == null) {
                          throw StateError('The selected file has no path.');
                        }

                        await DatabaseHelper.instance
                            .setDatabaseContentWithJson(filePath);
                        return true;
                      },
                    );
                  },
                );
              },
            ),
            ListTile(
              title: const Text(
                'Restore from database-file',
                style: TextStyle(
                  color: Colors.red,
                ),
              ),
              subtitle: const Text(
                'Imports a database-file.',
              ),
              onTap: () {
                showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext context) {
                    return ConfirmationDialog(
                      title: 'Attention',
                      description:
                          'Importing a database file will overwrite all existing data in the app '
                          '(excluding some preferential settings). This action cannot be undone!',
                      onSubmitCallback: () async {
                        PlatformFile? pickedFile = await FilePicker.pickFile(
                          type: FileType.any,
                        );

                        if (pickedFile == null) {
                          return false;
                        }
                        String? filePath = pickedFile.path;
                        if (filePath == null || !filePath.endsWith('.db')) {
                          throw StateError(
                            'Select a .db file with a valid path.',
                          );
                        }
                        await DatabaseHelper.instance
                            .importDatabaseFromPath(filePath);
                        return true;
                      },
                    );
                  },
                );
              },
            ),
            const DividerWithText('Reset app'),
            ListTile(
              title: const Text(
                'Reset DB',
                style: TextStyle(
                  color: Colors.red,
                ),
              ),
              subtitle: const Text(
                'Clear all entries',
              ),
              onTap: () {
                showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (BuildContext context) {
                    return ConfirmationDialog(
                      title: 'Attention',
                      description:
                          'This action cannot be undone! All data will be lost.',
                      onSubmitCallback: () async {
                        await DatabaseHelper.instance.resetDB();
                        return true;
                      },
                    );
                  },
                );
              },
            ),
            ListTile(
              title: const Text(
                'Reset and fill DB',
                style: TextStyle(
                  color: Colors.red,
                ),
              ),
              subtitle: const Text(
                'Clear all entries and fill with demo data',
              ),
              onTap: () {
                showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const _DatasetResetDialog(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DatasetResetDialog extends StatefulWidget {
  const _DatasetResetDialog();

  @override
  State<_DatasetResetDialog> createState() => _DatasetResetDialogState();
}

class _DatasetResetDialogState extends State<_DatasetResetDialog> {
  bool _isSubmitting = false;
  Object? _error;

  Future<void> _reset(int index) async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await DatabaseHelper.instance.resetDB();
      await DatabaseHelper.instance.fillDBwithTMPdata(allDataSets[index]);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (error, stackTrace) {
      debugPrint('Reset with dataset failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: AlertDialog(
        title: const Text('Select dataset'),
        actions: [
          TextButton(
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            child: const Text('cancel'),
          ),
        ],
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'This action cannot be undone! All current data will be lost.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
            if (_isSubmitting) const Text('Please wait...'),
            if (_error != null)
              Text(
                'Action failed: $_error',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 16),
            Flexible(
              child: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  itemCount: allDataSets.length,
                  shrinkWrap: true,
                  itemBuilder: (context, index) => ListTile(
                    title: Text(allDataSets[index].runtimeType.toString()),
                    onTap: _isSubmitting ? null : () => _reset(index),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
