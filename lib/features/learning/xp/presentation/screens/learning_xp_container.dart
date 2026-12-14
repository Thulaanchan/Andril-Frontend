import 'package:flutter/material.dart';

import '../../../../../app/router/learning_router.dart';
import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../data/learning_xp_read_repository.dart';
import 'learning_xp_screen.dart';

/// Loads authoritative XP via [LearningXpReadRepository]; never fabricates balances.
class LearningXpContainer extends StatefulWidget {
  const LearningXpContainer({
    super.key,
    required this.accessPolicy,
    this.session,
    this.apiClient,
    this.onBack,
  });

  final LearningAccessPolicy accessPolicy;
  final SessionController? session;
  final AndrilApiClient? apiClient;
  final VoidCallback? onBack;

  @override
  State<LearningXpContainer> createState() => _LearningXpContainerState();
}

class _LearningXpContainerState extends State<LearningXpContainer> {
  LearningXpState _state = LearningXpState.loading;
  LearningXpSnapshot? _snapshot;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant LearningXpContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.accessPolicy != oldWidget.accessPolicy ||
        widget.session != oldWidget.session ||
        widget.apiClient != oldWidget.apiClient) {
      _load();
    }
  }

  Future<void> _load() async {
    if (!widget.accessPolicy.isAuthenticated ||
        !widget.accessPolicy.isLearningActivated) {
      setState(() {
        _state = LearningXpState.accessDenied;
        _snapshot = null;
      });
      return;
    }
    final session = widget.session?.backendSession;
    final api = widget.apiClient;
    if (session == null || api == null) {
      setState(() {
        _state = LearningXpState.unavailable;
        _snapshot = null;
      });
      return;
    }
    setState(() {
      _state = LearningXpState.loading;
      _errorMessage = null;
    });
    final result = await LearningXpReadRepository(api).load(session);
    if (!mounted) return;
    switch (result.outcome) {
      case LearningXpLoadOutcome.ready:
        setState(() {
          _state = LearningXpState.ready;
          _snapshot = result.snapshot;
        });
      case LearningXpLoadOutcome.accessDenied:
        setState(() {
          _state = LearningXpState.accessDenied;
          _snapshot = null;
        });
      case LearningXpLoadOutcome.unavailable:
        setState(() {
          _state = LearningXpState.unavailable;
          _snapshot = null;
        });
      case LearningXpLoadOutcome.error:
        setState(() {
          _state = LearningXpState.error;
          _errorMessage = result.message ?? 'Failed to load Learning XP.';
          _snapshot = null;
        });
    }
  }

  @override
  Widget build(BuildContext context) => LearningXpScreen(
        state: _state,
        snapshot: _snapshot,
        errorMessage: _errorMessage,
        onBack: widget.onBack,
        onRetry: _load,
      );
}