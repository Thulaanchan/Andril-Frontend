import '../../chat/domain/module_config.dart';

/// UI states only. None of these values represents a server stream state.
enum LiveStreamUiState {
  loading,
  empty,
  unavailable,
  accessDenied,
  permissionDenied,
  reconnecting,
  error,
}

enum LiveStreamRole { host, viewer }

/// Explicit local fixture used only by preview and widget tests.
class LiveStreamPreview {
  const LiveStreamPreview({
    required this.id,
    required this.module,
    required this.title,
    required this.hostName,
    this.viewerCount = 0,
    this.messages = const [],
    this.previewGiftsEligible = false,
  });

  final String id;
  final AndrilModuleType module;
  final String title;
  final String hostName;
  final int viewerCount;
  final List<String> messages;
  final bool previewGiftsEligible;
}
