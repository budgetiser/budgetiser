import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsCurrencyHandler {
  SettingsCurrencyHandler._privateConstructor();

  static final SettingsCurrencyHandler instance =
      SettingsCurrencyHandler._privateConstructor();

  String get defaultCurrency => '€';
  final ValueNotifier<String> currencyNotifier = ValueNotifier<String>('€');

  Future<String> getCurrency() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getString('key-currency') ?? defaultCurrency;
    } catch (_) {
      rethrow;
    }
  }

  Future<void> loadCurrency() async {
    currencyNotifier.value = await getCurrency();
  }

  Future<void> setCurrency(String currency) async {
    currencyNotifier.value = currency;

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('key-currency', currency);
  }
}
