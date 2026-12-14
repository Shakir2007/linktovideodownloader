import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

Future<File> _getRecoveryFile() async {
  final dir = await getApplicationSupportDirectory();
  return File('${dir.path}/session_recovery.json');
}

Future<List<Map<String, dynamic>>> loadRecoveryItems() async {
  try {
    final file = await _getRecoveryFile();
    if (!await file.exists()) return [];
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded.whereType<Map<String, dynamic>>().toList();
    }
  } catch (_) {}
  return [];
}

Future<void> saveRecoveryItems(List<Map<String, dynamic>> items) async {
  try {
    final file = await _getRecoveryFile();
    await file.writeAsString(jsonEncode(items), flush: true);
  } catch (_) {}
}

Future<void> clearRecoveryItems() async {
  try {
    final file = await _getRecoveryFile();
    if (await file.exists()) {
      await file.delete();
    }
  } catch (_) {}
}
