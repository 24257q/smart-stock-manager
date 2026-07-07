import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class PendingOperation {
  PendingOperation({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
  });

  final String id;
  final String type;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int retryCount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'payload': payload,
        'createdAt': createdAt.toIso8601String(),
        'retryCount': retryCount,
      };

  factory PendingOperation.fromJson(Map<String, dynamic> json) {
    return PendingOperation(
      id: json['id'] as String,
      type: json['type'] as String,
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      createdAt: DateTime.parse(json['createdAt'] as String),
      retryCount: json['retryCount'] as int? ?? 0,
    );
  }

  PendingOperation copyWithRetry() => PendingOperation(
        id: id,
        type: type,
        payload: payload,
        createdAt: createdAt,
        retryCount: retryCount + 1,
      );
}

class OfflineQueueService {
  static const _storageKey = 'offline_pending_operations';
  final _uuid = const Uuid();

  Future<List<PendingOperation>> getPending() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_storageKey) ?? [];
    return raw
        .map((e) => PendingOperation.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<PendingOperation> enqueue(String type, Map<String, dynamic> payload) async {
    final operation = PendingOperation(
      id: _uuid.v4(),
      type: type,
      payload: payload,
      createdAt: DateTime.now(),
    );
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_storageKey) ?? [];
    list.add(jsonEncode(operation.toJson()));
    await prefs.setStringList(_storageKey, list);
    return operation;
  }

  Future<void> remove(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_storageKey) ?? [];
    list.removeWhere((e) {
      final op = PendingOperation.fromJson(jsonDecode(e) as Map<String, dynamic>);
      return op.id == id;
    });
    await prefs.setStringList(_storageKey, list);
  }

  Future<void> update(PendingOperation operation) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_storageKey) ?? [];
    for (var i = 0; i < list.length; i++) {
      final op = PendingOperation.fromJson(jsonDecode(list[i]) as Map<String, dynamic>);
      if (op.id == operation.id) {
        list[i] = jsonEncode(operation.toJson());
        break;
      }
    }
    await prefs.setStringList(_storageKey, list);
  }

  Future<int> pendingCount() async {
    final ops = await getPending();
    return ops.length;
  }
}
