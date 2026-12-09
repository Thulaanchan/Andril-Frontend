import 'package:flutter/material.dart';

import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import '../../domain/entities/skill_exchange.dart';
import '../../data/repositories/learning_skill_exchange_repository.dart';
import '../screens/skill_exchange_hub_screen.dart';

/// Authenticated route entry that loads `/api/learning/activities/SkillExchange`
/// and passes live state to [SkillExchangeHubScreen].
class LearningSkillExchangeRouteEntry extends StatefulWidget {
  const LearningSkillExchangeRouteEntry({
    super.key,
    required this.repositoryBuilder,
    required this.currentUserId,
    required this.isLearningActivated,
    this.onOpenPacts,
    this.onBack,
  });

  final LearningSkillExchangeRepository Function() repositoryBuilder;
  final String currentUserId;
  final bool isLearningActivated;
  final VoidCallback? onOpenPacts;
  final VoidCallback? onBack;

  @override
  State<LearningSkillExchangeRouteEntry> createState() =>
      _LearningSkillExchangeRouteEntryState();
}

class _LearningSkillExchangeRouteEntryState
    extends State<LearningSkillExchangeRouteEntry> {
  bool _isLoading = true;
  bool _isUnavailable = false;
  String? _errorMessage;
  List<SkillExchange> _exchanges = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _isUnavailable = false;
      _errorMessage = null;
    });
    try {
      final repo = widget.repositoryBuilder();
      final items = await repo.loadExchanges();
      if (!mounted) return;
      setState(() {
        _exchanges = items;
        _isLoading = false;
      });
    } on HandoffFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isUnavailable = e.issue == HandoffIssue.unavailable;
        _errorMessage = e.issue == HandoffIssue.unavailable
            ? null
            : 'Unable to load Skill Exchanges (${e.issue.name}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load Skill Exchanges.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SkillExchangeHubScreen(
      key: ValueKey((_isLoading, _isUnavailable, _exchanges.length)),
      currentUserId: widget.currentUserId,
      isLearningActivated: widget.isLearningActivated,
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      isUnavailable: _isUnavailable,
      initialPartners: const [],
      initialExchanges: _exchanges,
      onRetry: _load,
      onOpenPacts: widget.onOpenPacts,
      onBack: widget.onBack,
    );
  }
}
