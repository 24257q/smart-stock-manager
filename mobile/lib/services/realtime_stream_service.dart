import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/api_config.dart';
import '../core/storage/token_storage.dart';

typedef RealtimeEventHandler = void Function(String eventType, Map<String, dynamic>? payload);

class RealtimeStreamService {
  final TokenStorage _tokenStorage;
  http.Client? _client;
  StreamSubscription<String>? _subscription;
  bool _connected = false;
  bool _shouldReconnect = false;
  RealtimeEventHandler? _handler;
  Timer? _reconnectTimer;

  RealtimeStreamService({TokenStorage? tokenStorage})
      : _tokenStorage = tokenStorage ?? TokenStorage();

  bool get isConnected => _connected;

  Future<void> connect(RealtimeEventHandler onEvent) async {
    _handler = onEvent;
    _shouldReconnect = true;
    await _openStream();
  }

  Future<void> _openStream() async {
    await _closeStream();

    final token = await _tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      _connected = false;
      return;
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/realtime/stream');
    final request = http.Request('GET', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'text/event-stream';
    request.headers['Cache-Control'] = 'no-cache';

    _client = http.Client();
    try {
      final response = await _client!.send(request);
      if (response.statusCode != 200) {
        _connected = false;
        _scheduleReconnect();
        return;
      }

      _connected = true;
      var buffer = '';
      _subscription = response.stream.transform(utf8.decoder).listen(
        (chunk) {
          buffer += chunk.replaceAll('\r\n', '\n');
          while (buffer.contains('\n\n')) {
            final index = buffer.indexOf('\n\n');
            final rawEvent = buffer.substring(0, index);
            buffer = buffer.substring(index + 2);
            _parseEvent(rawEvent);
          }
        },
        onDone: () {
          _connected = false;
          _scheduleReconnect();
        },
        onError: (_) {
          _connected = false;
          _scheduleReconnect();
        },
      );
    } catch (_) {
      _connected = false;
      _scheduleReconnect();
    }
  }

  void _parseEvent(String rawEvent) {
    final handler = _handler;
    if (handler == null) return;

    var eventType = 'message';
    final dataLines = <String>[];

    for (final line in rawEvent.split('\n')) {
      if (line.startsWith('event:')) {
        eventType = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trim());
      }
    }

    if (dataLines.isEmpty) {
      if (eventType != 'connected') {
        handler(eventType, null);
      }
      return;
    }

    final dataStr = dataLines.join('\n');
    try {
      final decoded = jsonDecode(dataStr);
      if (decoded is Map<String, dynamic>) {
        if (decoded.containsKey('type') && decoded.containsKey('payload')) {
          handler(
            decoded['type'] as String? ?? eventType,
            decoded['payload'] is Map<String, dynamic>
                ? decoded['payload'] as Map<String, dynamic>
                : null,
          );
        } else {
          handler(eventType, decoded);
        }
      } else if (eventType != 'connected') {
        handler(eventType, null);
      }
    } catch (_) {
      if (eventType != 'connected') {
        handler(eventType, null);
      }
    }
  }

  void _scheduleReconnect() {
    if (!_shouldReconnect) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (_shouldReconnect) {
        _openStream();
      }
    });
  }

  Future<void> _closeStream() async {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _subscription?.cancel();
    _subscription = null;
    _client?.close();
    _client = null;
    _connected = false;
  }

  Future<void> disconnect() async {
    _shouldReconnect = false;
    _handler = null;
    await _closeStream();
  }
}
