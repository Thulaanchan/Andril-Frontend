import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_motion.dart';

import '../../domain/entities/hobbies_diary_entry.dart';

enum HobbiesDiaryScreenState {
  unavailable,
  loading,
  ready,
  error,
  accessDenied
}

/// Hobbies Private Diary Screen (`CF-13` / H37-H42).
///
/// Enforces `'hobbies'` module isolation, single-entry-per-date cardinality,
/// aligned 7-column Mon–Sun calendar layout, unsaved-changes confirmation, and
/// 2-step delete confirmation.
class HobbiesDiaryScreen extends StatefulWidget {
  const HobbiesDiaryScreen({
    super.key,
    this.screenState = HobbiesDiaryScreenState.unavailable,
    this.entries = const <HobbiesDiaryEntry>[],
    this.initialDate,
    this.onSaveEntry,
    this.onDeleteEntry,
    this.onRetry,
    this.errorMessage,
  });

  final HobbiesDiaryScreenState screenState;
  final List<HobbiesDiaryEntry> entries;
  final DateTime? initialDate;
  final ValueChanged<HobbiesDiaryEntry>? onSaveEntry;
  final ValueChanged<HobbiesDiaryEntry>? onDeleteEntry;
  final VoidCallback? onRetry;
  final String? errorMessage;

  @override
  State<HobbiesDiaryScreen> createState() => _HobbiesDiaryScreenState();
}

class _HobbiesDiaryScreenState extends State<HobbiesDiaryScreen> {
  static const List<String> _weekdayHeaders = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late DateTime _selectedDate;
  late DateTime _displayedMonth;

  @override
  void initState() {
    super.initState();
    final base = widget.initialDate ?? DateTime(2026, 12, 1);
    _selectedDate = DateTime(base.year, base.month, base.day);
    _displayedMonth = DateTime(base.year, base.month, 1);
  }

  Map<String, HobbiesDiaryEntry> get _entriesByDate =>
      HobbiesDiaryPolicy.indexByDate(widget.entries);

  Future<void> _openEditor(HobbiesDiaryEntry? existing) async {
    if (widget.onSaveEntry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your Diary entry cannot be saved right now. Please try again later.',
          ),
        ),
      );
      return;
    }

    final result = await showModalBottomSheet<HobbiesDiaryEntry>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (sheetContext) => _DiaryEditorSheet(
        dateKey: HobbiesDiaryEntry.formatDateKey(_selectedDate),
        existing: existing,
      ),
    );
    if (result != null) {
      widget.onSaveEntry!(result);
    }
  }

  Future<void> _confirmDelete(HobbiesDiaryEntry entry) async {
    if (widget.onDeleteEntry == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Diary Entry?'),
        content: Text(
          'Delete your private Hobbies diary entry for ${entry.dateKey}?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('hobbies_diary_confirm_delete_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: HobbiesTheme.errorColor,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.onDeleteEntry!(entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entriesMap = _entriesByDate;
    final selectedKey = HobbiesDiaryEntry.formatDateKey(_selectedDate);
    final selectedEntry = entriesMap[selectedKey];
    final canEdit = widget.screenState == HobbiesDiaryScreenState.ready &&
        widget.onSaveEntry != null;
    final bool isAuthorized =
        widget.screenState != HobbiesDiaryScreenState.accessDenied;

    return AndrilHobbiesScaffold(
      title: 'Hobbies Diary',
      body: HobbiesAnimatedStateSwitcher(
        isAuthorized: isAuthorized,
        child: switch (widget.screenState) {
          HobbiesDiaryScreenState.loading => const Center(
              key: ValueKey<String>('diary_loading'),
              child: CircularProgressIndicator(color: HobbiesColors.primary),
            ),
          HobbiesDiaryScreenState.accessDenied => const HobbiesStatusNoticeCard(
              key: ValueKey<String>('diary_denied'),
              icon: Icons.lock_outline_rounded,
              iconColor: HobbiesTheme.errorColor,
              title: 'Diary Access Denied',
              message: 'Private Diary access denied for this account.',
            ),
          HobbiesDiaryScreenState.error => HobbiesStatusNoticeCard(
              key: const ValueKey<String>('diary_error'),
              icon: Icons.error_outline_rounded,
              iconColor: HobbiesTheme.errorColor,
              title: 'Unable to Load Diary',
              message: widget.errorMessage ?? 'Unable to load diary entries.',
              actionLabel: widget.onRetry != null ? 'Retry' : null,
              onAction: widget.onRetry,
            ),
          _ => ListView(
              key: const ValueKey<String>('diary_content'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: <Widget>[
                if (widget.screenState == HobbiesDiaryScreenState.unavailable)
                  Container(
                    key: const Key('hobbies_diary_unavailable_banner'),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: const Text(
                      'Your private Diary is not syncing yet. Entries saved on this device will not appear on your other devices until syncing is available.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF78350F),
                      ),
                    ),
                  ),
                HobbiesSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          IconButton(
                            tooltip: 'Previous month',
                            onPressed: () {
                              setState(() {
                                _displayedMonth = DateTime(
                                  _displayedMonth.year,
                                  _displayedMonth.month - 1,
                                  1,
                                );
                              });
                            },
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Text(
                            '${_displayedMonth.year}-${_displayedMonth.month.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: HobbiesTheme.textDark,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            onPressed: () {
                              setState(() {
                                _displayedMonth = DateTime(
                                  _displayedMonth.year,
                                  _displayedMonth.month + 1,
                                  1,
                                );
                              });
                            },
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildCalendarTable(entriesMap),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                HobbiesSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Entry for $selectedKey (Strictly Private)',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: HobbiesTheme.textDark,
                              ),
                            ),
                          ),
                          if (canEdit)
                            FilledButton(
                              key: const Key('hobbies_diary_write_button'),
                              onPressed: () => _openEditor(selectedEntry),
                              child: Text(
                                selectedEntry == null ? 'Write Entry' : 'Edit',
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (selectedEntry == null)
                        const Text(
                          'No private Hobbies reflection logged for this date.',
                          style: TextStyle(color: HobbiesTheme.textSecondary),
                        )
                      else ...<Widget>[
                        Text(
                          selectedEntry.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: HobbiesTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          selectedEntry.content,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: HobbiesTheme.textDark,
                            height: 1.4,
                          ),
                        ),
                        if (selectedEntry.tags.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: selectedEntry.tags
                                .map((tag) => Chip(label: Text(tag)))
                                .toList(growable: false),
                          ),
                        ],
                        if (canEdit &&
                            widget.onDeleteEntry != null) ...<Widget>[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              key: const Key('hobbies_diary_delete_button'),
                              onPressed: () => _confirmDelete(selectedEntry),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: HobbiesTheme.errorColor,
                              ),
                              label: const Text(
                                'Delete Entry',
                                style:
                                    TextStyle(color: HobbiesTheme.errorColor),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
        },
      ),
    );
  }

  Widget _buildCalendarTable(Map<String, HobbiesDiaryEntry> entriesMap) {
    final int daysInMonth = DateUtils.getDaysInMonth(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    final int leadingEmpty = _displayedMonth.weekday - 1;
    final int totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

    final List<TableRow> rows = <TableRow>[
      TableRow(
        children: _weekdayHeaders
            .map(
              (day) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Center(
                  child: Text(
                    day,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            )
            .toList(growable: false),
      ),
    ];

    for (int offset = 0; offset < totalCells; offset += 7) {
      rows.add(
        TableRow(
          children: List<Widget>.generate(7, (col) {
            final int day = offset + col - leadingEmpty + 1;
            if (day < 1 || day > daysInMonth) {
              return const SizedBox(height: 44);
            }
            final DateTime date = DateTime(
              _displayedMonth.year,
              _displayedMonth.month,
              day,
            );
            final String key = HobbiesDiaryEntry.formatDateKey(date);
            final bool isSelected = _selectedDate.year == date.year &&
                _selectedDate.month == date.month &&
                _selectedDate.day == date.day;
            final bool hasEntry = entriesMap.containsKey(key);

            return Semantics(
              button: true,
              selected: isSelected,
              label: 'Day $day',
              child: InkWell(
                onTap: () => setState(() => _selectedDate = date),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? HobbiesColors.primary
                        : hasEntry
                            ? const Color(0xFFECFDF5)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color:
                              isSelected ? Colors.white : HobbiesTheme.textDark,
                        ),
                      ),
                      if (hasEntry)
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.only(top: 2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.white
                                : HobbiesColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      );
    }

    return Table(children: rows);
  }
}

class _DiaryEditorSheet extends StatefulWidget {
  const _DiaryEditorSheet({required this.dateKey, this.existing});

  final String dateKey;
  final HobbiesDiaryEntry? existing;

  @override
  State<_DiaryEditorSheet> createState() => _DiaryEditorSheetState();
}

class _DiaryEditorSheetState extends State<_DiaryEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existing?.title ?? '',
    );
    _contentController = TextEditingController(
      text: widget.existing?.content ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges =>
      _titleController.text.trim() != (widget.existing?.title ?? '') ||
      _contentController.text.trim() != (widget.existing?.content ?? '');

  Future<void> _handleCancel() async {
    if (!_hasUnsavedChanges) {
      Navigator.of(context).pop();
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard Unsaved Changes?'),
        content: const Text(
          'Your edits to this diary entry have not been saved.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep Editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _save() {
    if (_hasSubmitted) return;
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty || content.isEmpty) return;

    _hasSubmitted = true;
    final entry = HobbiesDiaryEntry(
      id: widget.existing?.id ?? 'diary_${widget.dateKey}',
      dateKey: widget.dateKey,
      title: title,
      content: content,
      updatedAt: DateTime.now(),
      tags: widget.existing?.tags ?? const <String>[],
    );
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Hobbies Diary — ${widget.dateKey}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('hobbies_diary_title_field'),
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Entry Title'),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('hobbies_diary_content_field'),
              controller: _contentController,
              maxLength: HobbiesDiaryPolicy.maxContentLength,
              maxLines: 4,
              decoration:
                  const InputDecoration(labelText: 'Private Reflection'),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: _handleCancel,
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: const Key('hobbies_diary_save_button'),
                    onPressed: _save,
                    child: const Text('Save Entry'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
