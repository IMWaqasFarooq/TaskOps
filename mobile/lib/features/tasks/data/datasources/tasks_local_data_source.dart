import 'dart:convert';

import 'package:hive_ce/hive.dart';

class TasksLocalDataSource {
  const TasksLocalDataSource(this._box);
  final Box<String> _box;

  static const _tasksKey = 'tasks';
  static const _profileKey = 'profile';

  Future<void> saveTasks(List<Map<String, dynamic>> tasks) => _box.put(_tasksKey, jsonEncode(tasks));

  List<Map<String, dynamic>>? tasks() {
    final raw = _box.get(_tasksKey);
    return raw == null ? null : (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
  }

  Future<void> saveProfile(Map<String, dynamic> profile) => _box.put(_profileKey, jsonEncode(profile));

  Map<String, dynamic>? profile() {
    final raw = _box.get(_profileKey);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> clear() => _box.clear();
}
