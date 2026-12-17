import 'dart:convert';

import 'package:badges/badges.dart' as badges;
import 'package:budgetiser/accounts/widgets/account_multi_picker.dart';
import 'package:budgetiser/categories/picker/category_picker.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:budgetiser/statistics/screens/sankey_chart/sankey_char_generator.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class SankeyChartForm extends StatefulWidget {
  const SankeyChartForm({super.key});

  @override
  State<SankeyChartForm> createState() => _SankeyChartFormState();
}

class _SankeyChartFormState extends State<SankeyChartForm> {
  final SankeyChartSettings _chartSettings = SankeyChartSettings();
  int totalAccountCount = 0;
  int totalCategoryCount = 0;
  bool _isLoadingSelections = true;
  bool _isGenerating = false;
  String? _selectionError;
  String? _generatedText;

  List<Account> _selectedAccounts = [];
  List<TransactionCategory> _selectedCategories = [];
  DateTimeRange _selectedDateRange = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 30)),
    end: DateTime.now(),
  );

  @override
  void initState() {
    super.initState();
    initAsync();
  }

  Future<void> initAsync() async {
    try {
      final accountFuture =
          Provider.of<AccountModel>(context, listen: false).getAllAccounts();
      final categoryFuture =
          Provider.of<CategoryModel>(context, listen: false).getAllCategories();
      final allAccounts = await accountFuture;
      final allCategories = await categoryFuture;
      if (!mounted) return;
      setState(() {
        _selectedAccounts = allAccounts;
        _selectedCategories = allCategories;
        totalAccountCount = allAccounts.length;
        totalCategoryCount = allCategories.length;
        _isLoadingSelections = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _selectionError = error.toString();
        _isLoadingSelections = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeScaffold(
      appBar: AppBar(
        title: const Text('Sankey chart'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info),
            onPressed: () {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return AlertDialog(
                    title: const Text('Sankey chart'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Generate and copy or save the text, then open a compatible tool:',
                        ),
                        const SizedBox(height: 8),
                        _externalToolLink(
                          'SankeyDiagram.net',
                          'https://sankeydiagram.net/',
                        ),
                        _externalToolLink(
                          'SankeyMATIC.com',
                          'https://sankeymatic.com/build/',
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text('Close'),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
      body: _isLoadingSelections
          ? const Center(child: CircularProgressIndicator())
          : _selectionError != null
              ? Center(
                  child: Text('Could not load accounts and categories: '
                      '$_selectionError'),
                )
              : screenContent(_selectedAccounts),
    );
  }

  Widget screenContent(List<Account> selectedAccounts) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Select accounts '),
                badges.Badge(
                  badgeContent: Text(
                    _selectedAccounts.length.toString(),
                    style: const TextStyle(fontSize: 12),
                  ),
                  showBadge: _selectedAccounts.length != totalAccountCount,
                  child: const Icon(Icons.account_balance),
                ),
              ],
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return AccountMultiPicker(
                    onAccountsPickedCallback: onAccountsPickedCallback,
                    initialValues: _selectedAccounts,
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Select categories '),
                badges.Badge(
                  badgeContent: Text(
                    _selectedCategories.length.toString(),
                    style: const TextStyle(fontSize: 12),
                  ),
                  showBadge: _selectedCategories.length != totalCategoryCount,
                  child: const Icon(Icons.category),
                ),
              ],
            ),
            onPressed: () {
              showDialog(
                context: context,
                builder: (BuildContext context) {
                  return CategoryPicker.multi(
                    onCategoryPickedCallbackMulti:
                        onCategoryPickedCallbackMulti,
                    initialValues: _selectedCategories,
                  );
                },
              );
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Select date range '),
                const Icon(Icons.date_range),
                Text(' - ${_selectedDateRange.duration.inDays} days'),
              ],
            ),
            onPressed: () {
              showDateRangePicker(
                context: context,
                firstDate: DateTime(2021),
                lastDate: DateTime.now(),
                initialDateRange: _selectedDateRange,
              ).then((value) {
                if (value != null) {
                  setState(() {
                    _selectedDateRange = value;
                    _generatedText = null;
                  });
                }
              });
            },
          ),
          const SizedBox(height: 16),
          ExpansionTile(
            title: const Text('Advanced options'),
            children: [
              ListTile(
                title: SwitchListTile(
                  title: const Text('Use category hierarchy'),
                  subtitle: const Text(
                    'Group matching transactions and include parent categories',
                  ),
                  value: _chartSettings.applyCategoryHierarchy,
                  onChanged: (value) {
                    setState(() {
                      _chartSettings
                        ..applyCategoryHierarchy = value
                        ..combineTransactions = value;
                      _generatedText = null;
                    });
                  },
                ),
              ),
              ListTile(
                title: SwitchListTile(
                  title: const Text('Label account and category nodes'),
                  subtitle: const Text(
                    'Prefix node names with A - or C -',
                  ),
                  value: _chartSettings.includeTypeAnnotations,
                  onChanged: (value) {
                    setState(() {
                      _chartSettings.includeTypeAnnotations = value;
                      _generatedText = null;
                    });
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DropdownMenu<SankeyColorType>(
                  expandedInsets: EdgeInsets.zero,
                  initialSelection: _chartSettings.colorType,
                  label: const Text('Color format'),
                  onSelected: (colorType) {
                    if (colorType == null) return;
                    setState(() {
                      _chartSettings.colorType = colorType;
                      _generatedText = null;
                    });
                  },
                  dropdownMenuEntries: SankeyColorType.values
                      .map(
                        (colorType) => DropdownMenuEntry(
                          value: colorType,
                          label: switch (colorType) {
                            SankeyColorType.none => 'None',
                            SankeyColorType.sankeyDiagramNet =>
                              'SankeyDiagram.net',
                            SankeyColorType.sankeyMatic => 'SankeyMATIC.com',
                          },
                        ),
                      )
                      .toList(),
                ),
              ),
              if (_chartSettings.colorType == SankeyColorType.none)
                SizedBox(height: 16),
              if (_chartSettings.colorType != SankeyColorType.none)
                ListTile(
                  title: SwitchListTile(
                    title: const Text('Transaction color'),
                    subtitle: const Text(
                      'Include color information for each transaction',
                    ),
                    value: _chartSettings.includeFlowColor,
                    onChanged: (value) {
                      setState(() {
                        _chartSettings.includeFlowColor = value;
                        _generatedText = null;
                      });
                    },
                  ),
                ),
              if (_chartSettings.colorType != SankeyColorType.none)
                ListTile(
                  title: SwitchListTile(
                    title: const Text('Node color'),
                    subtitle: const Text(
                      'Include color information for each node (account/category)',
                    ),
                    value: _chartSettings.includeNodeColor,
                    onChanged: (value) {
                      setState(() {
                        _chartSettings.includeNodeColor = value;
                        _generatedText = null;
                      });
                    },
                  ),
                ),
              if (_chartSettings.colorType != SankeyColorType.none &&
                  _chartSettings.includeNodeColor)
                ListTile(
                  title: SwitchListTile(
                    title: const Text('Exclude colors for unused nodes'),
                    subtitle: const Text(
                      'Only add colors for accounts and categories in non-zero flows',
                    ),
                    value: _chartSettings.excludeUnusedNodeColors,
                    onChanged: (value) {
                      setState(() {
                        _chartSettings.excludeUnusedNodeColors = value;
                        _generatedText = null;
                      });
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _isGenerating ? null : _generatePreview,
            icon: _isGenerating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.preview),
            label: Text(_isGenerating ? 'Generating…' : 'Generate preview'),
          ),
          if (_generatedText != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copyGeneratedText,
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy text'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saveGeneratedText,
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Save .txt'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Generated text',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(maxHeight: 280),
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border:
                    Border.all(color: Theme.of(context).colorScheme.outline),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  _generatedText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _externalToolLink(String label, String address) {
    final uri = Uri.parse(address);
    return TextButton(
      onPressed: () async {
        if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          throw Exception('Could not launch $uri');
        }
      },
      child: Text(label),
    );
  }

  Future<void> _generatePreview() async {
    setState(() {
      _isGenerating = true;
      _generatedText = null;
    });
    try {
      final text = await SankeyChart(
        settings: _chartSettings,
      ).generateSankeyChart(
        context,
        _selectedAccounts,
        _selectedCategories,
        _selectedDateRange,
      );
      if (mounted) {
        setState(() {
          _generatedText = text;
        });
      }
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate Sankey text: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Future<void> _copyGeneratedText() async {
    final text = _generatedText;
    if (text == null) return;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sankey text copied to clipboard')),
      );
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not copy Sankey text: $error')),
        );
      }
    }
  }

  Future<void> _saveGeneratedText() async {
    final text = _generatedText;
    if (text == null) return;
    try {
      final dateSuffix = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final outputFile = await FilePicker.saveFile(
        fileName: 'budgetiser_sankey_$dateSuffix.txt',
        bytes: Uint8List.fromList(utf8.encode(text)),
      );
      if (!mounted || outputFile == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sankey text saved')),
      );
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save Sankey text: $error')),
        );
      }
    }
  }

  void onAccountsPickedCallback(List<Account> selected) {
    if (mounted) {
      setState(() {
        _selectedAccounts = selected;
        _generatedText = null;
      });
    }
  }

  void onCategoryPickedCallbackMulti(List<TransactionCategory> selected) {
    if (mounted) {
      setState(() {
        _selectedCategories = selected;
        _generatedText = null;
      });
    }
  }
}
