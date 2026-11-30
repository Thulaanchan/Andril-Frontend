import 'package:flutter/material.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../domain/module_config.dart';
import '../navigation/chat_navigation_contract.dart';

/// Volatile presentation identity, never server authorization. Revoked scopes
/// cannot be revived; a new account/module/profile needs a new controller.
class ModuleChatLifecycle extends ChangeNotifier {
  final SessionController session;
  final AndrilModuleType moduleType;
  final String moduleProfileId;
  final bool Function() isModuleActive;
  final Listenable? changes;
  late final String? _subject;
  late final BackendSession? _session;
  final Map<String, String> _drafts = {};
  final Set<String> _denied = {};
  VoidCallback? _unregister;
  bool _invalidated = false;
  bool _disposed = false;
  int _generation = 0;

  /// Explicit local preview only; production conversation authority is absent.
  ModuleChatLifecycle.preview(
      {required this.session,
      required this.moduleType,
      required this.moduleProfileId,
      required this.isModuleActive,
      this.changes}) {
    _subject = session.subject;
    _session = session.backendSession;
    session.addListener(_checkAccess);
    changes?.addListener(_checkAccess);
    _unregister = session.registerPrivateStateClearer(invalidate);
    if (moduleProfileId.trim().isEmpty || !_readAccess()) _invalidated = true;
  }
  int get generation => _generation;
  bool get isActive => !_disposed && !_invalidated && _readAccess();
  bool _readAccess() {
    try {
      return _subject != null &&
          _subject.trim().isNotEmpty &&
          session.phase == SessionPhase.signedIn &&
          session.subject == _subject &&
          session.backendSession == _session &&
          isModuleActive();
    } catch (_) {
      return false;
    }
  }

  bool isCurrent(int ticket) => ticket == _generation && isActive;
  bool canOpen(String? id) =>
      isActive &&
      (id == null ||
          ((MockConversationCatalog.previewAllowedConversations[moduleType.name]
                      ?.contains(id) ??
                  false) &&
              !_denied.contains(id)));
  void recordDraft(String id, String text) {
    if (canOpen(id)) _drafts[id] = text;
  }

  String? draftFor(String id) => canOpen(id) ? _drafts[id] : null;

  /// Local preview revocation; does not define Hobbies relationship semantics.
  void denyPreviewConversation(String id) {
    if (!isActive) return;
    _denied.add(id);
    _drafts.remove(id);
    _generation++;
    notifyListeners();
  }

  void _checkAccess() {
    if (!isActive) invalidate();
  }

  void invalidate() {
    if (_disposed || _invalidated) return;
    _invalidated = true;
    _drafts.clear();
    _denied.clear();
    _generation++;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    invalidate();
    _disposed = true;
    session.removeListener(_checkAccess);
    changes?.removeListener(_checkAccess);
    _unregister?.call();
    super.dispose();
  }

  @override
  String toString() => 'ModuleChatLifecycle(private)';
}

class ModuleChatScope extends StatefulWidget {
  final ModuleChatLifecycle lifecycle;
  final Widget child;
  const ModuleChatScope(
      {super.key, required this.lifecycle, required this.child});
  static ModuleChatLifecycle? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_ChatScopeNotifier>()
      ?.notifier;
  @override
  State<ModuleChatScope> createState() => _ModuleChatScopeState();
}

class _ModuleChatScopeState extends State<ModuleChatScope> {
  @override
  void didUpdateWidget(covariant ModuleChatScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.lifecycle, widget.lifecycle)) {
      oldWidget.lifecycle.invalidate();
    }
  }

  @override
  Widget build(BuildContext context) =>
      _ChatScopeNotifier(lifecycle: widget.lifecycle, child: widget.child);
}

class _ChatScopeNotifier extends InheritedNotifier<ModuleChatLifecycle> {
  const _ChatScopeNotifier(
      {required ModuleChatLifecycle lifecycle, required super.child})
      : super(notifier: lifecycle);
}
