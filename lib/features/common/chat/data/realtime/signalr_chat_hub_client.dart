import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// SignalR JSON Hub Protocol event received from `/hubs/chat`.
class SignalRHubEvent {
  const SignalRHubEvent({
    required this.target,
    required this.arguments,
  });

  final String target;
  final List<Object?> arguments;
}

/// Minimal SignalR JSON Hub Protocol WebSocket client for `VerifiedChatHub` (`/hubs/chat`).
///
/// Supports ASP.NET Core SignalR negotiation (`POST /hubs/chat/negotiate`),
/// WebSocket handshake, bearer-token authentication, reconnect, module
/// isolation, and fail-closed disposal.
class SignalRChatHubClient {
  SignalRChatHubClient({
    required Uri baseUri,
    required this.accessTokenProvider,
    this.realtimeEnabled = true,
    this.useNegotiate = false,
    this.boundModule,
    SecurityContext? trustedSecurityContext,
  })  : _baseUri = baseUri,
        _hubWebSocketUri = _toHubWebSocketUri(baseUri),
        _trustedSecurityContext = trustedSecurityContext;

  static const String _recordSeparator = '\u001e';

  final Uri _baseUri;
  final Uri _hubWebSocketUri;
  final FutureOr<String?> Function() accessTokenProvider;
  final bool realtimeEnabled;
  final bool useNegotiate;
  final String? boundModule;
  final SecurityContext? _trustedSecurityContext;

  WebSocket? _socket;
  HttpClient? _socketHttpClient;
  StreamSubscription<Object?>? _socketSub;
  final StreamController<SignalRHubEvent> _events =
      StreamController<SignalRHubEvent>.broadcast();
  final Map<String, Completer<Object?>> _pendingInvocations = {};
  int _nextInvocationId = 1;
  bool _handshakeCompleted = false;
  bool _disposed = false;
  Completer<void>? _handshakeCompleter;

  Stream<SignalRHubEvent> get events => _events.stream;
  bool get isConnected => !_disposed && _socket != null && _handshakeCompleted;

  static Uri _toHubWebSocketUri(Uri baseUri, {String? connectionToken}) {
    final scheme = switch (baseUri.scheme) {
      'https' => 'wss',
      'http' => 'ws',
      'wss' => 'wss',
      'ws' => 'ws',
      _ => throw ArgumentError.value(baseUri.scheme, 'baseUri.scheme'),
    };
    final basePath = baseUri.path.endsWith('/')
        ? baseUri.path.substring(0, baseUri.path.length - 1)
        : baseUri.path;
    final queryParameters = Map<String, String>.from(baseUri.queryParameters);
    if (connectionToken != null && connectionToken.isNotEmpty) {
      queryParameters['id'] = connectionToken;
    }
    return baseUri.replace(
      scheme: scheme,
      path: '$basePath/hubs/chat',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
  }

  Future<String?> _negotiate(String token) async {
    final basePath = _baseUri.path.endsWith('/')
        ? _baseUri.path.substring(0, _baseUri.path.length - 1)
        : _baseUri.path;
    final negotiateUri = _baseUri.replace(
      path: '$basePath/hubs/chat/negotiate',
      queryParameters: const {'negotiateVersion': '1'},
    );
    final httpClient = HttpClient(context: _trustedSecurityContext);
    try {
      final request = await httpClient.postUrl(negotiateUri);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set(HttpHeaders.contentLengthHeader, '0');
      final response = await request.close();
      final body = await utf8.decodeStream(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError(
          'SignalR negotiate failed with HTTP ${response.statusCode}.',
        );
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, Object?>) {
        throw StateError('Invalid SignalR negotiate response.');
      }
      return (decoded['connectionToken'] ?? decoded['connectionId'])?.toString();
    } finally {
      httpClient.close(force: true);
    }
  }

  /// Enforces module isolation; disposes the connection if [activeModule] does
  /// not match [boundModule].
  Future<void> assertModuleActive(String? activeModule) async {
    if (boundModule != null && activeModule != boundModule) {
      await dispose();
    }
  }

  Future<void> connect() async {
    if (_disposed) {
      throw StateError('SignalR client has been disposed.');
    }
    if (!realtimeEnabled) {
      throw StateError('SignalR chat transport is disabled.');
    }
    if (isConnected) return;
    final token = await accessTokenProvider();
    if (token == null || token.trim().isEmpty) {
      throw StateError('Authenticated bearer token is required for /hubs/chat.');
    }

    final connectionToken = useNegotiate ? await _negotiate(token) : null;
    final connectUri = connectionToken != null
        ? _toHubWebSocketUri(_baseUri, connectionToken: connectionToken)
        : _hubWebSocketUri;

    _socketHttpClient?.close(force: true);
    _socketHttpClient = HttpClient(context: _trustedSecurityContext);
    try {
      _socket = await WebSocket.connect(
        connectUri.toString(),
        headers: <String, Object>{
          'Authorization': 'Bearer $token',
        },
        customClient: _socketHttpClient,
      );
    } catch (error) {
      _socketHttpClient?.close(force: true);
      _socketHttpClient = null;
      rethrow;
    }
    final socket = _socket!;
    _handshakeCompleted = false;
    final handshake = Completer<void>();
    _handshakeCompleter = handshake;

    _socketSub = socket.listen(
      _handleFrame,
      onError: (Object error, StackTrace stackTrace) {
        if (!handshake.isCompleted) {
          handshake.completeError(error, stackTrace);
        }
        _failPending(error);
      },
      onDone: () {
        if (!handshake.isCompleted) {
          handshake.completeError(
            StateError('SignalR connection closed before handshake completed.'),
          );
        }
        _failPending(StateError('SignalR connection closed.'));
        _handshakeCompleted = false;
        _socket = null;
      },
    );

    socket.add('${jsonEncode({'protocol': 'json', 'version': 1})}$_recordSeparator');
    await handshake.future;
  }

  Future<void> reconnect() async {
    if (_disposed) {
      throw StateError('SignalR client has been disposed.');
    }
    await _socketSub?.cancel();
    _socketSub = null;
    await _socket?.close();
    _socket = null;
    _handshakeCompleted = false;
    _failPending(StateError('SignalR reconnecting.'));
    await connect();
  }

  void _handleFrame(Object? raw) {
    if (raw is! String) return;
    final chunks = raw.split(_recordSeparator);
    for (final chunk in chunks) {
      if (chunk.isEmpty) continue;
      final decoded = jsonDecode(chunk);
      if (decoded is! Map<String, Object?>) continue;

      if (!_handshakeCompleted) {
        final error = decoded['error'];
        if (error != null) {
          _handshakeCompleter?.completeError(StateError('SignalR handshake failed: $error'));
        } else {
          _handshakeCompleted = true;
          _handshakeCompleter?.complete();
        }
        continue;
      }

      final type = decoded['type'];
      switch (type) {
        case 1:
          final target = decoded['target']?.toString();
          final args = decoded['arguments'];
          if (target != null && !_events.isClosed) {
            _events.add(
              SignalRHubEvent(
                target: target,
                arguments: args is List ? args.cast<Object?>() : const [],
              ),
            );
          }
        case 3:
          final invocationId = decoded['invocationId']?.toString();
          if (invocationId != null) {
            final completer = _pendingInvocations.remove(invocationId);
            if (completer != null && !completer.isCompleted) {
              final error = decoded['error'];
              if (error != null) {
                completer.completeError(StateError(error.toString()));
              } else {
                completer.complete(decoded['result']);
              }
            }
          }
        case 6:
          _socket?.add('${jsonEncode({'type': 6})}$_recordSeparator');
      }
    }
  }

  Future<Object?> invoke(String target, List<Object?> arguments) async {
    final socket = _socket;
    if (_disposed || socket == null || !_handshakeCompleted) {
      throw StateError('SignalR client is not connected.');
    }
    final invocationId = (_nextInvocationId++).toString();
    final completer = Completer<Object?>();
    _pendingInvocations[invocationId] = completer;
    socket.add(
      '${jsonEncode({
        'type': 1,
        'invocationId': invocationId,
        'target': target,
        'arguments': arguments,
      })}$_recordSeparator',
    );
    return completer.future;
  }

  Future<void> joinConversation(String module, String conversationId) async {
    await invoke('JoinConversation', [module, conversationId]);
  }

  Future<void> leaveConversation(String module, String conversationId) async {
    await invoke('LeaveConversation', [module, conversationId]);
  }

  Future<void> notifyTyping(String module, String conversationId) async {
    await invoke('NotifyTyping', [module, conversationId]);
  }

  Future<void> stopTyping(String module, String conversationId) async {
    await invoke('StopTyping', [module, conversationId]);
  }

  Future<void> updatePresence(
      String module, String conversationId, String status) async {
    await invoke('UpdatePresence', [module, conversationId, status]);
  }

  Future<Object?> syncConversation(
    String module,
    String conversationId, {
    DateTime? beforeUtc,
    int limit = 50,
  }) =>
      invoke('SyncConversation', [
        module,
        conversationId,
        beforeUtc?.toUtc().toIso8601String(),
        limit,
      ]);

  Future<void> acknowledgeMessageReceipt(
    String module,
    String conversationId,
    String messageId, {
    required bool read,
  }) async {
    await invoke(
      'AcknowledgeMessageReceipt',
      [module, conversationId, messageId, read],
    );
  }

  Future<void> sendMessage(
    String module,
    String conversationId,
    String text, {
    String? moodTone,
    String? clientMessageId,
  }) async {
    await invoke(
      'SendMessage',
      [module, conversationId, text, moodTone, clientMessageId],
    );
  }

  void _failPending(Object error) {
    for (final completer in _pendingInvocations.values) {
      if (!completer.isCompleted) {
        completer.completeError(error);
      }
    }
    _pendingInvocations.clear();
  }

  Future<void> dispose() async {
    _disposed = true;
    await _socketSub?.cancel();
    _socketSub = null;
    await _socket?.close();
    _socket = null;
    _socketHttpClient?.close(force: true);
    _socketHttpClient = null;
    _handshakeCompleted = false;
    _failPending(StateError('SignalR client disposed.'));
    if (!_events.isClosed) {
      await _events.close();
    }
  }
}
