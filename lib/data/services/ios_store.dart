import 'dart:convert';

import 'package:flutter/services.dart';

class IosStore {
  static const channel = MethodChannel('id.sela/preferences');
  Future<Map<String, dynamic>> catalog() async =>
      jsonDecode(await rootBundle.loadString('assets/verses.json'));
  Future<Map<String, dynamic>> study() async =>
      jsonDecode(await rootBundle.loadString('assets/study.json'));
  Future<bool> openTanzil() async =>
      await channel.invokeMethod<bool>('openTanzil') ?? false;
  Future<Map<String, dynamic>> preferences() async =>
      await channel.invokeMapMethod<String, dynamic>('read') ?? {};
  Future<Map<String, dynamic>> widgetStatus() async =>
      await channel.invokeMapMethod<String, dynamic>('widgetStatus') ?? {};
  Future<String?> pickPhoto() => channel.invokeMethod<String>('photo');
  Future<void> write(String method, Object value) =>
      channel.invokeMethod<void>(method, value);
}
