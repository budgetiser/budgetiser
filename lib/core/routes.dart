import 'package:budgetiser/budgets/screens/budgets_screen.dart';
import 'package:budgetiser/categories/screens/categories_screen.dart';
import 'package:budgetiser/core/navigation_bar.dart';
import 'package:budgetiser/help/screens/help.dart';
import 'package:budgetiser/notes/screens/notes_screen.dart';
import 'package:budgetiser/settings/screens/settings_screen.dart';
import 'package:budgetiser/transactions/screens/transactions_screen.dart';

//named lower case and also needs to be defined in beginning of class as: static String routeID = ''
var routes = {
  'home': (context) => const NavBar(),
  'budgets': (context) => const BudgetScreen(),
  'account': (context) => const NavBar(initialIndex: 1),
  'categories': (context) => const CategoriesScreen(),
  'stats_overview': (context) => const NavBar(initialIndex: 3),
  'transactions': (context) => const TransactionsScreen(),
  'help': (context) => const HelpScreen(),
  'settings': (context) => const SettingsScreen(),
  'notes123': (context) => NotesScreen(),
};
