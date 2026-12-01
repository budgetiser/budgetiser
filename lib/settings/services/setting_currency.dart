import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

class SettingsCurrencyHandler {
  static Future<String>? _currencyFuture;

  String defaultCurrency = '€';

  Future<String> getCurrency() => _currencyFuture ??= _loadCurrency();

  Future<String> _loadCurrency() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getString('key-currency') ?? defaultCurrency;
    } catch (_) {
      _currencyFuture = null;
      rethrow;
    }
  }

  Future<void> setCurrency(String currency) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('key-currency', currency);
    _currencyFuture = Future.value(currency);
  }
}
