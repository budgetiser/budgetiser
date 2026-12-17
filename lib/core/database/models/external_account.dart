import 'package:budgetiser/core/database/models/account.dart';
import 'package:material_ui/material_ui.dart';

class ExternalAccount {
  static const int id = -1;

  static final Account source = _create('Income');
  static final Account destination = _create('Expenses');

  static Account _create(String name) => Account(
        id: id,
        name: name,
        balance: 0,
        icon: Icons.public,
        color: Colors.grey,
      );

  static bool isExternal(Account? account) => account?.id == id;
}
