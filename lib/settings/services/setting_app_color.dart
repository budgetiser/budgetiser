import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

class AppColorSetting {
  AppColorSetting._privateConstructor();

  static final AppColorSetting instance = AppColorSetting._privateConstructor();

  final StreamController<String> _appColorStreamController =
      StreamController<String>.broadcast();

  Stream<String> get appColorStream => _appColorStreamController.stream;

  Future<void> pushGetAppColorStream() async {
    final preferences = await SharedPreferences.getInstance();
    _appColorStreamController.add(
      preferences.getString('key-app-color') ?? 'system',
    );
  }

  Future<void> setAppColor(String appColor) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('key-app-color', appColor);
    _appColorStreamController.add(appColor);
  }
}
