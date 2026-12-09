import 'package:flutter/material.dart';
import '../../chat/domain/module_config.dart';
import '../domain/live_stream_models.dart';
import 'live_streaming_screens.dart';

/// Routes expose only fail-closed production surfaces until backend streaming
/// eligibility, signaling, and RTC contracts are authorized and implemented.
class LiveStreamRouteFactory {
  const LiveStreamRouteFactory();

  Widget discovery(AndrilModuleType module) =>
      StreamUnavailableScreen(module: module);
  Widget hostSetup(AndrilModuleType module) =>
      LiveStreamHostSetupScreen(module: module);
  Widget host(AndrilModuleType module) =>
      ActiveHostStreamScreen(module: module);
  Widget viewer(AndrilModuleType module) =>
      ActiveViewerStreamScreen(module: module);
  Widget summary(AndrilModuleType module) =>
      StreamEndSummaryScreen(module: module);
  Widget unavailable(AndrilModuleType module,
          {LiveStreamUiState state = LiveStreamUiState.unavailable}) =>
      StreamUnavailableScreen(module: module, state: state);
}
