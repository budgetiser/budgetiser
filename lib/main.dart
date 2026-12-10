import 'package:accessibility_tools/accessibility_tools.dart';
import 'package:budgetiser/core/database/provider/account_provider.dart';
import 'package:budgetiser/core/database/provider/budget_provider.dart';
import 'package:budgetiser/core/database/provider/category_provider.dart';
import 'package:budgetiser/core/database/provider/transaction_provider.dart';
import 'package:budgetiser/core/navigation_bar.dart';
import 'package:budgetiser/core/routes.dart';
import 'package:budgetiser/settings/services/setting_app_color.dart';
import 'package:budgetiser/settings/services/setting_currency.dart';
import 'package:budgetiser/settings/services/settings_stream.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

Future<void> main() async {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => TransactionModel()),
        ChangeNotifierProvider(create: (context) => CategoryModel()),
        ChangeNotifierProvider(create: (context) => AccountModel()),
        ChangeNotifierProvider(create: (context) => BudgetModel()),
      ],
      child: const MyApp(),
    ),
  );
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  ThemeMode _themeMode = ThemeMode.system;
  String _appColor = 'system';
  int _dynamicColorRefreshKey = 0;
  bool _refreshDynamicColorsOnResume = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SettingsStreamClass.instance.settingsStream.listen(changeAppTheme);
    SettingsStreamClass.instance.pushGetSettingsStream();
    SettingsCurrencyHandler.instance.loadCurrency();
    AppColorSetting.instance.appColorStream.listen(changeAppColor);
    AppColorSetting.instance.pushGetAppColorStream();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _refreshDynamicColorsOnResume = true;
    } else if (state == AppLifecycleState.resumed &&
        _refreshDynamicColorsOnResume) {
      _refreshDynamicColorsOnResume = false;
      setState(() {
        _dynamicColorRefreshKey++;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// e.g.: MyApp.of(context).changeTheme(ThemeMode.dark);
  void changeAppTheme(ThemeMode themeMode) {
    setState(() {
      _themeMode = themeMode;
    });
  }

  void changeAppColor(String appColor) {
    setState(() {
      _appColor = appColor;
    });
  }

  static final _defaultLightColorScheme = ColorScheme.fromSwatch(
    primarySwatch: Colors.blue,
  );

  static final _defaultDarkColorScheme = ColorScheme.fromSwatch(
    primarySwatch: Colors.blue,
    brightness: Brightness.dark,
  );

  Color _fixedAppColor() {
    switch (_appColor) {
      case 'blue':
        return Colors.blue;
      case 'green':
        return Colors.green;
      case 'orange':
        return Colors.orange;
      case 'purple':
        return Colors.purple;
      case 'red':
        return Colors.red;
      case 'teal':
        return Colors.teal;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      key: ValueKey(_dynamicColorRefreshKey),
      builder: (lightColorScheme, darkColorScheme) {
        final useDynamicColor = _appColor == 'system';
        final selectedColor = _fixedAppColor();
        final appLightColorScheme = useDynamicColor
            ? (lightColorScheme ?? _defaultLightColorScheme)
            : ColorScheme.fromSeed(
                seedColor: selectedColor,
                brightness: Brightness.light,
              );
        final appDarkColorScheme = useDynamicColor
            ? (darkColorScheme ?? _defaultDarkColorScheme)
            : ColorScheme.fromSeed(
                seedColor: selectedColor,
                brightness: Brightness.dark,
              );
        return MaterialApp(
          title: 'Budgetiser',
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [
            Locale('de', 'DE'),
          ],
          themeMode: _themeMode,
          theme: ThemeData(
            colorScheme: appLightColorScheme,
            listTileTheme: customListTileTheme(),
          ),
          darkTheme: ThemeData(
            colorScheme: appDarkColorScheme,
            listTileTheme: customListTileTheme(),
          ),
          builder: (context, child) => AccessibilityTools(
            checkSemanticLabels: true,
            checkFontOverflows: true,
            buttonsAlignment: ButtonsAlignment.topLeft,
            child: child,
          ),
          home: const NavBar(),
          routes: routes,
        );
      },
    );
  }

  ListTileThemeData customListTileTheme() {
    return ListTileThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
    );
  }
}
