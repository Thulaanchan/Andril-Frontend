import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

/// Consent-only, caller-owned Social preview. No messages, prompt, generation,
/// provider calls, local durable IDs or participant data. The host controls entry.
class SocialContextualConsentPanel extends StatefulWidget {
  const SocialContextualConsentPanel({
    super.key,
    required this.api,
    required this.session,
    this.mockEnabled = false,
    this.liveEvaluationEnabled = false,
    required this.authorizationChanges,
    required this.isAuthorized,
  });

  final AndrilApiClient api;
  final SessionController session;
  final bool mockEnabled;
  final bool liveEvaluationEnabled;
  final Listenable authorizationChanges;
  final bool Function() isAuthorized;

  @override
  State<SocialContextualConsentPanel> createState() =>
      _SocialContextualConsentPanelState();
}

class _SocialContextualConsentPanelState
    extends State<SocialContextualConsentPanel> {
  late final BackendSession? _owner;
  SocialContextualConsentOffer? _offer;
  SocialContextualConsentReference? _reference;
  String? _status;
  String? _consentRevision;
  String? _mockContent;
  String? _acquireKey;
  String? _decisionKey;
  String? _withdrawKey;
  SocialContextualConsentAction? _pendingDecision;
  bool _busy = false;
  bool _error = false;
  int _generation = 0;

  bool get _admitted => mounted &&
      _owner != null &&
      widget.session.backendSession == _owner &&
      widget.session.activeModule == 'social' &&
      widget.session.isModuleHomeAuthorized('social') &&
      widget.isAuthorized();

  @override
  void initState() {
    super.initState();
    _owner = widget.session.backendSession;
    widget.authorizationChanges.addListener(_authorizationChanged);
  }

  @override
  void didUpdateWidget(SocialContextualConsentPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authorizationChanges != widget.authorizationChanges) {
      oldWidget.authorizationChanges.removeListener(_authorizationChanged);
      widget.authorizationChanges.addListener(_authorizationChanged);
    }
    if (!_admitted) {
      _clear();
    } else if (oldWidget.mockEnabled && !widget.mockEnabled) {
      // Invalidate an in-flight synthetic result when the host closes the gate.
      _mockContent = null;
      if (_status == 'Attempting') {
        _generation++;
        _status = 'Unavailable';
        _busy = false;
      }
    }
  }

  void _clear() {
    _generation++;
    _offer = null;
    _reference = null;
    _status = null;
    _mockContent = null;
    _acquireKey = null;
    _decisionKey = null;
    _withdrawKey = null;
    _pendingDecision = null;
    _busy = false;
    _error = false;
  }

  void _authorizationChanged() {
    if (!mounted) return;
    if (!_admitted) setState(_clear);
  }

  @override
  void dispose() {
    widget.authorizationChanges.removeListener(_authorizationChanged);
    _clear();
    super.dispose();
  }

  Future<void> _run<T>(
    Future<T> Function(VoidCallback authorize) send,
    void Function(T) apply,
  ) async {
    if (_busy || !_admitted) return;
    final generation = _generation;
    void authorize() {
      if (!_admitted || generation != _generation) {
        throw const HandoffFailure(HandoffIssue.forbidden);
      }
    }
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      final result = await send(authorize);
      authorize();
      setState(() => apply(result));
    } catch (_) {
      if (_admitted && generation == _generation) {
        // A failed response can be a committed server action. Do not create a
        // different request or infer consent. Explicit retry reuses the key.
        setState(() => _error = true);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _busy = false);
      }
    }
  }

  bool get _terminal =>
      const {'Declined', 'Revoked', 'Expired', 'Completed', 'Failed', 'Unavailable'}
          .contains(_status);

  Future<void> _evaluateMock() async {
    final reference = _reference;
    if (!widget.mockEnabled || !_admitted || _busy || _withdrawKey != null ||
        reference == null ||
        _status != 'GrantedUnused') return;
    setState(() {
      _status = 'Attempting';
      _mockContent = null;
    });
    await _run<SocialContextualMockResult>(
      (authorize) => widget.api.evaluateSocialContextualMock(
        _owner!, reference: reference, authorizeAccess: authorize,
      ),
      (result) {
        _status = 'Completed';
        _mockContent = result.content;
      },
    );
    if (mounted && _admitted && _status == 'Attempting') {
      // The attempt may have committed. Only a fresh explicit request can
      // acquire another offer; never resend this evaluation.
      setState(() => _status = 'Unavailable');
    }
  }

  Future<void> _evaluateRecommendation() async {
    final reference = _reference;
    final consentRevision = _consentRevision;
    if (!widget.liveEvaluationEnabled || !_admitted || _busy ||
        _withdrawKey != null || reference == null || consentRevision == null ||
        _status != 'GrantedUnused') return;
    setState(() {
      _status = 'Attempting';
      _mockContent = null;
    });
    final attemptId = const Uuid().v4();
    await _run<SocialContextualRecommendationResult>(
      (authorize) => widget.api.evaluateSocialContextualRecommendation(
        _owner!,
        reference: reference,
        consentRevision: consentRevision,
        attemptId: attemptId,
        authorizeAccess: authorize,
      ),
      (result) {
        _status = result.delivered && !result.suppressed
            ? 'Completed'
            : 'Unavailable';
      },
    );
    if (mounted && _admitted && _status == 'Attempting') {
      setState(() => _status = 'Unavailable');
    }
  }

  Future<void> _acquire() async {
    if (!_admitted || _busy || (_reference != null && !_terminal)) return;
    final request = _acquireKey ??= const Uuid().v4();
    await _run<SocialContextualConsentOffer>(
      (authorize) => widget.api.acquireSocialContextualConsent(
        _owner!,
        requestId: request,
        previous: _reference,
        authorizeAccess: authorize,
      ),
      (offer) {
        _offer = offer;
        _reference = offer.reference;
        _status = 'AwaitingConsent';
        _consentRevision = null;
        _mockContent = null;
        _acquireKey = null;
        _decisionKey = null;
        _pendingDecision = null;
        _withdrawKey = null;
      },
    );
  }

  Future<void> _decide(SocialContextualConsentAction action) async {
    final offer = _offer;
    if (!_admitted || _busy || offer == null || _status != 'AwaitingConsent' ||
        (_pendingDecision != null && _pendingDecision != action)) return;
    _pendingDecision = action;
    final request = _decisionKey ??= const Uuid().v4();
    await _run<SocialContextualConsentResult>(
      (authorize) => widget.api.decideSocialContextualConsent(
        _owner!,
        offer: offer,
        action: action,
        requestId: request,
        authorizeAccess: authorize,
      ),
      _applyResult,
    );
  }

  Future<void> _recover({bool reconcileInterrupted = false}) async {
    if (!_admitted || _busy || _reference != null || _acquireKey != null) return;
    await _run<SocialContextualConsentRecovery?>(
      (authorize) => widget.api.recoverSocialContextualConsent(
        _owner!, authorizeAccess: authorize,
        reconcileInterrupted: reconcileInterrupted,
      ),
      (recovery) {
        _reference = recovery?.reference;
        _offer = recovery?.offer;
        _status = recovery?.state;
      },
    );
  }

  Future<void> _readStatus() async {
    final reference = _reference;
    if (!_admitted || _busy || reference == null || _acquireKey != null) return;
    await _run<SocialContextualConsentResult>(
      (authorize) => widget.api.requestSocialContextualConsent(
        _owner!,
        reference: reference,
        action: SocialContextualConsentAction.status,
        authorizeAccess: authorize,
      ),
      _applyResult,
    );
  }

  Future<void> _withdraw() async {
    final reference = _reference;
    if (!_admitted || _busy || reference == null || _pendingDecision != null ||
        _status != 'GrantedUnused') return;
    final request = _withdrawKey ??= const Uuid().v4();
    await _run<SocialContextualConsentResult>(
      (authorize) => widget.api.requestSocialContextualConsent(
        _owner!,
        reference: reference,
        action: SocialContextualConsentAction.withdraw,
        requestId: request,
        authorizeAccess: authorize,
      ),
      _applyResult,
    );
  }

  void _applyResult(SocialContextualConsentResult result) {
    final state = result.state ?? result.outcome;
    if (const {'AwaitingConsent', 'GrantedUnused', 'Declined', 'Expired', 'Revoked'}
        .contains(state)) {
      _status = state;
      if (state == 'GrantedUnused') {
        _consentRevision = result.revision;
      } else {
        _consentRevision = null;
      }
      if (state != 'AwaitingConsent') {
        _pendingDecision = null;
        _decisionKey = null;
      }
      if (state != 'GrantedUnused') _withdrawKey = null;
    } else {
      // No permission can be inferred from a denial or unexpected result.
      _error = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_admitted) return const SizedBox.shrink();
    final offer = _offer;
    final awaiting = _status == 'AwaitingConsent';
    final granted = _status == 'GrantedUnused';
    final label = switch (_status) {
      'AwaitingConsent' => 'Your choice is required.',
      'GrantedUnused' => 'Permission recorded. It expires if unused after five minutes.',
      'Declined' => 'Not now recorded. No new offer unless you request one.',
      'Expired' => 'Unused permission expired.',
      'Revoked' => 'Permission withdrawn.',
      'Completed' => 'Synthetic suggestion delivered.',
      'Unavailable' => 'The mock result could not be verified. Request again if you want a new offer.',
      _ => 'No private recommendation permission is active.',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Private AI suggestions', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(widget.mockEnabled
                  ? 'Isolated mock suggestion. No live model or private messages are used.'
                  : 'Consent preview only. Recommendation generation is unavailable.'),
              const SizedBox(height: 8),
              Text(label, key: const Key('c02-consent-status')),
              if (widget.mockEnabled && _mockContent != null)
                Text(_mockContent!, key: const Key('c02-mock-result')),
              if (_busy) const LinearProgressIndicator(),
              if (_error) const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Unable to verify the result. Check status or retry the same action.'),
              ),
              if (offer != null && awaiting) ...[
                const SizedBox(height: 12),
                Text(offer.recommendationDescription),
                const SizedBox(height: 6),
                Text(offer.currentConversationUseDescription),
                const SizedBox(height: 8),
                FilledButton(
                  key: const Key('c02-allow'),
                  onPressed: _busy || (_pendingDecision != null &&
                          _pendingDecision != SocialContextualConsentAction.allow)
                      ? null : () => _decide(SocialContextualConsentAction.allow),
                  child: Text(_pendingDecision == SocialContextualConsentAction.allow
                      ? 'Retry Allow' : 'Allow'),
                ),
                OutlinedButton(
                  key: const Key('c02-not-now'),
                  onPressed: _busy || (_pendingDecision != null &&
                          _pendingDecision != SocialContextualConsentAction.notNow)
                      ? null : () => _decide(SocialContextualConsentAction.notNow),
                  child: Text(_pendingDecision == SocialContextualConsentAction.notNow
                      ? 'Retry Not now' : 'Not now'),
                ),
              ],
              if (_reference == null && _acquireKey == null)
                TextButton(
                  key: const Key('c02-recover'),
                  onPressed: _busy ? null : () => _recover(),
                  child: const Text('Recover existing permission'),
                ),
              if (_reference == null && _acquireKey == null)
                TextButton(
                  key: const Key('c02-resume-interrupted'),
                  onPressed: _busy ? null : () => _recover(reconcileInterrupted: true),
                  child: const Text('Resume interrupted request'),
                ),
              if (_reference == null || _terminal)
                OutlinedButton(
                  key: const Key('c02-acquire'),
                  onPressed: _busy ? null : _acquire,
                  child: Text(_acquireKey != null ? 'Retry request'
                      : _reference == null ? 'Request consent' : 'Request again'),
                ),
              if (granted && widget.mockEnabled)
                FilledButton(
                  key: const Key('c02-evaluate-mock'),
                  onPressed: _busy || _withdrawKey != null ? null : _evaluateMock,
                  child: const Text('Show mock suggestion'),
                ),
              if (granted && widget.liveEvaluationEnabled && _consentRevision != null)
                FilledButton(
                  key: const Key('c02-evaluate-live'),
                  onPressed: _busy || _withdrawKey != null ? null : _evaluateRecommendation,
                  child: const Text('Evaluate suggestion'),
                ),
              if (granted)
                OutlinedButton(
                  key: const Key('c02-withdraw'),
                  onPressed: _busy ? null : _withdraw,
                  child: Text(_withdrawKey != null ? 'Retry withdrawal' : 'Withdraw permission'),
                ),
              if (_reference != null && _acquireKey == null)
                TextButton(
                  key: const Key('c02-status'),
                  onPressed: _busy ? null : _readStatus,
                  child: const Text('Check status'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
