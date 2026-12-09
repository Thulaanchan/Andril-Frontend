import 'package:flutter/material.dart';

import '../data/social_interest_selections_repository.dart';
import '../domain/social_preferences_model.dart';
import 'social_preferences_screen.dart';

/// Production interests-only section of S03. The remaining preferences
/// are not submitted until their separate contract is connected.
class SocialInterestSelectionsEditor extends StatefulWidget {
  const SocialInterestSelectionsEditor({
    super.key,
    required this.repository,
    required this.authorizationChanges,
    this.onOpenMatchingPreferences,
  });

  final SocialInterestSelectionsRepository repository;
  final Listenable authorizationChanges;
  final void Function(BuildContext)? onOpenMatchingPreferences;

  @override
  State<SocialInterestSelectionsEditor> createState() =>
      _SocialInterestSelectionsEditorState();
}

class _SocialInterestSelectionsEditorState
    extends State<SocialInterestSelectionsEditor> {
  SocialInterestSelectionsSnapshot? _snapshot;
  bool _loading = true;
  bool _saving = false;
  bool _invalidated = false;
  String? _message;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_authorizationChanged);
    _load();
  }

  void _authorizationChanged() {
    if (!mounted || _invalidated || widget.repository.isCurrent) return;
    setState(() {
      _invalidated = true;
      _generation++;
      _snapshot = null;
      _loading = false;
      _saving = false;
      _message = 'Social access is no longer available.';
    });
  }

  Future<void> _load({bool afterSave = false}) async {
    if (_invalidated) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _snapshot = null;
      _message = null;
    });
    try {
      final snapshot = await widget.repository.load();
      if (!mounted || generation != _generation) return;
      if (!widget.repository.isCurrent) {
        _authorizationChanged();
        return;
      }
      setState(() {
        _snapshot = snapshot;
        _loading = false;
        _message = afterSave ? 'Interests saved.' : null;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      if (!widget.repository.isCurrent) {
        _authorizationChanged();
        return;
      }
      setState(() {
        _loading = false;
        _message = afterSave
            ? 'Interests were saved, but the latest selections could not be loaded.'
            : 'Social interests could not be loaded.';
      });
    }
  }

  Future<bool> _save(SocialPreferencesModel draft) async {
    final snapshot = _snapshot;
    if (_saving || _invalidated || snapshot == null ||
        !widget.repository.isCurrent) return false;
    final generation = _generation;
    _saving = true;
    try {
      await widget.repository.save(snapshot, draft.selectedInterests);
      if (!mounted || generation != _generation ||
          !widget.repository.isCurrent) return false;
      return true;
    } catch (_) {
      if (mounted && generation == _generation) {
        if (!widget.repository.isCurrent) {
          _authorizationChanged();
        } else {
          // Commit standing is unknown. Read again before permitting a new write.
          setState(() {
            _generation++;
            _snapshot = null;
            _message = 'Save could not be confirmed. Reload saved interests before trying again.';
          });
        }
      }
      return false;
    } finally {
      _saving = false;
    }
  }

  void _openMatchingPreferences() {
    if (_saving || _invalidated || !widget.repository.isCurrent) return;
    widget.onOpenMatchingPreferences?.call(context);
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_authorizationChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    if (_invalidated || !widget.repository.isCurrent) {
      return const Scaffold(
        body: SafeArea(child: Center(child: Text('Social access is unavailable.'))),
      );
    }
    if (_loading || snapshot == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Social Interests')),
        body: SafeArea(
          child: Center(
            child: _loading
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_message ?? 'Social interests unavailable.'),
                      TextButton(onPressed: () => _load(), child: const Text('Retry')),
                      if (widget.onOpenMatchingPreferences != null)
                        OutlinedButton(
                          onPressed: _openMatchingPreferences,
                          child: const Text('Edit Matching Preferences'),
                        ),
                    ],
                  ),
          ),
        ),
      );
    }
    return SocialPreferencesScreen(
      key: ValueKey(_generation),
      interestsOnly: true,
      initialPreferences: SocialPreferencesModel(
        selectedInterests: snapshot.interestIds ?? const <String>{},
      ),
      interestCatalog: snapshot.catalogue,
      initialStatusMessage: _message,
      onOpenMatchingPreferences: widget.onOpenMatchingPreferences == null
          ? null
          : _openMatchingPreferences,
      onBack: () => Navigator.of(context).maybePop(),
      onSave: _save,
      onContinue: (_) => _load(afterSave: true),
    );
  }
}
