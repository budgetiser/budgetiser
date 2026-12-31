import 'package:budgetiser/accounts/screens/account_form.dart';
import 'package:budgetiser/categories/screens/category_form.dart';
import 'package:budgetiser/core/database/database.dart';
import 'package:budgetiser/core/database/models/account.dart';
import 'package:budgetiser/core/database/models/category.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'category_bridge/category_test_cases.dart';

void main() {
  // Setup sqflite_common_ffi for flutter test
  setUpAll(() {
    // Initialize FFI
    sqfliteFfiInit();
    // Change the default factory
    databaseFactory = databaseFactoryFfi;
  });
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  test('Removing with children', () async {
    var db = await openDatabase(inMemoryDatabasePath);
    var dbh = DatabaseHelper.instance..setDatabase(db);
    await dbh.resetDB();

    var l1Cats = TestCaseLevel1();
    await l1Cats.insertCategories();

    try {
      await CategoryModel().removeFromCategoryBridgeByID(category2.id);
    } catch (e) {
      return;
    }
    fail('Exception not thrown');
  });

  test('Deleting a subtree removes all descendant categories', () async {
    final db = await openDatabase(inMemoryDatabasePath);
    final dbh = DatabaseHelper.instance..setDatabase(db);
    await dbh.resetDB();

    await TestCaseLevel2().insertCategories();
    await CategoryModel().deleteCategorySubtree(category1.id);

    final categories = await db.query(
      'category',
      columns: ['id'],
      orderBy: 'id',
    );
    expect(
      categories.map((category) => category['id']).toList(),
      [category0.id, category3.id, category4.id, category5.id],
    );
  });

  test('Deleting a category with descendants is rejected', () async {
    final db = await openDatabase(inMemoryDatabasePath);
    final dbh = DatabaseHelper.instance..setDatabase(db);
    await dbh.resetDB();

    await TestCaseLevel2().insertCategories();

    await expectLater(
      CategoryModel().deleteCategory(category0.id),
      throwsA(isA<StateError>()),
    );
    expect(await db.query('category'), hasLength(6));
  });

  testWidgets('Category name edits are protected on back navigation',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<CategoryModel>(
        create: (_) => _EmptyCategoryModel(),
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CategoryForm(),
                  ),
                ),
                child: const Text('Open category'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Groceries');
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Groceries'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Open category'), findsOneWidget);
  });

  testWidgets('Viewing transactions confirms unsaved account changes',
      (tester) async {
    final account = Account(
      id: 1,
      name: 'Wallet',
      balance: 10,
      icon: Icons.account_balance_wallet,
      color: Colors.blue,
    );
    var navigations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AccountForm(
                    initialAccount: account,
                    onViewTransactions: (_) => navigations++,
                  ),
                ),
              ),
              child: const Text('Open account'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open account'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('View all transactions'));
    await tester.tap(find.text('View all transactions'));
    await tester.pumpAndSettle();
    expect(navigations, 1);
    expect(find.text('Open account'), findsOneWidget);

    await tester.tap(find.text('Open account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Changed wallet');
    await tester.ensureVisible(find.text('View all transactions'));
    await tester.tap(find.text('View all transactions'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(navigations, 1);
    expect(find.text('Changed wallet'), findsOneWidget);

    await tester.tap(find.text('View all transactions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(navigations, 2);
    expect(find.text('Open account'), findsOneWidget);
  });
}

class _EmptyCategoryModel extends CategoryModel {
  @override
  Future<List<TransactionCategory>> getAllCategories() async => [];
}
