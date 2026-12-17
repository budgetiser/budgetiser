import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:badges/badges.dart' as badges;
import 'package:budgetiser/accounts/widgets/account_multi_picker.dart';
import 'package:budgetiser/categories/picker/category_picker.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/models/transaction.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/shared/widgets/empty_screen.dart';
import 'package:budgetiser/shared/widgets/safe_scaffold.dart';
import 'package:budgetiser/transactions/screens/transaction_form.dart';
import 'package:budgetiser/transactions/widgets/transaction_item.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    this.initialAccountsFilter,
    this.initialCategoriesFilter,
    this.embedded = false,
    this.searchQuery,
    this.onSearchQueryChanged,
  });
  static String routeID = 'transactions';

  final List<Account>? initialAccountsFilter;
  final List<TransactionCategory>? initialCategoriesFilter;
  final bool embedded;
  final String? searchQuery;
  final ValueChanged<String>? onSearchQueryChanged;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final ScrollController _transactionScrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final _transactionPageCache = _TransactionPageCache();
  List<Account> _currentFilterAccounts = [];
  List<TransactionCategory> _currentFilterCategories = [];
  String _searchString = '';
  bool _isSearchOpen = false;
  TransactionModel? _observedTransactionModel;
  AccountModel? _observedAccountModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final transactionModel = context.read<TransactionModel>();
    final accountModel = context.read<AccountModel>();
    if (!identical(_observedTransactionModel, transactionModel)) {
      _observedTransactionModel?.removeListener(_onModelsChanged);
      _observedTransactionModel = transactionModel
        ..addListener(_onModelsChanged);
    }
    if (!identical(_observedAccountModel, accountModel)) {
      _observedAccountModel?.removeListener(_onModelsChanged);
      _observedAccountModel = accountModel..addListener(_onModelsChanged);
    }
  }

  void _onModelsChanged() {
    _transactionPageCache.clear();
  }

  @override
  void dispose() {
    _observedTransactionModel?.removeListener(_onModelsChanged);
    _observedAccountModel?.removeListener(_onModelsChanged);
    _transactionScrollController.dispose();
    _searchController.dispose();
    _transactionPageCache.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    final searchString = value.trim();
    final currentSearchString = widget.searchQuery ?? _searchString;
    if (searchString == currentSearchString) {
      return;
    }
    _transactionPageCache.clear();
    if (_transactionScrollController.hasClients) {
      _transactionScrollController.jumpTo(0);
    }
    if (widget.onSearchQueryChanged != null) {
      widget.onSearchQueryChanged!(searchString);
      return;
    }
    setState(() {
      _searchString = searchString;
    });
  }

  void _closeSearch() {
    _searchController.clear();
    _transactionPageCache.clear();
    if (_transactionScrollController.hasClients) {
      _transactionScrollController.jumpTo(0);
    }
    setState(() {
      _searchString = '';
      _isSearchOpen = false;
    });
  }

  void _showAccountFilter() {
    showDialog<void>(
      context: context,
      builder: (context) => AccountMultiPicker(
        onAccountsPickedCallback: (selected) {
          _transactionPageCache.clear();
          setState(() {
            _currentFilterAccounts = selected;
          });
        },
        initialValues: _currentFilterAccounts,
      ),
    );
  }

  void _showCategoryFilter() {
    showDialog<void>(
      context: context,
      builder: (context) => CategoryPicker.multi(
        onCategoryPickedCallbackMulti: (selected) {
          _transactionPageCache.clear();
          setState(() {
            _currentFilterCategories = selected;
          });
        },
        initialValues: _currentFilterCategories,
      ),
    );
  }

  List<Widget> _buildStandaloneAppBarActions() {
    return [
      if (_isSearchOpen)
        IconButton(
          tooltip: 'Close search',
          icon: const Icon(Icons.close),
          onPressed: _closeSearch,
        )
      else
        IconButton(
          tooltip: 'Search transactions',
          icon: const Icon(Icons.search),
          onPressed: () => setState(() => _isSearchOpen = true),
        ),
      Semantics(
        label: 'filter by category',
        child: IconButton(
          tooltip: 'Filter by category',
          icon: badges.Badge(
            badgeContent: Text(
              _currentFilterCategories.length.toString(),
              style: const TextStyle(fontSize: 12),
            ),
            showBadge: _currentFilterCategories.isNotEmpty,
            child: const Icon(
              Icons.filter_alt_sharp,
              semanticLabel: 'filter by category',
            ),
          ),
          onPressed: _showCategoryFilter,
        ),
      ),
      Semantics(
        label: 'filter by account',
        child: IconButton(
          tooltip: 'Filter by account',
          icon: badges.Badge(
            badgeContent: Text(
              _currentFilterAccounts.length.toString(),
              style: const TextStyle(fontSize: 12),
            ),
            showBadge: _currentFilterAccounts.isNotEmpty,
            child: const Icon(
              Icons.account_balance,
              semanticLabel: 'filter by account',
            ),
          ),
          onPressed: _showAccountFilter,
        ),
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialAccountsFilter != null) {
      _currentFilterAccounts = widget.initialAccountsFilter!;
    }
    if (widget.initialCategoriesFilter != null) {
      _currentFilterCategories = widget.initialCategoriesFilter!;
    }
  }

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final accountsChanged = !identical(
      oldWidget.initialAccountsFilter,
      widget.initialAccountsFilter,
    );
    final categoriesChanged = !identical(
      oldWidget.initialCategoriesFilter,
      widget.initialCategoriesFilter,
    );
    if (accountsChanged) {
      _currentFilterAccounts = widget.initialAccountsFilter ?? [];
    }
    if (categoriesChanged) {
      _currentFilterCategories = widget.initialCategoriesFilter ?? [];
    }
    final searchChanged = oldWidget.searchQuery != widget.searchQuery;
    if (accountsChanged || categoriesChanged) {
      _transactionPageCache.clear();
    }
    if (searchChanged) {
      _transactionPageCache.clear();
      if (_transactionScrollController.hasClients) {
        _transactionScrollController.jumpTo(0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchString = widget.searchQuery ?? _searchString;
    final body = Consumer2<TransactionModel, AccountModel>(
      builder: (context, transactionModel, accountModel, child) {
        return FutureBuilder<List<Account>>(
          future: accountModel.getAllAccounts(),
          builder: (context, accountSnapshot) {
            if (accountSnapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (accountSnapshot.hasError) {
              return Text('Error: ${accountSnapshot.error}');
            }

            return FutureBuilder<Map<String, Map<String, int>>>(
              future: transactionModel.getMonthlyDayCounts(
                accounts: _currentFilterAccounts,
                categories: _currentFilterCategories,
                searchQuery: searchString,
              ),
              builder: (context, transactionSnapshot) {
                if (transactionSnapshot.connectionState !=
                    ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }
                if (transactionSnapshot.hasError) {
                  return Text('Error: ${transactionSnapshot.error}');
                }
                if (transactionSnapshot.data!.isEmpty) {
                  if (searchString.isNotEmpty) {
                    return const Center(
                      child: Text('No matching transactions'),
                    );
                  }
                  return EmptyScreen(
                    onPressed: const TransactionForm(),
                    type: 'transaction',
                  );
                }
                return _screenContent(
                  transactionSnapshot.data!,
                  accountSnapshot.data!,
                  transactionModel,
                  searchString,
                );
              },
            );
          },
        );
      },
    );

    if (widget.embedded) {
      return body;
    }

    return SafeScaffold(
      appBar: AppBar(
        title: _isSearchOpen
            ? TextField(
                controller: _searchController,
                autofocus: true,
                textAlignVertical: TextAlignVertical.center,
                decoration: const InputDecoration(
                  hintText: 'Search transactions',
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
                onChanged: _onSearchChanged,
              )
            : const Text('Transactions'),
        actions: _buildStandaloneAppBarActions(),
      ),
      body: body,
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add transaction',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const TransactionForm(),
            ),
          );
        },
        child: const Icon(
          Icons.add,
          semanticLabel: 'add transaction',
        ),
      ),
    );
  }

  Widget _screenContent(
    Map<String, Map<String, int>> monthDayCounts,
    List<Account> fullAccountList,
    TransactionModel transactionModel,
    String searchQuery,
  ) {
    final slivers = <Widget>[];
    final months = monthDayCounts.keys.toList()..sort((a, b) => b.compareTo(a));

    for (final monthKey in months) {
      final parts = monthKey.split('-');
      final month = DateTime(int.parse(parts[0]), int.parse(parts[1]));
      final days = monthDayCounts[monthKey]!.entries.toList()
        ..sort((a, b) => b.key.compareTo(a.key));
      var transactionCount = 0;
      final daySections = <_TransactionDaySection>[];
      for (final day in days) {
        daySections.add(
          _TransactionDaySection(
            date: DateTime.parse(day.key),
            label: day.key,
            count: day.value,
            startIndex: transactionCount,
          ),
        );
        transactionCount += day.value;
      }
      final monthSlivers = <Widget>[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Divider(
              height: _TransactionTimelineLayout.monthDividerExtent,
              thickness: 1,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _MonthHeaderDelegate(
            DateFormat.yMMMM().format(month),
            transactionCount,
          ),
        ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final dayIndex = _daySectionIndexForTransaction(
                daySections,
                index,
              );
              final day = daySections[dayIndex];
              final dayTransactionIndex = index - day.startIndex;
              return _PagedTransactionCell(
                key: ValueKey('${day.label}-$dayTransactionIndex'),
                date: day.date,
                transactionCount: day.count,
                transactionIndex: dayTransactionIndex,
                dayLabel: dayTransactionIndex == 0 ? day.label : null,
                transactionModel: transactionModel,
                fullAccountList: fullAccountList,
                accountsFilter: _currentFilterAccounts,
                categoriesFilter: _currentFilterCategories,
                searchQuery: searchQuery,
                pageCache: _transactionPageCache,
              );
            },
            childCount: transactionCount,
          ),
        ),
      ];

      slivers.add(
        SliverMainAxisGroup(
          slivers: monthSlivers,
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: CustomScrollView(
            controller: _transactionScrollController,
            slivers: [
              ...slivers,
            ],
          ),
        ),
        _MonthScrollbar(
          controller: _transactionScrollController,
          monthDayCounts: monthDayCounts,
        ),
      ],
    );
  }
}

class _MonthScrollbar extends StatefulWidget {
  const _MonthScrollbar({
    required this.controller,
    required this.monthDayCounts,
  });

  final ScrollController controller;
  final Map<String, Map<String, int>> monthDayCounts;

  @override
  State<_MonthScrollbar> createState() => _MonthScrollbarState();
}

class _MonthScrollbarState extends State<_MonthScrollbar>
    with SingleTickerProviderStateMixin {
  String? _activeSectionKey;
  double _dragFraction = 0;
  bool _isDragging = false;
  Timer? _hideInteractionTimer;
  late final AnimationController _interactionController;

  @override
  void initState() {
    super.initState();
    _interactionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _hideInteractionTimer?.cancel();
    _interactionController.dispose();
    super.dispose();
  }

  List<MapEntry<String, Map<String, int>>> get _months =>
      widget.monthDayCounts.entries.toList()
        ..sort((first, second) => second.key.compareTo(first.key));

  double _monthExtent(MapEntry<String, Map<String, int>> month) =>
      _TransactionTimelineLayout.monthDividerExtent +
      _TransactionTimelineLayout.monthHeaderExtent +
      month.value.values.fold(0, (total, count) => total + count) *
          _TransactionTimelineLayout.transactionRowExtent +
      month.value.length * _TransactionTimelineLayout.dayLabelAdditionalExtent;

  List<double> get _monthExtents => _months.map(_monthExtent).toList();

  _ScrollbarGrouping get _grouping {
    if (_months.length <= 15) {
      return _ScrollbarGrouping.month;
    }
    if (_months.length <= 48) {
      return _ScrollbarGrouping.quarter;
    }
    return _ScrollbarGrouping.year;
  }

  List<_ScrollbarPeriod> get _periods {
    final months = _months;
    final extents = _monthExtents;
    final periods = <_ScrollbarPeriod>[];
    for (var index = 0; index < months.length; index++) {
      final date = DateTime.parse('${months[index].key}-01');
      final grouping = _grouping;
      final isRecentMonth = index < 3;
      final quarter = ((date.month - 1) ~/ 3) + 1;
      final key = isRecentMonth || grouping == _ScrollbarGrouping.month
          ? months[index].key
          : grouping == _ScrollbarGrouping.quarter
              ? '${date.year}-Q$quarter'
              : date.year.toString();
      final label = isRecentMonth || grouping == _ScrollbarGrouping.month
          ? DateFormat.yMMMM().format(date)
          : grouping == _ScrollbarGrouping.quarter
              ? 'Q$quarter ${date.year}'
              : date.year.toString();
      final trackExtent = extents[index] * (isRecentMonth ? 3 : 1);

      if (periods.isNotEmpty && periods.last.key == key) {
        periods.last.monthCount++;
        periods.last.extent += extents[index];
        periods.last.trackExtent += trackExtent;
      } else {
        periods.add(
          _ScrollbarPeriod(
            key: key,
            label: label,
            firstMonthIndex: index,
            extent: extents[index],
            trackExtent: trackExtent,
          ),
        );
      }
    }
    return periods;
  }

  double get _contentExtent =>
      100 +
      _monthExtents.fold(0.0, (total, monthExtent) => total + monthExtent);

  double get _trackExtent =>
      100 + _periods.fold(0.0, (total, period) => total + period.trackExtent);

  _ScrollbarCoordinate _coordinateAt(double fraction) {
    final periods = _periods;
    var remainingTrackExtent = fraction * _trackExtent;
    var contentOffset = 0.0;
    for (var periodIndex = 0; periodIndex < periods.length; periodIndex++) {
      final period = periods[periodIndex];
      if (remainingTrackExtent <= period.trackExtent ||
          periodIndex == periods.length - 1) {
        final localFraction = period.trackExtent == 0
            ? 0.0
            : (remainingTrackExtent / period.trackExtent)
                .clamp(0.0, 1.0)
                .toDouble();
        final localContentOffset = localFraction * period.extent;
        return _ScrollbarCoordinate(
          periodIndex: periodIndex,
          contentOffset: contentOffset + localContentOffset,
        );
      }
      remainingTrackExtent -= period.trackExtent;
      contentOffset += period.extent;
    }

    final lastPeriodIndex = periods.length - 1;
    return _ScrollbarCoordinate(
      periodIndex: lastPeriodIndex,
      contentOffset: _contentExtent,
    );
  }

  double _trackFractionAtContentOffset(double contentOffset) {
    final periods = _periods;
    var remainingContentExtent = contentOffset.clamp(0.0, _contentExtent);
    var trackOffset = 0.0;
    for (final period in periods) {
      if (remainingContentExtent <= period.extent) {
        final localFraction =
            period.extent == 0 ? 0.0 : remainingContentExtent / period.extent;
        return ((trackOffset + localFraction * period.trackExtent) /
                _trackExtent)
            .clamp(0.0, 1.0)
            .toDouble();
      }
      remainingContentExtent -= period.extent;
      trackOffset += period.trackExtent;
    }
    return ((trackOffset + remainingContentExtent) / _trackExtent)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  double get _scrollFraction {
    if (!widget.controller.hasClients) {
      return 0;
    }
    final position = widget.controller.position;
    if (!position.hasContentDimensions || position.maxScrollExtent == 0) {
      return 0;
    }
    if (_isDragging) {
      return _dragFraction;
    }
    final contentOffset =
        (position.pixels / position.maxScrollExtent) * _contentExtent;
    return _trackFractionAtContentOffset(contentOffset);
  }

  void _updateFromGlobalPosition(Offset globalPosition) {
    final renderBox = context.findRenderObject()! as RenderBox;
    final localPosition = renderBox.globalToLocal(globalPosition);
    final fraction =
        (localPosition.dy / renderBox.size.height).clamp(0.0, 1.0).toDouble();
    final coordinate = _coordinateAt(fraction);
    final period = _periods[coordinate.periodIndex];

    if (_activeSectionKey != period.key) {
      unawaited(HapticFeedback.selectionClick());
      setState(() => _activeSectionKey = period.key);
    }
    if (_dragFraction != fraction) {
      setState(() => _dragFraction = fraction);
    }

    if (widget.controller.hasClients) {
      final position = widget.controller.position;
      if (position.hasContentDimensions) {
        final target = (coordinate.contentOffset / _contentExtent) *
            position.maxScrollExtent;
        widget.controller.jumpTo(
          target.clamp(0.0, position.maxScrollExtent).toDouble(),
        );
      }
    }
  }

  void _showMonthTrackBriefly() {
    _hideInteractionTimer?.cancel();
    setState(() => _isDragging = true);
    _interactionController.forward();
    _hideInteractionTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() => _isDragging = false);
        _interactionController.reverse();
      }
    });
  }

  double _thumbExtentFraction(double viewportExtent) {
    return _contentExtent == 0
        ? 1
        : (viewportExtent / _contentExtent).clamp(0.0, 1.0).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 16,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              _showMonthTrackBriefly();
              _updateFromGlobalPosition(details.globalPosition);
            },
            onVerticalDragStart: (details) {
              _hideInteractionTimer?.cancel();
              setState(() => _isDragging = true);
              _interactionController.forward();
              _updateFromGlobalPosition(details.globalPosition);
            },
            onVerticalDragUpdate: (details) =>
                _updateFromGlobalPosition(details.globalPosition),
            onVerticalDragEnd: (_) {
              _hideInteractionTimer?.cancel();
              setState(() => _isDragging = false);
              _interactionController.reverse();
            },
            onVerticalDragCancel: () {
              _hideInteractionTimer?.cancel();
              setState(() => _isDragging = false);
              _interactionController.reverse();
            },
            child: AnimatedBuilder(
              animation: Listenable.merge([
                widget.controller,
                _interactionController,
              ]),
              builder: (context, child) {
                final scrollFraction = _scrollFraction;
                final interactionProgress = _interactionController.value;
                final coordinate = _coordinateAt(scrollFraction);
                final periods = _periods;
                final activeIndex = coordinate.periodIndex;
                final activePeriod = periods[activeIndex];
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: Size(16, constraints.maxHeight),
                      painter: _MonthScrollbarPainter(
                        sectionTrackExtents: periods
                            .map((period) => period.trackExtent)
                            .toList(),
                        trackExtent: _trackExtent,
                        scrollFraction: scrollFraction,
                        activeIndex: activeIndex,
                        thumbExtentFraction:
                            _thumbExtentFraction(constraints.maxHeight),
                        interactionProgress: interactionProgress,
                        colorScheme: Theme.of(context).colorScheme,
                      ),
                    ),
                    Positioned(
                      right: 40,
                      top: (_dragFraction * (constraints.maxHeight - 32))
                          .clamp(0.0, constraints.maxHeight - 32),
                      child: IgnorePointer(
                        child: Opacity(
                          opacity: interactionProgress,
                          child: Transform.scale(
                            scale: 0.96 + 0.04 * interactionProgress,
                            alignment: Alignment.centerRight,
                            child: Material(
                              elevation: 3,
                              borderRadius: BorderRadius.circular(4),
                              color: Theme.of(context).colorScheme.surface,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                child: Text(
                                  activePeriod.label,
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

enum _ScrollbarGrouping { month, quarter, year }

class _ScrollbarPeriod {
  _ScrollbarPeriod({
    required this.key,
    required this.label,
    required this.firstMonthIndex,
    required this.extent,
    required this.trackExtent,
  });

  final String key;
  final String label;
  final int firstMonthIndex;
  int monthCount = 1;
  double extent;
  double trackExtent;
}

class _ScrollbarCoordinate {
  const _ScrollbarCoordinate({
    required this.periodIndex,
    required this.contentOffset,
  });

  final int periodIndex;
  final double contentOffset;
}

class _MonthScrollbarPainter extends CustomPainter {
  const _MonthScrollbarPainter({
    required this.sectionTrackExtents,
    required this.trackExtent,
    required this.scrollFraction,
    required this.activeIndex,
    required this.thumbExtentFraction,
    required this.interactionProgress,
    required this.colorScheme,
  });

  final List<double> sectionTrackExtents;
  final double trackExtent;
  final double scrollFraction;
  final int activeIndex;
  final double thumbExtentFraction;
  final double interactionProgress;
  final ColorScheme colorScheme;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width - 6;
    if (interactionProgress > 0) {
      final trackRect = Rect.fromCenter(
        center: Offset(centerX, size.height / 2),
        width: 4,
        height: size.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(trackRect, const Radius.circular(2)),
        Paint()
          ..color = colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.65 * interactionProgress,
          ),
      );

      if (activeIndex >= 0 && activeIndex < sectionTrackExtents.length) {
        var startWeight = 0.0;
        for (var index = 0; index < activeIndex; index++) {
          startWeight += sectionTrackExtents[index];
        }
        final startY = trackExtent == 0
            ? 0.0
            : (size.height * startWeight / trackExtent)
                .clamp(0.0, size.height)
                .toDouble();
        final endY = trackExtent == 0
            ? size.height
            : (size.height *
                    (startWeight + sectionTrackExtents[activeIndex]) /
                    trackExtent)
                .clamp(0.0, size.height)
                .toDouble();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(centerX - 2, startY, centerX + 2, endY),
            const Radius.circular(2),
          ),
          Paint()
            ..color = colorScheme.primary.withValues(
              alpha: 0.35 * interactionProgress,
            ),
        );
      }

      var accumulatedWeight = 0.0;
      for (var index = 0; index < sectionTrackExtents.length - 1; index++) {
        accumulatedWeight += sectionTrackExtents[index];
        final y = trackExtent == 0
            ? 0.0
            : (size.height * accumulatedWeight / trackExtent)
                .clamp(0.0, size.height)
                .toDouble();
        canvas.drawLine(
          Offset(centerX - 5, y),
          Offset(centerX + 5, y),
          Paint()
            ..color = colorScheme.onSurfaceVariant.withValues(
              alpha: interactionProgress,
            )
            ..strokeWidth = 1,
        );
      }
    }

    final thumbHeight = math
        .min(
          size.height,
          math.max(18.0, size.height * thumbExtentFraction),
        )
        .toDouble();
    final thumbY =
        thumbHeight / 2 + (size.height - thumbHeight) * scrollFraction;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centerX, thumbY),
          width: 4 + 6 * interactionProgress,
          height: thumbHeight,
        ),
        const Radius.circular(7),
      ),
      Paint()
        ..color = Color.lerp(
          colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
          colorScheme.primary,
          interactionProgress,
        )!,
    );
  }

  @override
  bool shouldRepaint(covariant _MonthScrollbarPainter oldDelegate) =>
      trackExtent != oldDelegate.trackExtent ||
      scrollFraction != oldDelegate.scrollFraction ||
      activeIndex != oldDelegate.activeIndex ||
      thumbExtentFraction != oldDelegate.thumbExtentFraction ||
      interactionProgress != oldDelegate.interactionProgress ||
      sectionTrackExtents != oldDelegate.sectionTrackExtents ||
      colorScheme != oldDelegate.colorScheme;
}

class _TransactionTimelineLayout {
  static const double monthDividerExtent = 1;
  static const double monthHeaderExtent = 48;
  static const double transactionRowExtent = 68;
  static const double dayLabelAdditionalExtent = 16;
  static const int pageSize = 64;
}

class _TransactionDaySection {
  const _TransactionDaySection({
    required this.date,
    required this.label,
    required this.count,
    required this.startIndex,
  });

  final DateTime date;
  final String label;
  final int count;
  final int startIndex;
}

int _daySectionIndexForTransaction(
  List<_TransactionDaySection> days,
  int transactionIndex,
) {
  var low = 0;
  var high = days.length - 1;
  while (low <= high) {
    final middle = (low + high) ~/ 2;
    final day = days[middle];
    if (transactionIndex < day.startIndex) {
      high = middle - 1;
    } else if (transactionIndex >= day.startIndex + day.count) {
      low = middle + 1;
    } else {
      return middle;
    }
  }
  return days.length - 1;
}

class _TransactionPageCache extends ChangeNotifier {
  static const int _maxCachedPages = 6;

  final LinkedHashMap<String, Future<List<SingleTransaction>>> _pages =
      LinkedHashMap();

  Future<List<SingleTransaction>> loadPage({
    required DateTime date,
    required int pageIndex,
    required TransactionModel transactionModel,
    required List<Account> fullAccountList,
    required List<Account> accountsFilter,
    required List<TransactionCategory> categoriesFilter,
    required String searchQuery,
  }) {
    final dayKey = DateFormat('yyyy-MM-dd').format(date);
    final accountsKey = accountsFilter.map((account) => account.id).join(',');
    final categoriesKey =
        categoriesFilter.map((category) => category.id).join(',');
    final key = '$dayKey:$pageIndex:$accountsKey:$categoriesKey:$searchQuery';
    final cached = _pages.remove(key);
    if (cached != null) {
      _pages[key] = cached;
      return cached;
    }

    final future = transactionModel.getFilteredTransactionsByDayPage(
      day: date,
      pageSize: _TransactionTimelineLayout.pageSize,
      offset: pageIndex * _TransactionTimelineLayout.pageSize,
      fullAccountList: fullAccountList,
      accounts: accountsFilter,
      categories: categoriesFilter,
      searchQuery: searchQuery,
    );
    _pages[key] = future;
    while (_pages.length > _maxCachedPages) {
      _pages.remove(_pages.keys.first);
    }
    return future;
  }

  void clear() {
    _pages.clear();
    notifyListeners();
  }

  void retryPage({
    required DateTime date,
    required int pageIndex,
    required List<Account> accountsFilter,
    required List<TransactionCategory> categoriesFilter,
    required String searchQuery,
  }) {
    final dayKey = DateFormat('yyyy-MM-dd').format(date);
    final accountsKey = accountsFilter.map((account) => account.id).join(',');
    final categoriesKey =
        categoriesFilter.map((category) => category.id).join(',');
    _pages.remove(
      '$dayKey:$pageIndex:$accountsKey:$categoriesKey:$searchQuery',
    );
    notifyListeners();
  }
}

class _PagedTransactionCell extends StatelessWidget {
  const _PagedTransactionCell({
    super.key,
    required this.date,
    required this.transactionCount,
    required this.transactionIndex,
    this.dayLabel,
    required this.transactionModel,
    required this.fullAccountList,
    required this.accountsFilter,
    required this.categoriesFilter,
    required this.searchQuery,
    required this.pageCache,
  });

  final DateTime date;
  final int transactionCount;
  final int transactionIndex;
  final String? dayLabel;
  final TransactionModel transactionModel;
  final List<Account> fullAccountList;
  final List<Account> accountsFilter;
  final List<TransactionCategory> categoriesFilter;
  final String searchQuery;
  final _TransactionPageCache pageCache;

  @override
  Widget build(BuildContext context) {
    final pageIndex = transactionIndex ~/ _TransactionTimelineLayout.pageSize;
    final rowIndex = transactionIndex % _TransactionTimelineLayout.pageSize;
    if (rowIndex < 8 && pageIndex > 0) {
      unawaited(_prefetchPage(pageIndex - 1));
    }
    if (rowIndex >= _TransactionTimelineLayout.pageSize - 8 &&
        (pageIndex + 1) * _TransactionTimelineLayout.pageSize <
            transactionCount) {
      unawaited(_prefetchPage(pageIndex + 1));
    }
    final rowExtent = _TransactionTimelineLayout.transactionRowExtent +
        (dayLabel == null
            ? 0
            : _TransactionTimelineLayout.dayLabelAdditionalExtent);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: rowExtent),
      child: AnimatedBuilder(
        animation: pageCache,
        builder: (context, child) => FutureBuilder<List<SingleTransaction>>(
          future: pageCache.loadPage(
            date: date,
            pageIndex: pageIndex,
            transactionModel: transactionModel,
            fullAccountList: fullAccountList,
            accountsFilter: accountsFilter,
            categoriesFilter: categoriesFilter,
            searchQuery: searchQuery,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return rowIndex == 0
                  ? SizedBox(
                      height: rowExtent,
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : SizedBox(height: rowExtent);
            }
            if (snapshot.hasError) {
              return rowIndex == 0
                  ? SizedBox(
                      height: rowExtent,
                      child: Center(
                        child: TextButton.icon(
                          onPressed: () => pageCache.retryPage(
                            date: date,
                            pageIndex: pageIndex,
                            accountsFilter: accountsFilter,
                            categoriesFilter: categoriesFilter,
                            searchQuery: searchQuery,
                          ),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ),
                    )
                  : SizedBox(height: rowExtent);
            }
            if (rowIndex >= snapshot.data!.length) {
              return SizedBox(height: rowExtent);
            }
            return TransactionItem(
              transactionData: snapshot.data![rowIndex],
              dayLabel: dayLabel,
            );
          },
        ),
      ),
    );
  }

  Future<List<SingleTransaction>> _loadPage(int pageIndex) {
    return pageCache.loadPage(
      date: date,
      pageIndex: pageIndex,
      transactionModel: transactionModel,
      fullAccountList: fullAccountList,
      accountsFilter: accountsFilter,
      categoriesFilter: categoriesFilter,
      searchQuery: searchQuery,
    );
  }

  Future<void> _prefetchPage(int pageIndex) async {
    try {
      await _loadPage(pageIndex);
    } catch (_) {
      // The visible page builder will surface and offer retry for this page.
    }
  }
}

class _MonthHeaderDelegate extends SliverPersistentHeaderDelegate {
  _MonthHeaderDelegate(this.title, this.transactionCount);

  final String title;
  final int transactionCount;

  @override
  double get minExtent => _TransactionTimelineLayout.monthHeaderExtent;

  @override
  double get maxExtent => _TransactionTimelineLayout.monthHeaderExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: overlapsContent ? 2 : 0,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                '$transactionCount ${transactionCount == 1 ? 'transaction' : 'transactions'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MonthHeaderDelegate oldDelegate) =>
      title != oldDelegate.title ||
      transactionCount != oldDelegate.transactionCount;
}
