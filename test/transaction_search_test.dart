import 'package:budgetiser/core/database/database.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test/test.dart';

void main() {
  late Database database;
  late DateTime transactionDate;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    database = await openDatabase(inMemoryDatabasePath);
    DatabaseHelper.instance.setDatabase(database);
    await database.execute('''
      CREATE TABLE account (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        icon INTEGER NOT NULL,
        color INTEGER NOT NULL,
        balance REAL NOT NULL,
        description TEXT,
        archived INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await database.execute('''
      CREATE TABLE category (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        icon INTEGER NOT NULL,
        color INTEGER NOT NULL,
        description TEXT,
        archived INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await database.execute('''
      CREATE TABLE singleTransaction (
        id INTEGER PRIMARY KEY,
        title TEXT NOT NULL,
        value REAL NOT NULL,
        description TEXT,
        category_id INTEGER NOT NULL,
        date INTEGER NOT NULL,
        account1_id INTEGER NOT NULL,
        account2_id INTEGER
      )
    ''');

    await database.insert('account', {
      'id': 1,
      'name': 'Daily Wallet',
      'icon': 0,
      'color': 0xff123456,
      'balance': 0.0,
      'archived': 0,
    });
    await database.insert('account', {
      'id': 2,
      'name': 'Travel Card',
      'icon': 0,
      'color': 0xff123456,
      'balance': 0.0,
      'archived': 0,
    });
    await database.insert('category', {
      'id': 1,
      'name': 'Groceries',
      'icon': 0,
      'color': 0xff123456,
      'archived': 0,
    });

    transactionDate = DateTime(2026, 12, 17, 12);
    await database.insert('singleTransaction', {
      'id': 1,
      'title': 'Farm market',
      'value': 25.5,
      'description': 'Fresh vegetables',
      'category_id': 1,
      'date': transactionDate.millisecondsSinceEpoch,
      'account1_id': 1,
      'account2_id': 2,
    });
  });

  tearDown(() => database.close());

  test('searches transaction fields, related names, and formatted values',
      () async {
    final model = TransactionModel();
    final accounts = await AccountModel().getAllAccounts();
    for (final query in [
      'market',
      'vegetables',
      'Groceries',
      'Daily Wallet',
      'Travel Card',
      '25.50',
    ]) {
      final dayCounts = await model.getMonthlyDayCounts(searchQuery: query);
      expect(
        dayCounts.values.expand((days) => days.values).fold(0, (a, b) => a + b),
        1,
        reason: 'query "$query" should match the transaction count',
      );

      final transactions = await model.getFilteredTransactionsByDayPage(
        day: transactionDate,
        pageSize: 10,
        offset: 0,
        fullAccountList: accounts,
        searchQuery: query,
      );
      expect(
        transactions.map((transaction) => transaction.id),
        [1],
        reason: 'query "$query" should match the transaction page',
      );
    }
  });
}
