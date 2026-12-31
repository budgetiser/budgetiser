import 'package:budgetiser/core/database/database.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test/test.dart';

import 'category_bridge/category_test_cases.dart';

void main() {
  // Setup sqflite_common_ffi for flutter test
  setUpAll(() {
    // Initialize FFI
    sqfliteFfiInit();
    // Change the default factory
    databaseFactory = databaseFactoryFfi;
  });
  WidgetsFlutterBinding.ensureInitialized();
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
}
