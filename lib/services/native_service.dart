import 'package:flutter/services.dart';

class NativeService {
  static const MethodChannel _channel = MethodChannel('com.warungstock/native');

  /// Mengambil persentase baterai perangkat (0 - 100).
  /// Mengembalikan null jika dijalankan di simulator iOS atau Web.
  static Future<int?> getBatteryLevel() async {
    try {
      final int? level = await _channel.invokeMethod<int>('getBatteryLevel');
      if (level == null || level < 0) {
        return null;
      }
      return level;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Memicu getaran singkat pada perangkat (misalnya saat stok barang habis).
  static Future<void> vibrate() async {
    try {
      await _channel.invokeMethod<bool>('vibrate');
    } on PlatformException {
      // Abaikan jika perangkat tidak mendukung motor getar
    } on MissingPluginException {
      // Abaikan saat dijalankan di Web atau unit test
    }
  }
}