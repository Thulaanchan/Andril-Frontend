import 'package:flutter/material.dart';
import '../../profile/screens/social_profile_prototype.dart';
import '../domain/social_preferences_model.dart';

/// Screen S81: Edit Discovery Languages.
///
/// Follows M5-FE-S81 Discovery Preferences Governance & BRD §15.2:
/// - Reuses approved language options from [SocialPreferencesModel.defaultLanguages].
/// - Displays current selections with search filtering and individual toggling.
/// - Defensively emits an unmodifiable Set<String> of selected languages upon save.
/// - Allows cancellation without applying changes.
/// - Does not invent language-based matching weights or confidential scoring algorithms.
/// - Does not fabricate server-confirmed preference persistence; clarifies local preference scope.
/// - Responsive layout supporting 320dp, 400dp, and 800dp viewports.
class SocialDiscoveryLanguagesScreen extends StatefulWidget {
  final Set<String>? initialSelectedLanguages;
  final List<String>? availableLanguages;
  final ValueChanged<Set<String>>? onSave;
  final VoidCallback? onCancel;
  final Future<bool> Function(Set<String>)? onPersist;
  final SocialPreferencesModel? preferencesContext;
  final ValueChanged<SocialPreferencesModel>? onApplyPreferences;

  const SocialDiscoveryLanguagesScreen({
    super.key,
    this.initialSelectedLanguages,
    this.availableLanguages,
    this.onSave,
    this.onCancel,
    this.onPersist,
    this.preferencesContext,
    this.onApplyPreferences,
  });

  @override
  State<SocialDiscoveryLanguagesScreen> createState() =>
      _SocialDiscoveryLanguagesScreenState();
}

class _SocialDiscoveryLanguagesScreenState
    extends State<SocialDiscoveryLanguagesScreen> {
  late Set<String> _selectedLanguages;
  late TextEditingController _searchController;
  String _searchQuery = '';
  bool _saving = false;
  String? _saveError;

  List<String> get _languages =>
      widget.availableLanguages ?? SocialPreferencesModel.defaultLanguages;

  List<String> get _filteredLanguages {
    if (_searchQuery.trim().isEmpty) return _languages;
    final query = _searchQuery.trim().toLowerCase();
    return _languages
        .where((lang) => lang.toLowerCase().contains(query))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _selectedLanguages = Set<String>.from(
      widget.initialSelectedLanguages ??
          widget.preferencesContext?.languages ??
          const {},
    );
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleLanguage(String language) {
    if (_saving) return;
    setState(() {
      if (_selectedLanguages.contains(language)) {
        _selectedLanguages.remove(language);
      } else {
        _selectedLanguages.add(language);
      }
    });
  }

  void _clearAll() {
    if (_saving) return;
    setState(() {
      _selectedLanguages.clear();
    });
  }

  Future<void> _handleSave() async {
    if (_saving) return;
    final unmodifiableSelection = Set<String>.unmodifiable(_selectedLanguages);
    final persist = widget.onPersist;
    if (persist != null) {
      setState(() { _saving = true; _saveError = null; });
      var saved = false;
      try { saved = await persist(unmodifiableSelection); } catch (_) { saved = false; }
      if (!mounted) return;
      setState(() { _saving = false; });
      if (!saved) {
        setState(() => _saveError = 'Languages could not be verified as saved. Reload and try again.');
        return;
      }
    }
    widget.onSave?.call(unmodifiableSelection);

    if (widget.preferencesContext != null &&
        widget.onApplyPreferences != null) {
      final updatedModel = widget.preferencesContext!.copyWith(
        languages: _selectedLanguages,
      );
      widget.onApplyPreferences!(updatedModel);
    }

    if (widget.onSave == null && widget.onApplyPreferences == null) {
      Navigator.of(context).maybePop(unmodifiableSelection);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredLanguages;
    return SocialDiscoveryScaffold(
        title: 'Edit Discovery Languages',
        subtitle: 'Choose languages you communicate in.',
        appBar: AppBar(
            leading: IconButton(
                key: const Key('cancel_languages_button'),
                tooltip: 'Cancel',
                icon: const Icon(Icons.arrow_back),
                onPressed:
                    widget.onCancel ?? () => Navigator.of(context).maybePop()),
            actions: [
              if (_selectedLanguages.isNotEmpty)
                TextButton(
                    key: const Key('clear_all_languages_button'),
                    onPressed: _clearAll,
                    child: const Text('Clear All'))
            ]),
        body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                      'Select the languages you prefer members in Discovery to speak.',
                      style: TextStyle(
                          fontSize: 13,
                          color: SocialPrototypeColors.textSecondary)),
                  const SizedBox(height: 12),
                  if (_saveError != null) Text(_saveError!, key: const Key('language_save_error')),
                  TextField(
                      key: const Key('language_search_field'),
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                      decoration: InputDecoration(
                          hintText: 'Search languages...',
                          filled: true,
                          fillColor: Colors.white,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  }),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                  color: SocialPrototypeColors.borderLight)),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                  color: SocialPrototypeColors.borderLight)))),
                  const SizedBox(height: 8),
                  Text('Selected (${_selectedLanguages.length})',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: SocialPrototypeColors.primaryPurple)),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                            'No languages found matching "$_searchQuery".',
                            textAlign: TextAlign.center))
                  else
                    SocialProfileSurface(
                        radius: 18,
                        padding: EdgeInsets.zero,
                        child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => const Divider(
                                height: 1,
                                indent: 20,
                                endIndent: 20,
                                color: SocialPrototypeColors.borderSubtle),
                            itemBuilder: (context, index) {
                              final language = filtered[index];
                              return Material(
                                  color: Colors.transparent,
                                  child: CheckboxListTile(
                                      key: Key('language_tile_$language'),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 20, vertical: 8),
                                      title: Text(language,
                                          style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: SocialPrototypeColors
                                                  .textPrimary)),
                                      value:
                                          _selectedLanguages.contains(language),
                                      onChanged: (_) =>
                                          _toggleLanguage(language),
                                      activeColor:
                                          SocialPrototypeColors.primaryPurple,
                                      controlAffinity:
                                          ListTileControlAffinity.trailing));
                            })),
                  const SizedBox(height: 24),
                  SizedBox(
                      height: 52,
                      child: ElevatedButton(
                          key: const Key('save_languages_button'),
                          onPressed: _saving ? null : _handleSave,
                          style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  SocialPrototypeColors.primaryPurple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16))),
                          child: const Text('Save Languages',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Roboto')))),
                ])));
  }
}
