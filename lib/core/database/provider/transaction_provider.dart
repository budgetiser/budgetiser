import 'dart:developer';

import 'package:budgetiser/core/database/database.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/models/transaction.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:budgetiser/shared/services/profiler.dart';
import 'package:budgetiser/shared/services/recently_used.dart';
import 'package:budgetiser/shared/utils/date_utils.dart';
import 'package:budgetiser/shared/utils/sql_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

class TransactionModel extends ChangeNotifier {
  final recentlyUsedAccount = RecentlyUsed<Account>();
  final recentlyUsedCategory = RecentlyUsed<TransactionCategory>();

  void notifyTransactionUpdate() {
    notifyListeners();
  }

  Future<List<SingleTransaction>> getAllTransactions() async {
    Profiler.instance.start('getAllTransactions');
    var db = await DatabaseHelper.instance.database;
    Profiler.instance.start('sql fetching');
    final List<Map<String, dynamic>> mapSingle = await db.query(
      'singleTransaction',
    );
    Profiler.instance.end();
    List<SingleTransaction> list = [];
    for (int i = 0; i < mapSingle.length; i++) {
      list.add(
        await _mapToSingleTransactionLEGACY(mapSingle[i]),
      );
    }

    Profiler.instance.start('date sorting');
    list.sort((a, b) {
      return b.date.compareTo(a.date);
    });
    Profiler.instance.end();

    Profiler.instance.end();
    return list;
  }

  /// Returns Transaction object from [mapItem]
  ///
  /// Uses additional providers to get Category and Account Object
  Future<SingleTransaction> _mapToSingleTransactionLEGACY(
    Map<String, dynamic> mapItem,
  ) async {
    Profiler.instance.start('map to single transactionLEGACY');

    SingleTransaction s = SingleTransaction.fromDBmap(
      mapItem,
      category: await CategoryModel().getCategory(mapItem['category_id']),
      account: await AccountModel().getOneAccount(mapItem['account1_id']),
      account2: mapItem['account2_id'] == null
          ? null
          : await AccountModel().getOneAccount(mapItem['account2_id']),
    );
    Profiler.instance.end();
    return s;
  }

  /// Uses [fullAccountList] for more efficient parsing of transactions in bulk
  Future<SingleTransaction> _mapToSingleTransaction(
    Map<String, dynamic> mapItem,
    List<Account> fullAccountList,
  ) async {
    Profiler.instance.start('map to single transaction');
    Profiler.instance.start('get accounts from list');
    Account account1 = fullAccountList.firstWhere(
      (element) => element.id == mapItem['account1_id'],
    ); // TODO if not found
    Account? account2 = mapItem['account2_id'] == null
        ? null
        : fullAccountList.firstWhere(
            (element) => element.id == mapItem['account2_id'],
          ); // TODO if not found
    Profiler.instance.end();
    SingleTransaction returnTransaction = SingleTransaction.fromDBmap(
      mapItem,
      category: TransactionCategory(
        id: mapItem['category_id'],
        name: mapItem['category_name'],
        color: Color(mapItem['category_color']),
        // ignore: non_const_argument_for_const_parameter
        icon: IconData(mapItem['category_icon'], fontFamily: 'MaterialIcons'),
      ),
      account: account1,
      account2: account2,
    );
    Profiler.instance.end();
    return returnTransaction;
  }

  Future<int> createSingleTransaction(
    SingleTransaction transaction, {
    bool notify = true,
    bool keepId = false,
  }) async {
    final db = await DatabaseHelper.instance.database;
    Map<String, dynamic> map = transaction.toMap();
    int id = transaction.id;
    await db.transaction((txn) async {
      if (!keepId) {
        id = await txn.insert(
          'singleTransaction',
          map,
          conflictAlgorithm: ConflictAlgorithm.fail,
        );
      } else {
        await txn.execute('''
        INSERT INTO singleTransaction (id, title, value, description, category_id, date, account1_id, account2_id) 
        VALUES (?, ?, ?, ?, ?, ?, ?, ?);
      ''', [
          id,
          map['title'],
          map['value'],
          map['description'],
          map['category_id'],
          map['date'],
          map['account1_id'],
          map['account2_id'],
        ]);
      }

      await _applyBalanceDelta(
        txn,
        account1ID: transaction.account.id,
        account2ID: transaction.account2?.id,
        value: transaction.value,
      );
    });

    if (notify) {
      notifyTransactionUpdate();
    }

    recentlyUsedAccount.addItem(transaction.account.id.toString());
    recentlyUsedCategory.addItem(transaction.category.id.toString());

    return id;
  }

  Future<void> deleteSingleTransaction(SingleTransaction transaction) async {
    await deleteSingleTransactionById(transaction.id);
  }

  Future<void> deleteSingleTransactionById(int id) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'singleTransaction',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (rows.isEmpty) {
        throw Exception('Transaction id:$id not found');
      }

      final oldTransaction = rows.single;
      await _applyBalanceDelta(
        txn,
        account1ID: oldTransaction['account1_id'] as int,
        account2ID: oldTransaction['account2_id'] as int?,
        value: -(oldTransaction['value'] as num).toDouble(),
      );
      await txn.delete(
        'singleTransaction',
        where: 'id = ?',
        whereArgs: [id],
      );
    });

    notifyTransactionUpdate();
  }

  Future<void> updateSingleTransaction(SingleTransaction transaction) async {
    final db = await DatabaseHelper.instance.database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'singleTransaction',
        where: 'id = ?',
        whereArgs: [transaction.id],
      );
      if (rows.isEmpty) {
        throw Exception('Transaction id:${transaction.id} not found');
      }

      final oldTransaction = rows.single;
      await _applyBalanceDelta(
        txn,
        account1ID: oldTransaction['account1_id'] as int,
        account2ID: oldTransaction['account2_id'] as int?,
        value: -((oldTransaction['value'] as num).toDouble()),
      );
      await txn.update(
        'singleTransaction',
        transaction.toMap(),
        where: 'id = ?',
        whereArgs: [transaction.id],
      );
      await _applyBalanceDelta(
        txn,
        account1ID: transaction.account.id,
        account2ID: transaction.account2?.id,
        value: transaction.value,
      );
    });

    notifyTransactionUpdate();
    recentlyUsedAccount.addItem(transaction.account.id.toString());
    recentlyUsedCategory.addItem(transaction.category.id.toString());
  }

  Future<void> _applyBalanceDelta(
    DatabaseExecutor db, {
    required int account1ID,
    required int? account2ID,
    required double value,
  }) async {
    await db.rawUpdate(
      'UPDATE account SET balance = round(balance + ?, 2) WHERE id = ?',
      [account2ID == null ? value : -value, account1ID],
    );
    if (account2ID != null) {
      await db.rawUpdate(
        'UPDATE account SET balance = round(balance + ?, 2) WHERE id = ?',
        [value, account2ID],
      );
    }
  }

  Future<SingleTransaction> getOneTransaction(int id) async {
    final db = await DatabaseHelper.instance.database;
    final List<Map<String, dynamic>> mapSingle = await db.query(
      'singleTransaction',
      where: 'singleTransaction.id = ?',
      whereArgs: [id],
    );

    if (mapSingle.length == 1) {
      return await _mapToSingleTransactionLEGACY(mapSingle[0]);
    }
    throw Exception('Error in getOneTransaction');
  }

  /// returns all months containing a transaction as the first of the month
  Future<List<DateTime>> getAllMonths() async {
    final db = await DatabaseHelper.instance.database;
    final List<Map<String, dynamic>> dateList = await db.rawQuery(
      """ SELECT DISTINCT STRFTIME('%Y%m', DATETIME(ROUND(date/1000), 'unixepoch'), 'start of month') AS month, COUNT(id)
          FROM singleTransaction
          GROUP BY month
          ORDER BY month DESC;
      """,
    );
    Set<DateTime> distinctMonths = {};
    for (var item in dateList) {
      DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(item['date']);
      distinctMonths.add(firstOfMonth(dateTime));
    }

    List<DateTime> sorted = distinctMonths.toList()
      ..sort(
        (a, b) => b.compareTo(a), // reverse sort
      );
    return sorted;
  }

  Future<Map<String, int>> getMonthlyCount({
    List<Account>? accounts,
    List<TransactionCategory>? categories,
  }) async {
    final db = await DatabaseHelper.instance.database;
    String? accountFilter;
    if (accounts != null) {
      for (var i = 0; i < accounts.length; i++) {
        if (i == 0) {
          accountFilter = '${accounts[i].id}';
        } else {
          accountFilter = '${accountFilter!}, ${accounts[i].id}';
        }
      }
    }
    String? categoryFilter;
    if (categories != null) {
      for (var i = 0; i < categories.length; i++) {
        if (i == 0) {
          categoryFilter = '${categories[i].id}';
        } else {
          categoryFilter = '${categoryFilter!}, ${categories[i].id}';
        }
      }
    }
// ${accountFilter != null ? "WHERE (account1_id IN ($accountFilter) OR account2_id IN ($accountFilter))" : ""}
    final List<Map<String, dynamic>> dateList = await db.rawQuery(
      """ SELECT DISTINCT STRFTIME('%Y-%m', DATETIME(ROUND(date/1000), 'unixepoch'), 'start of month') AS month, COUNT(id) as amount
          FROM singleTransaction
          ${accountFilter != null ? "WHERE (account1_id IN ($accountFilter) OR account2_id IN ($accountFilter))" : ""}
          ${categoryFilter != null ? "${accountFilter != null ? "AND" : "WHERE"} category_id IN ($categoryFilter)" : ""}
          GROUP BY month
          ORDER BY month DESC;
      """,
    );

    Map<String, int> months = {};
    for (int i = 0; i < dateList.length; i++) {
      months.putIfAbsent(
        dateList[i]['month'],
        () => dateList[i]['amount'] as int,
      );
    }

    return months;
  }

  void _addSearchFilter({
    required List<String> whereClauses,
    required List<Object> whereArguments,
    required String? searchQuery,
  }) {
    final query = searchQuery?.trim();
    if (query == null || query.isEmpty) {
      return;
    }

    final escapedQuery =
        query.replaceAll('!', '!!').replaceAll('%', '!%').replaceAll('_', '!_');
    final pattern = '%$escapedQuery%';
    final numericQuery = double.tryParse(query.replaceAll(',', '.'));
    final valueClause = numericQuery == null
        ? "CAST(singleTransaction.value AS TEXT) LIKE ? ESCAPE '!'"
        : "(CAST(singleTransaction.value AS TEXT) LIKE ? ESCAPE '!' "
            'OR ABS(singleTransaction.value) = ?)';

    whereClauses.add('''
      (
        singleTransaction.title LIKE ? ESCAPE '!'
        OR COALESCE(singleTransaction.description, '') LIKE ? ESCAPE '!'
        OR $valueClause
        OR EXISTS (
          SELECT 1 FROM category
          WHERE category.id = singleTransaction.category_id
            AND category.name LIKE ? ESCAPE '!'
        )
        OR EXISTS (
          SELECT 1 FROM account
          WHERE account.id = singleTransaction.account1_id
            AND account.name LIKE ? ESCAPE '!'
        )
        OR EXISTS (
          SELECT 1 FROM account
          WHERE account.id = singleTransaction.account2_id
            AND account.name LIKE ? ESCAPE '!'
        )
      )
    ''');
    whereArguments
      ..addAll([pattern, pattern, pattern])
      ..addAll(numericQuery == null ? [] : [numericQuery.abs()])
      ..addAll([pattern, pattern, pattern]);
  }

  Future<Map<String, Map<String, int>>> getMonthlyDayCounts({
    List<Account>? accounts,
    List<TransactionCategory>? categories,
    String? searchQuery,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final whereClauses = <String>[];
    final whereArguments = <Object>[];
    final accountIds = accounts?.map((account) => account.id).toList();
    if (accountIds != null && accountIds.isNotEmpty) {
      final placeholders = List.filled(accountIds.length, '?').join(', ');
      whereClauses.add(
        '(account1_id IN ($placeholders) OR account2_id IN ($placeholders))',
      );
      whereArguments
        ..addAll(accountIds)
        ..addAll(accountIds);
    }
    final categoryIds = categories?.map((category) => category.id).toList();
    if (categoryIds != null && categoryIds.isNotEmpty) {
      final placeholders = List.filled(categoryIds.length, '?').join(', ');
      whereClauses.add('category_id IN ($placeholders)');
      whereArguments.addAll(categoryIds);
    }
    _addSearchFilter(
      whereClauses: whereClauses,
      whereArguments: whereArguments,
      searchQuery: searchQuery,
    );

    final rows = await db.rawQuery(
      '''
      SELECT
        STRFTIME('%Y-%m', DATETIME(ROUND(date / 1000), 'unixepoch', 'localtime')) AS month,
        STRFTIME('%Y-%m-%d', DATETIME(ROUND(date / 1000), 'unixepoch', 'localtime')) AS day,
        COUNT(*) AS amount
      FROM singleTransaction
      ${whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}'}
      GROUP BY month, day
      ORDER BY month DESC, day DESC
    ''',
      whereArguments,
    );

    final result = <String, Map<String, int>>{};
    for (final row in rows) {
      final month = row['month'] as String;
      final day = row['day'] as String;
      result.putIfAbsent(month, () => {})[day] = row['amount'] as int;
    }
    return result;
  }

  Future<List<SingleTransaction>> getFilteredTransactionsByDayPage({
    required DateTime day,
    required int pageSize,
    required int offset,
    required List<Account> fullAccountList,
    List<Account>? accounts,
    List<TransactionCategory>? categories,
    String? searchQuery,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final whereClauses = <String>[
      'singleTransaction.date >= ?',
      'singleTransaction.date < ?',
    ];
    final dayStart = DateTime(day.year, day.month, day.day);
    final nextDay = DateTime(day.year, day.month, day.day + 1);
    final whereArguments = <Object>[
      dayStart.millisecondsSinceEpoch,
      nextDay.millisecondsSinceEpoch,
    ];
    final accountIds = accounts?.map((account) => account.id).toList();
    if (accountIds != null && accountIds.isNotEmpty) {
      final placeholders = List.filled(accountIds.length, '?').join(', ');
      whereClauses.add(
        '(singleTransaction.account1_id IN ($placeholders) OR '
        'singleTransaction.account2_id IN ($placeholders))',
      );
      whereArguments
        ..addAll(accountIds)
        ..addAll(accountIds);
    }
    final categoryIds = categories?.map((category) => category.id).toList();
    if (categoryIds != null && categoryIds.isNotEmpty) {
      final placeholders = List.filled(categoryIds.length, '?').join(', ');
      whereClauses.add('singleTransaction.category_id IN ($placeholders)');
      whereArguments.addAll(categoryIds);
    }
    _addSearchFilter(
      whereClauses: whereClauses,
      whereArguments: whereArguments,
      searchQuery: searchQuery,
    );
    whereArguments
      ..add(pageSize)
      ..add(offset);

    final rows = await db.rawQuery(
      '''SELECT singleTransaction.*, category.icon AS category_icon,
      category.color AS category_color, category.id AS category_id,
      category.name AS category_name
      FROM singleTransaction
      JOIN category ON category.id = singleTransaction.category_id
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY singleTransaction.date DESC, singleTransaction.id DESC
      LIMIT ? OFFSET ?
      ''',
      whereArguments,
    );

    final transactions = <SingleTransaction>[];
    for (final row in rows) {
      transactions.add(await _mapToSingleTransaction(row, fullAccountList));
    }
    return transactions;
  }

  Future<List<SingleTransaction>> getFilteredTransactions({
    required DateTimeRange dateTimeRange,
    List<Account>? accounts,
    List<TransactionCategory>? categories,
    required List<Account> fullAccountList,
  }) async {
    var timelineTask = TimelineTask(filterKey: 'getFilterByMonth')
      ..start('get filter by month ${dateAsYYYYMM(dateTimeRange.start)}');
    final db = await DatabaseHelper.instance.database;

    final categoryIds = categories?.map((category) => category.id).toList();
    final categoryFilter = categoryIds == null || categoryIds.isEmpty
        ? null
        : categoryIds.join(', ');
    final accountIds = accounts?.map((account) => account.id).toList();
    final accountFilter =
        accountIds == null || accountIds.isEmpty ? null : accountIds.join(', ');

    timelineTask.start('sql');
    List<Map<String, dynamic>> mapSingle = await db.rawQuery(
      // TODO: archived ?
      // query only for account1, account2 needs to be fetched separately
      '''SELECT *, category.icon AS category_icon, category.color AS category_color, category.id AS category_id, category.name AS category_name,
      singleTransaction.description AS description, singleTransaction.id AS id

      FROM singleTransaction, category

      WHERE category.id = singleTransaction.category_id
      AND date >= ? AND date <= ?
      ${accountFilter != null ? "AND (account1_id IN ($accountFilter) OR account2_id IN ($accountFilter))" : ""}
      ${categoryFilter != null ? "AND category_id IN ($categoryFilter)" : ""}
      ''',
      [
        dateTimeRange.start.millisecondsSinceEpoch,
        dateTimeRange.end.millisecondsSinceEpoch,
      ],
    );

    timelineTask
      ..finish()
      ..start('mapping');

    List<SingleTransaction> transactions = [];
    for (int i = 0; i < mapSingle.length; i++) {
      transactions
          .add(await _mapToSingleTransaction(mapSingle[i], fullAccountList));
    }
    timelineTask
      ..finish()
      ..start('sorting');
    transactions.sort((a, b) {
      final aDay = DateTime(a.date.year, a.date.month, a.date.day);
      final bDay = DateTime(b.date.year, b.date.month, b.date.day);
      final dayOrder = bDay.compareTo(aDay);
      return dayOrder == 0 ? b.date.compareTo(a.date) : dayOrder;
    });
    timelineTask
      ..finish()
      ..finish();
    return transactions;
  }

  Future<List<SingleTransaction>> getFilteredTransactionsByMonth({
    required DateTime inMonth,
    List<Account>? accounts,
    List<TransactionCategory>? categories,
    required List<Account> fullAccountList,
  }) async {
    var timelineTask = TimelineTask(filterKey: 'getFilterByMonth')
      ..start('get filter by month ${dateAsYYYYMM(inMonth)}');
    final db = await DatabaseHelper.instance.database;

    final categoryIds = categories?.map((category) => category.id).toList();
    final categoryFilter = categoryIds == null || categoryIds.isEmpty
        ? null
        : categoryIds.join(', ');
    final accountIds = accounts?.map((account) => account.id).toList();
    final accountFilter =
        accountIds == null || accountIds.isEmpty ? null : accountIds.join(', ');

    timelineTask.start('sql');
    List<Map<String, dynamic>> mapSingle = await db.rawQuery(
      // TODO: archived ?
      // query only for account1, account2 needs to be fetched separately
      '''SELECT *, category.icon AS category_icon, category.color AS category_color, category.id AS category_id, category.name AS category_name,
      singleTransaction.description AS description, singleTransaction.id AS id

      FROM singleTransaction, category

      WHERE category.id = singleTransaction.category_id
      AND date >= ? AND date <= ?
      ${accountFilter != null ? "AND (account1_id IN ($accountFilter) OR account2_id IN ($accountFilter))" : ""}
      ${categoryFilter != null ? "AND category_id IN ($categoryFilter)" : ""}
      ''',
      [
        firstOfMonth(inMonth).millisecondsSinceEpoch,
        lastSecondOfMonth(inMonth).millisecondsSinceEpoch,
      ],
    );

    timelineTask
      ..finish()
      ..start('mapping');

    List<SingleTransaction> transactions = [];
    for (int i = 0; i < mapSingle.length; i++) {
      transactions
          .add(await _mapToSingleTransaction(mapSingle[i], fullAccountList));
    }
    timelineTask
      ..finish()
      ..start('sorting');
    transactions.sort((a, b) {
      final aDay = DateTime(a.date.year, a.date.month, a.date.day);
      final bDay = DateTime(b.date.year, b.date.month, b.date.day);
      final dayOrder = bDay.compareTo(aDay);
      return dayOrder == 0 ? b.date.compareTo(a.date) : dayOrder;
    });
    timelineTask
      ..finish()
      ..finish();
    return transactions;
  }

  Future<List<Map<String, dynamic>>> getAccountStats(
    List<Account> accounts,
    DateTimeRange dateRange,
  ) async {
    final db = await DatabaseHelper.instance.database;
    List<Map<String, dynamic>> maps = await db.rawQuery('''
        WITH adjusted_transactions AS (
            SELECT 
                account1_id AS account_id,
                CASE 
                    WHEN account2_id IS NOT NULL THEN -ST.value
                    ELSE ST.value
                END AS adjusted_value,
                CASE 
                    WHEN account2_id IS NOT NULL THEN 1
                    ELSE 0
                END AS is_transfer,
                date
            FROM singleTransaction AS ST
            UNION ALL
            SELECT 
                account2_id AS account_id,
                ST.value AS adjusted_value,
                1 AS is_transfer,
                date
            FROM singleTransaction AS ST
            WHERE account2_id IS NOT NULL
        )

        SELECT A.name, A.color, A.icon, SUM(case when ST.is_transfer = 1 then 0 else 1 end) AS 'count', SUM(ST.is_transfer) AS 'transfers', SUM(ST.adjusted_value) AS 'sum', AVG(ST.adjusted_value) AS 'mean', SUM(case when ST.adjusted_value > 0 then ST.adjusted_value else 0 end) AS 'psum',  SUM(case when ST.adjusted_value < 0 then ST.adjusted_value else 0 end) AS 'nsum'
        FROM adjusted_transactions AS ST, account as A
        WHERE ST.account_id = A.id
        AND ${sqlWhereCombined(
      [
        'ST.account_id',
        'ST.date',
      ],
      [
        accounts.map((e) => e.id).toList(),
      ],
      dateRange,
    )}
        GROUP BY ST.account_id;
        ''');
    return maps;
  }

  Future<List<Map<String, dynamic>>> getCategoryStats(
    List<TransactionCategory> categories,
    DateTimeRange dateRange,
  ) async {
    final db = await DatabaseHelper.instance.database;
    List<Map<String, dynamic>> maps = await db.rawQuery('''
        SELECT C.name, C.color, C.icon, COUNT(ST.value) AS 'count', SUM(ST.value) AS 'sum', AVG(ST.value) AS 'mean', SUM(case when ST.value > 0 then ST.value else 0 end) AS 'psum',  SUM(case when ST.value < 0 then ST.value else 0 end) AS 'nsum'
        FROM singleTransaction AS ST, category as C
        WHERE ST.category_id = C.id
        AND account2_id IS NULL
        AND ${sqlWhereCombined(
      [
        'ST.category_id',
        'ST.date',
      ],
      [
        categories.map((e) => e.id).toList(),
      ],
      dateRange,
    )}
        GROUP BY ST.category_id;
        ''');

    return maps;
  }
}
