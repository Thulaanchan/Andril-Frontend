import 'package:flutter/material.dart';
import 'package:andril_mobile/app/themes/common/chat_theme.dart';
import '../../domain/entities/chat_models.dart';
import '../../domain/group_chat_models.dart';
import '../../domain/module_config.dart';
import '../widgets/andril_chat_background.dart';
import '../widgets/andril_profile_avatar.dart';
import '../widgets/chat_surface_widgets.dart';
import '../navigation/group_chat_navigation.dart';
import '../../../../social/moodtone/presentation/widgets/mood_tone_selector.dart';

/// Production remains unavailable; fixtures never establish production authority.
class GroupChatsScreen extends StatefulWidget {
  const GroupChatsScreen(
      {super.key,
      required this.moduleConfig,
      this.state = GroupChatSurfaceState.unavailable,
      this.previewMode = false,
      this.previewMembershipAuthorized = false,
      this.groups = const [],
      this.onRetry,
      this.onOpenGroup,
      this.bottomNavigationBar,
      this.showModuleNavigation = true,
      this.onDestinationSelected,
      this.onNotificationsTap});
  final AndrilModuleConfig moduleConfig;
  final GroupChatSurfaceState state;
  final bool previewMode, previewMembershipAuthorized;
  final List<GroupChatPreview> groups;
  final VoidCallback? onRetry;
  final ValueChanged<GroupChatPreview>? onOpenGroup;
  final Widget? bottomNavigationBar;

  /// Set false when the module owner already supplies its canonical shell.
  final bool showModuleNavigation;
  final ValueChanged<int>? onDestinationSelected;
  final VoidCallback? onNotificationsTap;
  @override
  State<GroupChatsScreen> createState() => _GroupChatsScreenState();
}

class _GroupChatsScreenState extends State<GroupChatsScreen> {
  final _search = TextEditingController();
  bool _unread = false;
  int _epoch = 0;
  @override
  void initState() {
    super.initState();
    _search.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant GroupChatsScreen old) {
    super.didUpdateWidget(old);
    if (old.moduleConfig.type != widget.moduleConfig.type ||
        old.previewMode != widget.previewMode ||
        old.previewMembershipAuthorized != widget.previewMembershipAuthorized ||
        old.state != widget.state ||
        old.groups != widget.groups) {
      _epoch++;
      _unread = false;
      _search.clear();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _authorized =>
      widget.previewMode &&
      widget.previewMembershipAuthorized &&
      widget.groups.every((g) =>
          g.belongsTo(GroupChatScope.forModule(widget.moduleConfig.type)));
  bool _currentEntry(int ticket) =>
      mounted &&
      ticket == _epoch &&
      (ModalRoute.of(context)?.isCurrent ?? true);
  void _open(GroupChatPreview group, int ticket) {
    if (!_currentEntry(ticket) ||
        !_authorized ||
        widget.state != GroupChatSurfaceState.content ||
        !widget.groups.contains(group)) return;
    if (widget.onOpenGroup != null) {
      widget.onOpenGroup!(group);
      return;
    }
    Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => GroupConversationScreen(
            moduleConfig: widget.moduleConfig,
            group: group,
            previewMode: true,
            previewMembershipAuthorized: true,
            state: GroupChatSurfaceState.content,
            messages: group.messages)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.moduleConfig.theme;
    final scope = GroupChatScope.forModule(widget.moduleConfig.type);
    final state = !widget.previewMode
        ? GroupChatSurfaceState.unavailable
        : widget.state == GroupChatSurfaceState.content && !_authorized
            ? GroupChatSurfaceState.accessDenied
            : widget.state;
    final ticket = _epoch;
    final query = _search.text.trim().toLowerCase();
    final groups = widget.groups
        .where((g) =>
            (!_unread || g.unreadCount > 0) &&
            (g.name.toLowerCase().contains(query) ||
                (g.messages.isNotEmpty &&
                    g.messages.last.text.toLowerCase().contains(query))))
        .toList();
    return Scaffold(
        key: const Key('group_chats_screen'),
        backgroundColor: theme.background,
        bottomNavigationBar: widget.bottomNavigationBar ??
            (widget.showModuleNavigation
                ? GroupChatNavigation(
                    module: widget.moduleConfig,
                    onSelected: (index) {
                      if (!_currentEntry(ticket)) return;
                      final handler = widget.onDestinationSelected;
                      if (handler != null) {
                        handler(index);
                      } else {
                        GroupChatNavigation.openExisting(
                            context, widget.moduleConfig.type, index);
                      }
                    })
                : null),
        body: NestedScrollView(
            headerSliverBuilder: (_, __) => [
                  SliverToBoxAdapter(
                      child: Container(
                          decoration: BoxDecoration(
                              borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(32)),
                              gradient: LinearGradient(colors: [
                                Color.lerp(theme.background, Colors.white, .6)!,
                                Color.lerp(
                                    theme.background, theme.primary, .08)!
                              ])),
                          child: SafeArea(
                              bottom: false,
                              child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 14, 20, 12),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(children: [
                                          const AndrilChatLogo(
                                              key: Key('group_andril_logo')),
                                          const Spacer(),
                                          if (Navigator.of(context).canPop())
                                            IconButton(
                                                tooltip: 'Back',
                                                icon: Icon(Icons.arrow_back,
                                                    color: theme.ink),
                                                onPressed: () =>
                                                    Navigator.of(context)
                                                        .pop()),
                                          IconButton(
                                              key: const Key(
                                                  'group_notifications_button'),
                                              tooltip: 'Notifications',
                                              style: IconButton.styleFrom(
                                                  backgroundColor:
                                                      Colors.transparent,
                                                  foregroundColor:
                                                      theme.primary,
                                                  minimumSize:
                                                      const Size(48, 48)),
                                              icon: const Icon(Icons
                                                  .notifications_none_rounded),
                                              onPressed: () {
                                                if (!_currentEntry(ticket))
                                                  return;
                                                final handler =
                                                    widget.onNotificationsTap;
                                                if (handler != null) {
                                                  handler();
                                                } else {
                                                  GroupChatNavigation
                                                      .notifications(
                                                          context,
                                                          widget.moduleConfig
                                                              .type);
                                                }
                                              }),
                                        ]),
                                        const SizedBox(height: 2),
                                        Text(
                                            switch (widget.moduleConfig.type) {
                                              AndrilModuleType.learning =>
                                                'Classroom',
                                              AndrilModuleType.hobbies =>
                                                'Club',
                                              AndrilModuleType.social => 'Zones'
                                            },
                                            key: const Key(
                                                'group_entry_heading'),
                                            style: TextStyle(
                                                fontSize: 30,
                                                height: 1.15,
                                                fontWeight: FontWeight.w800,
                                                color: theme.ink,
                                                letterSpacing: -.8)),
                                        const SizedBox(height: 4),
                                        Text(
                                            'Continue meaningful conversations.',
                                            style: TextStyle(
                                                fontSize: 13,
                                                height: 1.4,
                                                color: theme.ink
                                                    .withValues(alpha: .65))),
                                      ]))))),
                  SliverToBoxAdapter(
                      child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                          child: TextField(
                              key: const Key('group_search_input'),
                              controller: _search,
                              enabled: state == GroupChatSurfaceState.content,
                              decoration: InputDecoration(
                                  hintText: 'Search your conversations',
                                  filled: true,
                                  fillColor: Colors.white,
                                  prefixIcon: Icon(Icons.search_rounded,
                                      color: theme.primary),
                                  contentPadding: const EdgeInsets.symmetric(
                                      vertical: 14, horizontal: 16),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(24),
                                      borderSide:
                                          BorderSide(color: theme.border)),
                                  enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(24),
                                      borderSide:
                                          BorderSide(color: theme.border)))))),
                  SliverToBoxAdapter(
                      child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 8),
                          child: Wrap(spacing: 8, children: [
                            for (final unread in [false, true])
                              ChoiceChip(
                                  key: Key(unread
                                      ? 'group_filter_unread'
                                      : 'group_filter_all'),
                                  label: Text(unread ? 'Unread' : 'All'),
                                  selected: _unread == unread,
                                  showCheckmark: false,
                                  selectedColor: theme.primary,
                                  backgroundColor: Colors.white,
                                  side: BorderSide.none,
                                  shape: const StadiumBorder(),
                                  labelStyle: TextStyle(
                                      color: _unread == unread
                                          ? Colors.white
                                          : theme.ink,
                                      fontWeight: FontWeight.w600),
                                  onSelected: state ==
                                          GroupChatSurfaceState.content
                                      ? (_) => setState(() => _unread = unread)
                                      : null),
                          ]))),
                ],
            body: state != GroupChatSurfaceState.content
                ? _groupStatus(state, widget.onRetry, list: true)
                : groups.isEmpty
                    ? _GroupChatStatus(
                        key: const Key('group_chat_empty'),
                        icon: Icons.forum_outlined,
                        title: query.isNotEmpty
                            ? 'No conversations found'
                            : _unread
                                ? 'No unread conversations'
                                : 'No group chats yet',
                        message:
                            'Authorized group conversations will appear here.')
                    : ListView.separated(
                        key: const Key('group_chat_list'),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        itemCount: groups.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _GroupChatListTile(
                            group: groups[i],
                            theme: theme,
                            scope: scope,
                            onTap: () => _open(groups[i], ticket)))));
  }
}

class GroupConversationScreen extends StatefulWidget {
  const GroupConversationScreen(
      {super.key,
      required this.moduleConfig,
      this.group,
      this.state = GroupChatSurfaceState.unavailable,
      this.previewMode = false,
      this.previewMembershipAuthorized = false,
      this.previewSocialMoodToneEligible = false,
      this.messages = const [],
      this.onRetry});
  final AndrilModuleConfig moduleConfig;
  final GroupChatPreview? group;
  final GroupChatSurfaceState state;
  final bool previewMode,
      previewMembershipAuthorized,
      previewSocialMoodToneEligible;
  final List<GroupChatMessagePreview> messages;

  final VoidCallback? onRetry;
  @override
  State<GroupConversationScreen> createState() =>
      _GroupConversationScreenState();
}

class _GroupConversationScreenState extends State<GroupConversationScreen> {
  final _composer = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  late List<GroupChatMessagePreview> _messages;
  bool _emojiOpen = false, _attachmentsOpen = false;
  MoodTone? _selectedTone;
  int _epoch = 0;
  final _modals = <ModalRoute<dynamic>>{};
  @override
  void initState() {
    super.initState();
    _messages = List.of(widget.messages.isEmpty
        ? (widget.group?.messages ?? [])
        : widget.messages);
    _composer.addListener(_typing);
  }

  void _typing() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant GroupConversationScreen old) {
    super.didUpdateWidget(old);
    final changed = old.group?.id != widget.group?.id ||
        old.moduleConfig.type != widget.moduleConfig.type;
    final accessChanged = old.previewMode != widget.previewMode ||
        old.previewMembershipAuthorized != widget.previewMembershipAuthorized ||
        old.previewSocialMoodToneEligible !=
            widget.previewSocialMoodToneEligible ||
        old.state != widget.state;
    if (changed || accessChanged || old.group != widget.group) {
      _epoch++;
      _closeModals();
      _composer.clear();
      _selectedTone = null;
      _emojiOpen = false;
      _attachmentsOpen = false;
      _focus.unfocus();
      _messages = changed &&
              !accessChanged &&
              widget.previewMode &&
              widget.previewMembershipAuthorized
          ? List.of(widget.messages.where((m) =>
              m.moduleType == widget.moduleConfig.type &&
              m.groupId == widget.group?.id))
          : [];
    }
  }

  void _closeModals() {
    final routes = List.of(_modals);
    _modals.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final route in routes.reversed) {
        if (route.isActive) route.navigator?.removeRoute(route);
      }
    });
  }

  @override
  void dispose() {
    _epoch++;
    _closeModals();
    _composer.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  GroupChatSurfaceState get _visibleState {
    if (!widget.previewMode) return GroupChatSurfaceState.unavailable;
    if (widget.state != GroupChatSurfaceState.content) return widget.state;
    final group = widget.group;
    if (!widget.previewMembershipAuthorized ||
        group == null ||
        !group.belongsTo(GroupChatScope.forModule(widget.moduleConfig.type)))
      return GroupChatSurfaceState.accessDenied;
    return _messages.every((m) =>
            m.moduleType == widget.moduleConfig.type &&
            m.groupId == group.id &&
            (m.moodTone == null ||
                (widget.moduleConfig.type == AndrilModuleType.social &&
                    widget.previewSocialMoodToneEligible)))
        ? GroupChatSurfaceState.content
        : GroupChatSurfaceState.accessDenied;
  }

  bool _current(int ticket) =>
      mounted &&
      ticket == _epoch &&
      _visibleState == GroupChatSurfaceState.content;
  bool get _moodEligible =>
      widget.moduleConfig.type == AndrilModuleType.social &&
      widget.previewSocialMoodToneEligible;
  void _append(String text, {String? attachmentLabel}) {
    if (!_current(_epoch) || text.trim().isEmpty) return;
    setState(() {
      _messages.add(GroupChatMessagePreview(
          id: 'preview-${_messages.length + 1}',
          groupId: widget.group!.id,
          moduleType: widget.moduleConfig.type,
          senderName: 'You',
          text: text.trim(),
          createdAt: DateTime.now().toUtc(),
          isOwnMessage: true,
          attachmentLabel: attachmentLabel,
          moodTone: _moodEligible && _selectedTone != null
              ? '${_selectedTone!.emoji} ${_selectedTone!.label}'
              : null));
      _selectedTone = null;
      _emojiOpen = false;
      _attachmentsOpen = false;
      _composer.clear();
    });
    _focus.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients)
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
    });
  }

  Widget _scoped(BuildContext modal, int ticket, Widget child) {
    final route = ModalRoute.of(modal);
    if (route != null) _modals.add(route);
    return _current(ticket) ? child : const SizedBox.shrink();
  }

  Future<void> _dialog(Widget Function(BuildContext, int) builder) async {
    final ticket = _epoch;
    if (!_current(ticket)) return;
    await showDialog<void>(
        context: context,
        builder: (ctx) => _scoped(ctx, ticket, builder(ctx, ticket)));
    _modals.removeWhere((r) => !r.isActive);
  }

  @override
  Widget build(BuildContext context) {
    final state = _visibleState;
    final content = state == GroupChatSurfaceState.content;
    final group = content ? widget.group : null;
    final theme = widget.moduleConfig.theme;
    final ticket = _epoch;
    return Scaffold(
        key: const Key('group_conversation_screen'),
        resizeToAvoidBottomInset: true,
        backgroundColor: theme.background,
        appBar: AppBar(
            backgroundColor: theme.background,
            foregroundColor: theme.ink,
            scrolledUnderElevation: 0,
            toolbarHeight: 75,
            flexibleSpace: DecoratedBox(
                decoration: BoxDecoration(
                    gradient:
                        ChatSurfaceStyle.header(widget.moduleConfig.type))),
            leading: IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.maybePop(context)),
            titleSpacing: 0,
            title: group == null
                ? const Text('Group chat')
                : InkWell(
                    key: const Key('group_chat_info_button'),
                    onTap: _showGroupInformation,
                    child: Row(children: [
                      _GroupAvatar(group: group, theme: theme, size: 40),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(group.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: theme.ink)),
                            Text('${group.participantCount} participants',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: theme.ink.withValues(alpha: .6))),
                          ]))
                    ])),
            actions: [
              if (group != null)
                IconButton(
                    key: const Key('group_chat_options_button'),
                    tooltip: 'More options',
                    icon: const Icon(Icons.more_vert),
                    onPressed: _showOptions)
            ]),
        body: Stack(children: [
          Positioned.fill(
              child:
                  AndrilChatBackground(moduleType: widget.moduleConfig.type)),
          if (!content)
            _groupStatus(state, widget.onRetry)
          else
            Column(children: [
              Expanded(
                  child: Stack(children: [
                if (_messages.isEmpty)
                  const _GroupChatStatus(
                      key: Key('group_conversation_empty'),
                      icon: Icons.forum_outlined,
                      title: 'Start the conversation',
                      message: 'No messages are available in this preview.')
                else
                  ListView.builder(
                      key: const Key('group_message_list'),
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: _messages.length,
                      itemBuilder: (_, i) => _GroupMessageBubble(
                          message: _messages[i],
                          group: group!,
                          theme: theme,
                          startsGroup: !_sameMessageGroup(
                              i > 0 ? _messages[i - 1] : null, _messages[i]),
                          endsGroup: !_sameMessageGroup(_messages[i],
                              i + 1 < _messages.length ? _messages[i + 1] : null))),
                if (_attachmentsOpen)
                  Positioned(
                      bottom: 8,
                      right: 48,
                      child: ChatAttachmentSurface(
                          group: true,
                          theme: theme,
                          onImage: () {
                            if (!_current(ticket)) return;
                            _append('Local image preview',
                                attachmentLabel: 'Image — not uploaded');
                            _notice('Nothing was uploaded.');
                          },
                          onFile: () {
                            if (!_current(ticket)) return;
                            _append('Local file preview',
                                attachmentLabel: 'File — not uploaded');
                            _notice('Nothing was uploaded.');
                          })),
                if (_emojiOpen)
                  Positioned(
                      bottom: 8,
                      left: 70,
                      right: 45,
                      child: ChatEmojiSurface(
                          group: true,
                          onSelected: (emoji) {
                            if (!_current(ticket)) return;
                            _composer.text += emoji;
                            setState(() => _emojiOpen = false);
                            _focus.requestFocus();
                          })),
              ])),
              ChatComposerSurface(
                  group: true,
                  module: widget.moduleConfig,
                  controller: _composer,
                  focusNode: _focus,
                  onSend: () {
                    if (_current(ticket)) _append(_composer.text);
                  },
                  onEmoji: () {
                    if (!_current(ticket)) return;
                    setState(() {
                      _emojiOpen = !_emojiOpen;
                      _attachmentsOpen = false;
                    });
                  },
                  onAttachment: () {
                    if (!_current(ticket)) return;
                    setState(() {
                      _attachmentsOpen = !_attachmentsOpen;
                      _emojiOpen = false;
                    });
                  },
                  moodSelector:
                      _moodEligible && _composer.text.trim().isNotEmpty
                          ? MoodToneSelector(
                              selected: _selectedTone,
                              onSelected: (tone) {
                                if (!_current(ticket)) return;
                                setState(() => _selectedTone = tone);
                                _focus.requestFocus();
                              })
                          : null),
            ]),
        ]));
  }

  void _showGroupInformation() {
    if (!_current(_epoch)) return;
    _focus.unfocus();
    final group = widget.group!;
    final ticket = _epoch;
    showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (ctx) => _scoped(
                ctx,
                ticket,
                _GroupInformationSheet(
                    group: group,
                    scope: GroupChatScope.forModule(widget.moduleConfig.type))))
        .whenComplete(() => _modals.removeWhere((r) => !r.isActive));
  }

  void _showOptions() {
    if (!_current(_epoch)) return;
    _dialog((ctx, ticket) => SimpleDialog(
            key: const Key('group_options'),
            title: const Text('Group options'),
            children: [
              SimpleDialogOption(
                  onPressed: () {
                    if (!_current(ticket)) return;
                    Navigator.pop(ctx);
                    _showGroupInformation();
                  },
                  child: const Text('Group information')),
              SimpleDialogOption(
                  onPressed: () {
                    if (!_current(ticket)) return;
                    Navigator.pop(ctx);
                    _notice(
                        'Group reporting is unavailable. No report was submitted.');
                  },
                  child: const Text('Report unavailable')),
            ]));
  }

  void _notice(String message) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  }
}

Widget _groupStatus(GroupChatSurfaceState state, VoidCallback? retry,
        {bool list = false}) =>
    switch (state) {
      GroupChatSurfaceState.loading => const _GroupChatLoading(),
      GroupChatSurfaceState.empty => _GroupChatStatus(
          key: Key(list ? 'group_chat_empty' : 'group_conversation_empty'),
          icon: Icons.forum_outlined,
          title: list ? 'No group chats yet' : 'No messages yet',
          message: 'Authorized group conversations will appear here.'),
      GroupChatSurfaceState.unavailable => _GroupChatStatus(
          key: Key(list
              ? 'group_chat_unavailable'
              : 'group_conversation_unavailable'),
          icon: Icons.cloud_off_outlined,
          title: 'Group chat unavailable',
          message: 'Group communication is not available for this module yet.',
          onRetry: retry),
      GroupChatSurfaceState.accessDenied => _GroupChatStatus(
          key: Key(
              list ? 'group_chat_access_denied' : 'group_conversation_denied'),
          icon: Icons.lock_outline,
          title: list ? 'Group chats unavailable' : 'Access denied',
          message: 'This group conversation is not available to this profile.'),
      GroupChatSurfaceState.error => _GroupChatStatus(
          key: Key(list ? 'group_chat_error' : 'group_conversation_error'),
          icon: Icons.error_outline,
          title:
              list ? 'Could not load group chats' : 'Could not load messages',
          message: 'Try again when the group chat service is available.',
          onRetry: retry),
      GroupChatSurfaceState.content => const SizedBox.shrink(),
    };

class _GroupChatListTile extends StatelessWidget {
  const _GroupChatListTile(
      {required this.group,
      required this.theme,
      required this.scope,
      required this.onTap});
  final GroupChatPreview group;
  final AndrilChatTheme theme;
  final GroupChatScope scope;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          key: Key('group_chat_tile_${group.id}'),
          onTap: onTap,
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(children: [
                _GroupAvatar(group: group, theme: theme, size: 54),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Row(children: [
                        Expanded(
                            flex: 3,
                            child: Text(group.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: theme.ink))),
                        if (group.messages.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Flexible(
                              child: Text(
                                  TimeOfDay.fromDateTime(group
                                          .messages.last.createdAt
                                          .toLocal())
                                      .format(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: theme.ink.withValues(alpha: .5))))
                        ]
                      ]),
                      const SizedBox(height: 4),
                      Text(
                          group.messages.isEmpty
                              ? 'No messages yet'
                              : group.messages.last.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              color: theme.ink.withValues(alpha: .65))),
                      const SizedBox(height: 4),
                      Row(children: [
                        Expanded(
                            child: Text(
                                '${scope.label} · ${group.participantCount} participants',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 11,
                                    color: theme.ink.withValues(alpha: .6)))),
                        if (group.unreadCount > 0)
                          Container(
                              key: Key('group_unread_${group.id}'),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                  color: theme.primary,
                                  borderRadius: BorderRadius.circular(10)),
                              child: Text('${group.unreadCount}',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11)))
                      ])
                    ]))
              ]))));
}

bool _sameMessageGroup(
    GroupChatMessagePreview? first, GroupChatMessagePreview? second) {
  if (first == null || second == null) return false;
  final gap = second.createdAt.difference(first.createdAt).inMinutes;
  return first.senderName == second.senderName &&
      first.isOwnMessage == second.isOwnMessage &&
      gap >= 0 &&
      gap <= 5;
}

class _GroupMessageBubble extends StatelessWidget {
  const _GroupMessageBubble(
      {required this.message,
      required this.group,
      required this.theme,
      required this.startsGroup,
      required this.endsGroup});
  final GroupChatMessagePreview message;
  final GroupChatPreview group;
  final AndrilChatTheme theme;
  final bool startsGroup;
  final bool endsGroup;
  @override
  Widget build(BuildContext context) {
    final own = message.isOwnMessage;
    final people = group.participants
        .where((p) => p.displayName == message.senderName)
        .toList();
    return Padding(
        padding: EdgeInsets.only(
            top: startsGroup ? 10 : 2, bottom: endsGroup ? 5 : 2),
        child: Row(
            mainAxisAlignment:
                own ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!own) ...[
                _ParticipantAvatar(
                    person: people.length == 1
                        ? people.single
                        : GroupChatParticipantPreview(
                            groupId: group.id,
                            moduleType: group.moduleType,
                            displayName: message.senderName),
                    size: 30),
                const SizedBox(width: 7)
              ],
              Flexible(
                  child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .8),
                      child: Container(
                          key: Key('group_message_${message.id}'),
                          decoration:
                              ChatSurfaceStyle.bubble(group.moduleType, own),
                          padding: const EdgeInsets.fromLTRB(14, 11, 14, 8),
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!own && startsGroup)
                                  Text(message.senderName,
                                      style: TextStyle(
                                          color: theme.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700)),
                                if (message.attachmentLabel != null)
                                  Text(message.attachmentLabel!,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: own
                                              ? Colors.white70
                                              : theme.ink)),
                                Text(message.text,
                                    style: ChatSurfaceStyle.messageText(
                                        theme, own)),
                                if (message.moodTone != null &&
                                    group.moduleType == AndrilModuleType.social)
                                  Text(message.moodTone!,
                                      key: Key(
                                          'group_message_mood_${message.id}'),
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: own
                                              ? Colors.white70
                                              : theme.primary)),
                                if (endsGroup) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    TimeOfDay.fromDateTime(
                                            message.createdAt.toLocal())
                                        .format(context),
                                    style: ChatSurfaceStyle.timestamp(own)),
                                ],
                              ])))),
            ]));
  }
}

class _ParticipantAvatar extends StatelessWidget {
  const _ParticipantAvatar({required this.person, this.size = 40});
  final GroupChatParticipantPreview person;
  final double size;
  @override
  Widget build(BuildContext context) => AndrilProfileAvatar(
      avatarAsset: person.avatarAsset ?? '',
      moduleType: person.moduleType,
      size: size,
      fillFrame: true,
      fallbackInitial: person.displayName.isEmpty
          ? '?'
          : person.displayName.characters.first);
}

class _GroupAvatar extends StatelessWidget {
  const _GroupAvatar(
      {required this.group, required this.theme, this.size = 56});
  final GroupChatPreview group;
  final AndrilChatTheme theme;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.primary.withValues(alpha: .08),
          border: Border.all(color: theme.border)),
      clipBehavior: Clip.antiAlias,
      child: group.imageAsset != null
          ? Image.asset(group.imageAsset!,
              fit: BoxFit.cover, errorBuilder: (_, __, ___) => _icon())
          : _icon());
  Widget _icon() => group.groupKind == AndrilGroupKind.zone
      ? Padding(
          padding: EdgeInsets.all(size * .22),
          child: CustomPaint(painter: _ButterflyPainter(theme.primary)))
      : Icon(
          group.groupKind == AndrilGroupKind.classroom
              ? Icons.smart_toy_outlined
              : Icons.photo_camera_outlined,
          color: theme.primary,
          size: size * .52);
}

class _ButterflyPainter extends CustomPainter {
  const _ButterflyPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 32, size.height / 32);
    final paint = Paint()..color = color;
    final wing = Path()
      ..moveTo(15, 15)
      ..cubicTo(-2, -7, -6, 19, 12, 19)
      ..cubicTo(-1, 19, 6, 36, 15, 20)
      ..close();
    canvas.drawPath(wing, paint);
    canvas.translate(32, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(wing, paint);
    canvas.restore();
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(size.width * .46, size.height * .25, size.width * .08,
                size.height * .5),
            Radius.circular(size.width * .04)),
        paint);
  }

  @override
  bool shouldRepaint(covariant _ButterflyPainter old) => old.color != color;
}

class _GroupInformationSheet extends StatelessWidget {
  const _GroupInformationSheet({required this.group, required this.scope});
  final GroupChatPreview group;
  final GroupChatScope scope;
  @override
  Widget build(BuildContext context) {
    final theme = AndrilModuleConfig.forType(group.moduleType).theme;
    return SafeArea(
        child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                      child:
                          _GroupAvatar(group: group, theme: theme, size: 76)),
                  const SizedBox(height: 12),
                  Text(group.name,
                      key: const Key('group_info_name'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: theme.ink)),
                  Text(
                      '${scope.label} · ${group.participantCount} participants',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 18),
                  Text('Participants',
                      style: Theme.of(context).textTheme.titleMedium),
                  for (final person in group.participants)
                    ListTile(
                        key: Key('group_participant_${person.displayName}'),
                        leading: _ParticipantAvatar(person: person),
                        title: Text(person.displayName)),
                ])));
  }
}

class _GroupChatLoading extends StatelessWidget {
  const _GroupChatLoading();

  @override
  Widget build(BuildContext context) => Center(
        key: const Key('group_chat_loading'),
        child: Semantics(
          label: 'Loading group chat',
          child: const CircularProgressIndicator(),
        ),
      );
}

class _GroupChatStatus extends StatelessWidget {
  const _GroupChatStatus({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon,
                  size: 42, color: Theme.of(context).colorScheme.outline),
              const SizedBox(height: 10),
              Text(title, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('group_chat_retry'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      );
}
