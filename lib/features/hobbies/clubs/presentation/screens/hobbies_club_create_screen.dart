import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_club.dart';
import '../../domain/entities/hobbies_club_creation_policy.dart';
import '../widgets/hobbies_club_management_dialogs.dart';
import '../widgets/hobbies_club_privacy_badge.dart';

/// Presentation states for [HobbiesClubCreateScreen].
enum HobbiesClubCreateState {
  /// Creation screen is ready for presentation (subject to trusted quota checks).
  ready,

  /// Creation capability and quota data are loading.
  loading,

  /// Service or contract integration is pending / creation capability unavailable.
  unavailable,

  /// Account has reached its trusted creation quota limit (e.g., 5 of 5 Free clubs).
  quotaReached,

  /// Recoverable error state with optional retry action.
  error,

  /// Access denied or blocked (withholds creation form and club context).
  accessDenied,

  /// Confirmed creation outcome (exercised strictly through explicit test fixtures
  /// or verified backend responses; never fabricated client-side).
  success,
}

/// Standalone Hobbies Club Creation UI Foundation (CF-06, CF-07, BRD v2.4-R1 §07.1).
///
/// Reconstructs the prototype Club Creation experience using official Hobbies
/// theme tokens while enforcing fail-closed capability, quota, validation,
/// and non-optimistic submission boundaries.
class HobbiesClubCreateScreen extends StatefulWidget {
  final HobbiesClubCreateState state;
  final HobbiesClubCreationQuota? creationQuota;
  final HobbiesClub? createdClub;
  final bool isSubmitting;
  final bool isAccessBlocked;
  final String? errorMessage;
  final VoidCallback? onBackTap;
  final VoidCallback? onCancelTap;
  final VoidCallback? onRetry;
  final ValueChanged<HobbiesClubCreationDraft>? onSubmit;
  final ValueChanged<String>? onViewCreatedClubTap;
  final ValueChanged<String>? onManageCreatedClubTap;

  const HobbiesClubCreateScreen({
    super.key,
    this.state = HobbiesClubCreateState.ready,
    this.creationQuota,
    this.createdClub,
    this.isSubmitting = false,
    this.isAccessBlocked = false,
    this.errorMessage,
    this.onBackTap,
    this.onCancelTap,
    this.onRetry,
    this.onSubmit,
    this.onViewCreatedClubTap,
    this.onManageCreatedClubTap,
  });

  @override
  State<HobbiesClubCreateScreen> createState() =>
      _HobbiesClubCreateScreenState();
}

class _HobbiesClubCreateScreenState extends State<HobbiesClubCreateScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final TextEditingController _ruleController = TextEditingController();

  late String _selectedCategory;
  bool _isPrivate = false;
  int _selectedBannerIndex = 0;
  final List<String> _tags = <String>[];
  late final List<String> _rules;
  bool _isDirty = false;

  HobbiesClubCreationQuota? _activeQuota;
  HobbiesClub? _activeCreatedClub;

  static const List<List<Color>> _bannerGradients = <List<Color>>[
    <Color>[Color(0xFF064E3B), Color(0xFF0D9488)], // Teal forest
    <Color>[Color(0xFF1E3A8A), Color(0xFF3B82F6)], // Oceanic blue
    <Color>[Color(0xFF78350F), Color(0xFFD97706)], // Warm amber earth
    <Color>[Color(0xFF4C1D95), Color(0xFF8B5CF6)], // Deep violet
    <Color>[Color(0xFF134E4A), Color(0xFF14B8A6)], // Emerald mint
    <Color>[Color(0xFF831843), Color(0xFFEC4899)], // Rose magenta
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = HobbiesClubCategories.supported.first;
    _rules = List<String>.from(HobbiesClubCategories.defaultSeedRules);
    _nameController.addListener(_handleTextChanged);
    _descController.addListener(_handleTextChanged);
    _syncAuthorizedState();
  }

  @override
  void didUpdateWidget(HobbiesClubCreateScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAuthorizedState();
  }

  void _syncAuthorizedState() {
    if (widget.isAccessBlocked ||
        widget.state == HobbiesClubCreateState.accessDenied) {
      // Fail-closed: immediately purge authorized quota and created outcome state.
      _activeQuota = null;
      _activeCreatedClub = null;
      return;
    }

    _activeQuota = widget.creationQuota;
    _activeCreatedClub =
        widget.state == HobbiesClubCreateState.success ? widget.createdClub : null;
  }

  void _handleTextChanged() {
    if (!_isDirty &&
        (_nameController.text.isNotEmpty || _descController.text.isNotEmpty)) {
      _isDirty = true;
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_handleTextChanged);
    _descController.removeListener(_handleTextChanged);
    _nameController.dispose();
    _descController.dispose();
    _tagController.dispose();
    _ruleController.dispose();
    super.dispose();
  }

  bool get _isAuthorizedReady =>
      !widget.isAccessBlocked &&
      widget.state == HobbiesClubCreateState.ready &&
      !(_activeQuota?.isQuotaReached ?? false);

  bool get _canSubmit =>
      _isAuthorizedReady &&
      (_activeQuota?.isCreationAuthorized ?? false) &&
      widget.onSubmit != null &&
      !widget.isSubmitting;

  Future<void> _handleSafeExit({required bool isCancel}) async {
    if (_isAuthorizedReady && _isDirty) {
      final bool? discard =
          await HobbiesClubManagementDialogs.showDiscardDraftDialog(context);
      if (discard != true || !mounted) {
        return;
      }
    }

    if (isCancel && widget.onCancelTap != null) {
      widget.onCancelTap!();
      return;
    }
    if (widget.onBackTap != null) {
      widget.onBackTap!();
      return;
    }
    if (mounted) {
      Navigator.of(context).maybePop();
    }
  }

  void _addTag() {
    final String text = _tagController.text.trim();
    if (text.isNotEmpty && !_tags.contains(text) && _tags.length < 5) {
      setState(() {
        _tags.add(text);
        _tagController.clear();
        _isDirty = true;
      });
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
      _isDirty = true;
    });
  }

  void _addRule() {
    final String text = _ruleController.text.trim();
    if (text.isNotEmpty && _rules.length < 10) {
      setState(() {
        _rules.add(text);
        _ruleController.clear();
        _isDirty = true;
      });
    }
  }

  void _removeRule(int index) {
    setState(() {
      _rules.removeAt(index);
      _isDirty = true;
    });
  }

  void _handleSubmit() {
    if (!_canSubmit) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    widget.onSubmit!(
      HobbiesClubCreationDraft(
        name: _nameController.text.trim(),
        description: _descController.text.trim(),
        category: _selectedCategory,
        isPrivate: _isPrivate,
        bannerIndex: _selectedBannerIndex,
        tags: _tags,
        rules: _rules,
      ),
    );
  }

  String _sanitizeErrorMessage(String? raw) {
    final String trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Unable to load club creation availability.';
    }
    final String lower = trimmed.toLowerCase();
    if (lower.contains('exception:') ||
        lower.contains('stacktrace') ||
        lower.contains('bearer ') ||
        lower.contains('http://') ||
        lower.contains('https://')) {
      return 'Unable to load club creation availability.';
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final bool showActionBar = !widget.isAccessBlocked &&
        widget.state == HobbiesClubCreateState.ready &&
        !(_activeQuota?.isQuotaReached ?? false);

    return AndrilHobbiesScaffold(
      bottomNavigationBar: showActionBar ? _buildBottomBar(context) : null,
      body: Column(
        children: <Widget>[
          _buildTopBar(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Back from Create Club',
            child: IconButton(
              key: const Key('hobbies_club_create_back_button'),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: HobbiesTheme.textDark,
              ),
              tooltip: 'Back',
              onPressed: () => _handleSafeExit(isCancel: false),
            ),
          ),
          const SizedBox(width: 4.0),
          const Expanded(
            child: Text(
              'Create New Club',
              style: TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
                letterSpacing: -0.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.isAccessBlocked ||
        widget.state == HobbiesClubCreateState.accessDenied) {
      return _buildAccessDeniedState();
    }

    switch (widget.state) {
      case HobbiesClubCreateState.loading:
        return _buildLoadingSkeleton();
      case HobbiesClubCreateState.unavailable:
        return _buildUnavailableState();
      case HobbiesClubCreateState.quotaReached:
        return _buildQuotaReachedState(_activeQuota);
      case HobbiesClubCreateState.error:
        return _buildErrorState();
      case HobbiesClubCreateState.accessDenied:
        return _buildAccessDeniedState();
      case HobbiesClubCreateState.success:
        if (_activeCreatedClub == null) {
          return _buildUnavailableState();
        }
        return _buildSuccessState(_activeCreatedClub!);
      case HobbiesClubCreateState.ready:
        if (_activeQuota?.isQuotaReached ?? false) {
          return _buildQuotaReachedState(_activeQuota);
        }
        return _buildCreationForm();
    }
  }

  Widget _buildCreationForm() {
    final List<Color> gradient = _bannerGradients[_selectedBannerIndex];

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        key: const Key('hobbies_club_create_scroll_view'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _buildQuotaStatusBanner(),
            const SizedBox(height: 14.0),

            // Cover Theme Banner Preview & Swatches
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Club Cover Theme',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  Container(
                    key: const Key('hobbies_club_create_banner_preview'),
                    width: double.infinity,
                    padding: const EdgeInsets.all(14.0),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: gradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8.0,
                                  vertical: 3.0,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(10.0),
                                ),
                                child: Text(
                                  _selectedCategory,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            HobbiesClubPrivacyBadge(isPrivate: _isPrivate),
                          ],
                        ),
                        const SizedBox(height: 12.0),
                        Text(
                          _nameController.text.trim().isNotEmpty
                              ? _nameController.text.trim()
                              : 'Club Name Preview',
                          style: const TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List<Widget>.generate(
                        _bannerGradients.length,
                        (int i) {
                          final bool isSelected = _selectedBannerIndex == i;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: Semantics(
                              button: true,
                              selected: isSelected,
                              label: 'Cover theme ${i + 1}',
                              child: InkWell(
                                key: Key('hobbies_club_create_banner_$i'),
                                onTap: () => setState(() {
                                  _selectedBannerIndex = i;
                                  _isDirty = true;
                                }),
                                borderRadius: BorderRadius.circular(10.0),
                                child: Container(
                                  width: 44.0,
                                  height: 44.0,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: _bannerGradients[i],
                                    ),
                                    borderRadius: BorderRadius.circular(10.0),
                                    border: Border.all(
                                      color: isSelected
                                          ? HobbiesTheme.textDark
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                  ),
                                  child: isSelected
                                      ? const Icon(
                                          Icons.check,
                                          color: Colors.white,
                                          size: 20.0,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14.0),

            // Identity & Description Card
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Club Name',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  TextFormField(
                    key: const Key('hobbies_club_create_name_input'),
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: _inputDecoration(
                      hintText: 'e.g. Colombo Analog Photographers',
                    ),
                    validator: (String? value) {
                      final String trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Club name is required';
                      }
                      if (trimmed.length < 3) {
                        return 'Name must be at least 3 characters';
                      }
                      if (trimmed.length > 50) {
                        return 'Name must be 50 characters or less';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16.0),
                  const Text(
                    'Category',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 8.0,
                    children:
                        HobbiesClubCategories.supported.map((String category) {
                      final bool isSelected = _selectedCategory == category;
                      return ChoiceChip(
                        key: Key(
                          'hobbies_club_create_category_${category.toLowerCase().replaceAll(' ', '_')}',
                        ),
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (bool selected) {
                          if (selected) {
                            setState(() {
                              _selectedCategory = category;
                              _isDirty = true;
                            });
                          }
                        },
                        selectedColor: const Color(0xFF064E3B),
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : HobbiesTheme.textDark,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.0),
                          side: BorderSide(
                            color: isSelected
                                ? const Color(0xFF064E3B)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16.0),
                  const Text(
                    'About the Club',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  TextFormField(
                    key: const Key('hobbies_club_create_desc_input'),
                    controller: _descController,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: _inputDecoration(
                      hintText:
                          'Describe what your community focuses on and who should join...',
                    ),
                    validator: (String? value) {
                      final String trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Description is required';
                      }
                      if (trimmed.length < 10) {
                        return 'Please provide at least 10 characters';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14.0),

            // Privacy Selection Card
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Club Privacy Type',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                  _buildPrivacyOption(
                    key: const Key('hobbies_club_create_privacy_public'),
                    isPrivateOption: false,
                    title: 'Public Club',
                    description:
                        'Eligible members can view and join directly up to club capacity (50 Free / 100 Premium).',
                    icon: Icons.public_rounded,
                  ),
                  const SizedBox(height: 8.0),
                  _buildPrivacyOption(
                    key: const Key('hobbies_club_create_privacy_private'),
                    isPrivateOption: true,
                    title: 'Private Club',
                    description:
                        'Prospective members submit a join request for organizer review and approval.',
                    icon: Icons.lock_outline_rounded,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14.0),

            // Interest Tags Card
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Interest Tags (Optional, max 5)',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          key: const Key('hobbies_club_create_tag_input'),
                          controller: _tagController,
                          decoration: _inputDecoration(
                            hintText: 'e.g. 35mm, Darkroom, Portrait',
                          ),
                          onSubmitted: (_) => _addTag(),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      IconButton(
                        key: const Key('hobbies_club_create_add_tag_button'),
                        onPressed: _tags.length < 5 ? _addTag : null,
                        tooltip: 'Add interest tag',
                        icon: const Icon(
                          Icons.add_circle,
                          color: Color(0xFF064E3B),
                          size: 28.0,
                        ),
                      ),
                    ],
                  ),
                  if (_tags.isNotEmpty) ...[
                    const SizedBox(height: 10.0),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: _tags.map((String tag) {
                        return Chip(
                          label: Text(
                            '#$tag',
                            style: const TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF064E3B),
                            ),
                          ),
                          backgroundColor: const Color(0xFFE6FAF4),
                          onDeleted: () => _removeTag(tag),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14.0),

            // Community Rules & Configuration Card
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: _sectionCardDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Community Guidelines & Rules (Optional, max 10)',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          key: const Key('hobbies_club_create_rule_input'),
                          controller: _ruleController,
                          decoration: _inputDecoration(
                            hintText: 'Add a community guideline...',
                          ),
                          onSubmitted: (_) => _addRule(),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      ElevatedButton(
                        key: const Key('hobbies_club_create_add_rule_button'),
                        onPressed: _rules.length < 10 ? _addRule : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF064E3B),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(56.0, 44.0),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14.0,
                            vertical: 10.0,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                        ),
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10.0),
                  if (_rules.isEmpty)
                    const Text(
                      'No initial rules added.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: HobbiesTheme.textSecondary,
                      ),
                    )
                  else
                    ...List<Widget>.generate(_rules.length, (int i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '${i + 1}.',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF064E3B),
                              ),
                            ),
                            const SizedBox(width: 8.0),
                            Expanded(
                              child: Text(
                                _rules[i],
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: HobbiesTheme.textDark,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            IconButton(
                              key: Key('hobbies_club_create_remove_rule_$i'),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18.0,
                                color: HobbiesTheme.errorColor,
                              ),
                              tooltip: 'Remove rule',
                              onPressed: () => _removeRule(i),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuotaStatusBanner() {
    final HobbiesClubCreationQuota? quota = _activeQuota;

    if (quota == null || !quota.hasQuotaData) {
      return Container(
        key: const Key('hobbies_club_create_quota_unavailable_banner'),
        width: double.infinity,
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF475569),
              size: 20.0,
            ),
            SizedBox(width: 10.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Creation Quota Unavailable',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  SizedBox(height: 2.0),
                  Text(
                    'Creation availability and tier quota information are pending trusted M5 backend verification.',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: HobbiesTheme.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (quota.canCreate != true) {
      return Container(
        key: const Key('hobbies_club_create_capability_missing_banner'),
        width: double.infinity,
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(14.0),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.lock_clock_rounded,
              color: Color(0xFF92400E),
              size: 20.0,
            ),
            SizedBox(width: 10.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Creation Capability Unavailable',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                  SizedBox(height: 2.0),
                  Text(
                    'Club submission is disabled because creation authorization is not active.',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: Color(0xFFB45309),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final bool isUnlimited = quota.isUnlimited == true;
    final String heading = isUnlimited
        ? 'Premium Plan: Unlimited Club Creations'
        : 'Free Plan: ${quota.createdClubsCount} of ${quota.maxCreationLimit} Clubs Created';
    final String subtitle = isUnlimited
        ? 'Up to ${HobbiesClubCreationQuota.premiumMemberCapacity} members per Club (all roles count toward capacity).'
        : '${quota.remainingCreations} creation slot(s) remaining. Free Clubs support up to ${HobbiesClubCreationQuota.freeMemberCapacity} members.';

    return Container(
      key: const Key('hobbies_club_create_quota_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: const Color(0xFFE6FAF4),
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            isUnlimited
                ? Icons.workspace_premium_rounded
                : Icons.verified_outlined,
            color: const Color(0xFF064E3B),
            size: 20.0,
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  heading,
                  style: const TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF064E3B),
                  ),
                ),
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF065F46),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyOption({
    required Key key,
    required bool isPrivateOption,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final bool isSelected = _isPrivate == isPrivateOption;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: title,
      child: InkWell(
        key: key,
        onTap: () => setState(() {
          _isPrivate = isPrivateOption;
          _isDirty = true;
        }),
        borderRadius: BorderRadius.circular(12.0),
        child: Container(
          padding: const EdgeInsets.all(12.0),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFE6FAF4)
                : Colors.white,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF064E3B)
                  : const Color(0xFFE2E8F0),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                icon,
                color: isSelected
                    ? const Color(0xFF064E3B)
                    : HobbiesTheme.textSecondary,
                size: 20.0,
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? const Color(0xFF064E3B)
                            : HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12.0,
                        color: HobbiesTheme.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected
                    ? const Color(0xFF064E3B)
                    : HobbiesTheme.textSecondary,
                size: 20.0,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      key: const Key('hobbies_club_create_action_bar'),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 12.0),
          child: LayoutBuilder(
            builder: (BuildContext ctx, BoxConstraints constraints) {
              final double textScale =
                  MediaQuery.textScalerOf(ctx).scale(1.0);
              final bool stackActions =
                  constraints.maxWidth < 340.0 || textScale > 1.3;

              final Widget cancelButton = SizedBox(
                width: double.infinity,
                height: 46.0,
                child: OutlinedButton(
                  key: const Key('hobbies_club_create_cancel_button'),
                  onPressed: widget.isSubmitting
                      ? null
                      : () => _handleSafeExit(isCancel: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HobbiesTheme.textDark,
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              );

              final Widget submitButton = Semantics(
                button: true,
                enabled: _canSubmit,
                label: 'Create Club',
                child: SizedBox(
                  width: double.infinity,
                  height: 46.0,
                  child: ElevatedButton(
                    key: const Key('hobbies_club_create_submit_button'),
                    onPressed: _canSubmit ? _handleSubmit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF064E3B),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE2E8F0),
                      disabledForegroundColor: const Color(0xFF94A3B8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    child: widget.isSubmitting
                        ? const SizedBox(
                            width: 20.0,
                            height: 20.0,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.0,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Create Club',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              );

              if (stackActions) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    submitButton,
                    const SizedBox(height: 8.0),
                    cancelButton,
                  ],
                );
              }
              return Row(
                children: <Widget>[
                  Expanded(flex: 2, child: cancelButton),
                  const SizedBox(width: 10.0),
                  Expanded(flex: 3, child: submitButton),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildQuotaReachedState(HobbiesClubCreationQuota? quota) {
    final String usageText =
        (quota != null &&
                quota.createdClubsCount != null &&
                quota.maxCreationLimit != null)
            ? 'Creation Quota: ${quota.createdClubsCount} of ${quota.maxCreationLimit} Clubs Active'
            : 'Free Tier Club Creation Limit Reached';

    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_create_quota_reached_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64.0,
            height: 64.0,
            decoration: const BoxDecoration(
              color: Color(0xFFFEF3C7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.workspace_premium_rounded,
              color: Color(0xFFD97706),
              size: 32.0,
            ),
          ),
          const SizedBox(height: 14.0),
          const Text(
            'Free Club Limit Reached',
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8.0),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 6.0,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(10.0),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Text(
              usageText,
              style: const TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                color: Color(0xFFB45309),
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 10.0),
          const Text(
            'Free accounts can create up to 5 Clubs. Upgrade to Premium for unlimited Clubs or archive an existing Club.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.0,
              color: HobbiesTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessState(HobbiesClub createdClub) {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_create_success_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64.0,
            height: 64.0,
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF16A34A),
              size: 36.0,
            ),
          ),
          const SizedBox(height: 16.0),
          const Text(
            'Club Created Successfully!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 10.0),
          Text(
            createdClub.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: Color(0xFF064E3B),
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            createdClub.description,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: HobbiesTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 20.0),
          SizedBox(
            width: double.infinity,
            height: 46.0,
            child: ElevatedButton(
              key: const Key('hobbies_club_create_manage_created_button'),
              onPressed: widget.onManageCreatedClubTap != null
                  ? () => widget.onManageCreatedClubTap!(createdClub.id)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF064E3B),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFE2E8F0),
                disabledForegroundColor: const Color(0xFF94A3B8),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
              child: const Text(
                'Manage Club',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8.0),
          SizedBox(
            width: double.infinity,
            height: 44.0,
            child: OutlinedButton(
              key: const Key('hobbies_club_create_view_created_button'),
              onPressed: widget.onViewCreatedClubTap != null
                  ? () => widget.onViewCreatedClubTap!(createdClub.id)
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF064E3B),
                side: const BorderSide(color: Color(0xFF064E3B)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
              child: const Text(
                'View Club Details',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnavailableState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_create_unavailable_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64.0,
            height: 64.0,
            decoration: const BoxDecoration(
              color: Color(0xFFE6FAF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.groups_outlined,
              color: Color(0xFF0F766E),
              size: 32.0,
            ),
          ),
          const SizedBox(height: 16.0),
          const Text(
            'Club Creation Integration Pending',
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Club creation and quota verification are pending M5 OpenAPI contract integration.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.0,
              color: HobbiesTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return SingleChildScrollView(
      key: const Key('hobbies_club_create_loading_skeleton'),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: <Widget>[
          Container(
            height: 76.0,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(16.0),
            ),
          ),
          const SizedBox(height: 14.0),
          Container(
            height: 180.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
          ),
          const SizedBox(height: 14.0),
          Container(
            height: 140.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_create_error_banner'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            color: HobbiesTheme.errorColor,
            size: 40.0,
          ),
          const SizedBox(height: 12.0),
          Text(
            _sanitizeErrorMessage(widget.errorMessage),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          if (widget.onRetry != null) ...[
            const SizedBox(height: 12.0),
            OutlinedButton(
              key: const Key('hobbies_club_create_retry_button'),
              onPressed: widget.onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF064E3B),
                side: const BorderSide(color: Color(0xFF064E3B)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccessDeniedState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_create_access_denied'),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.lock_outline_rounded,
            size: 48.0,
            color: Color(0xFF475569),
          ),
          SizedBox(height: 12.0),
          Text(
            'Club Creation Restricted',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6.0),
          Text(
            'You do not have permission to create a club or authorization has been revoked.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildScrollablePlaceholder({
    required Widget child,
    Key? key,
  }) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          key: key,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _sectionCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16.0),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    );
  }

  InputDecoration _inputDecoration({required String hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 13.0,
        color: HobbiesTheme.textSecondary,
      ),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Color(0xFF064E3B), width: 1.5),
      ),
    );
  }
}
