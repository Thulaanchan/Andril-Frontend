import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import '../lifecycle/module_chat_lifecycle.dart';
import 'package:andril_mobile/app/themes/common/chat_theme.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/andril_chat_screen.dart';
import 'package:andril_mobile/features/common/chat/presentation/widgets/andril_profile_avatar.dart';
import '../../../notifications/domain/notification_request_context.dart';
import '../../../notifications/presentation/screens/notifications_unavailable_screen.dart';

/// Represents a conversation item inside the module-scoped Chats List.
class ConversationItem {
  final String id;
  final AndrilModuleProfile partner;
  final String lastMessage;
  final String lastMessageTime;
  final int unreadCount;
  final bool isBlocked;

  const ConversationItem({
    required this.id,
    required this.partner,
    required this.lastMessage,
    required this.lastMessageTime,
    this.unreadCount = 0,
    this.isBlocked = false,
  });

  ConversationItem copyWith({
    String? lastMessage,
    String? lastMessageTime,
    int? unreadCount,
    bool? isBlocked,
  }) {
    return ConversationItem(
      id: id,
      partner: partner,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }
}

/// Presentation inputs for the isolated preview, never backend permission states.
enum ChatListPreviewStatus {
  loading,
  empty,
  content,
  unavailable,
  retryableError
}

/// Optional input around the existing M4 preview harness. Absence preserves its
/// seeded demo. No I/O, authenticated identity selection or server authorization.
/// Non-content states retain no supplied rows; content is a single-module snapshot.
class ChatListPreviewScope extends InheritedWidget {
  final AndrilModuleType moduleType;
  final ChatListPreviewStatus status;
  final List<ConversationItem> conversations;
  final VoidCallback? onRetry;
  final ValueChanged<ConversationItem>? onOpenConversation;

  ChatListPreviewScope({
    super.key,
    required this.moduleType,
    required this.status,
    List<ConversationItem> conversations = const [],
    this.onRetry,
    this.onOpenConversation,
    required super.child,
  }) : conversations = status == ChatListPreviewStatus.content
            ? List.unmodifiable(conversations)
            : const [] {
    if (this
        .conversations
        .any((item) => item.partner.moduleType != moduleType)) {
      throw ArgumentError('Preview conversations must match their module.');
    }
  }

  static ChatListPreviewScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ChatListPreviewScope>();

  @override
  bool updateShouldNotify(ChatListPreviewScope oldWidget) =>
      moduleType != oldWidget.moduleType ||
      status != oldWidget.status ||
      !listEquals(conversations, oldWidget.conversations) ||
      onRetry != oldWidget.onRetry ||
      onOpenConversation != oldWidget.onOpenConversation;
}

/// Reusable, module-scoped All Chats screen.
///
/// Strictly enforces module isolation:
/// - Never shows Learning, Hobbies, and Social conversations together.
/// - Never includes a cross-module switcher.
/// - Displays module-specific header, gradient, theme, and profile assets.
class AndrilChatsListScreen extends StatefulWidget {
  final AndrilModuleConfig moduleConfig;
  final ValueChanged<ConversationItem>? onOpenConversation;
  final VoidCallback? onBackPressed;
  final VoidCallback? onNotificationsTap;
  final Widget? bottomNavigationBar;
  final bool showPreviewBadge;
  final bool previewNotificationIndicator;

  const AndrilChatsListScreen({
    super.key,
    required this.moduleConfig,
    this.onOpenConversation,
    this.onBackPressed,
    this.onNotificationsTap,
    this.bottomNavigationBar,
    this.showPreviewBadge = true,
    this.previewNotificationIndicator = false,
  });

  @override
  State<AndrilChatsListScreen> createState() => _AndrilChatsListScreenState();
}

class _AndrilChatsListScreenState extends State<AndrilChatsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  ChatListPreviewScope? _preview;
  ModuleChatLifecycle? _lifecycle;
  Object? _lifecycleBoundary;

  ChatListPreviewStatus get _status {
    if (_lifecycle != null &&
        (!_lifecycle!.isActive ||
            _lifecycle!.moduleType != widget.moduleConfig.type)) {
      return ChatListPreviewStatus.unavailable;
    }
    final preview = _preview;
    if (preview == null) return ChatListPreviewStatus.content;
    // Never substitute seeds when a retained input belongs to another module.
    if (preview.moduleType != widget.moduleConfig.type) {
      return ChatListPreviewStatus.unavailable;
    }
    return preview.status;
  }

  List<ConversationItem> get _conversations =>
      _status == ChatListPreviewStatus.content
          ? (_preview?.conversations ??
                  _seedModuleConversations(widget.moduleConfig.type))
              .where((item) => _lifecycle?.canOpen(item.id) ?? true)
              .toList()
          : const [];
  String _searchQuery = '';
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ChatListPreviewScope.maybeOf(context);
    _lifecycle = ModuleChatScope.maybeOf(context);
    final boundary = (_lifecycle, _lifecycle?.generation);
    if (_lifecycleBoundary != boundary) _resetSearch();
    _lifecycleBoundary = boundary;
    if (_preview?.moduleType != next?.moduleType ||
        _preview?.status != next?.status) {
      _resetSearch();
    }
    _preview = next;
  }

  @override
  void didUpdateWidget(covariant AndrilChatsListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.moduleConfig.type != widget.moduleConfig.type) _resetSearch();
  }

  void _resetSearch() {
    // Lifecycle callbacks already schedule a build; avoid listener-driven setState.
    _searchQuery = '';
    _unreadOnly = false;
    _searchController.removeListener(_onSearchChanged);
    _searchController.clear();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  /// Initial mock conversations scoped to the selected presentation module only.
  List<ConversationItem> _seedModuleConversations(AndrilModuleType type) {
    switch (type) {
      case AndrilModuleType.learning:
        return [
          const ConversationItem(
            id: 'lrn_maya',
            partner: AndrilModuleProfile(
              name: 'Maya',
              status: 'Online',
              avatarAsset: 'assets/profile/maya_avatar.webp',
              moduleType: AndrilModuleType.learning,
            ),
            lastMessage: "I'll share my study checklist with you too! 📝",
            lastMessageTime: '05:24 PM',
            unreadCount: 0,
          ),
        ];

      case AndrilModuleType.hobbies:
        return [
          const ConversationItem(
            id: 'hob_nila',
            partner: AndrilModuleProfile(
              name: 'Nila',
              status: 'Online',
              avatarAsset: 'assets/profile/nila_avatar.png',
              moduleType: AndrilModuleType.hobbies,
            ),
            lastMessage:
                'We can also bring my camera and do some photography there! 📸',
            lastMessageTime: '05:24 PM',
            unreadCount: 0,
          ),
        ];

      case AndrilModuleType.social:
        return [
          const ConversationItem(
            id: 'soc_ava',
            partner: AndrilModuleProfile(
              name: 'Ava',
              status: 'Online',
              avatarAsset: 'assets/profile/ava_avatar.webp',
              moduleType: AndrilModuleType.social,
            ),
            lastMessage: 'See you at the coffee shop tomorrow! ☕',
            lastMessageTime: 'Yesterday',
            unreadCount: 0,
          ),
          const ConversationItem(
            id: 'soc_aira',
            partner: AndrilModuleProfile(
              name: 'Aira',
              status: 'Online',
              avatarAsset: 'assets/profile/aira_avatar.png',
              moduleType: AndrilModuleType.social,
            ),
            lastMessage: 'What about you?',
            lastMessageTime: '05:24 PM',
            unreadCount: 0,
          ),
        ];
    }
  }

  List<ConversationItem> get _filteredConversations {
    return _conversations.where((item) {
      final nameMatches =
          item.partner.name.toLowerCase().contains(_searchQuery);
      final msgMatches = item.lastMessage.toLowerCase().contains(_searchQuery);
      return (!_unreadOnly || item.unreadCount > 0) &&
          (nameMatches || msgMatches);
    }).toList();
  }

  void _openChat(ConversationItem item) {
    if (!mounted || !(_lifecycle?.canOpen(item.id) ?? true)) return;
    // Reject callbacks captured before context/data replacement. Not authorization.
    if (_status != ChatListPreviewStatus.content ||
        item.partner.moduleType != widget.moduleConfig.type ||
        !_filteredConversations.contains(item)) return;
    if (widget.onOpenConversation != null) {
      widget.onOpenConversation!(item);
      return;
    }
    final previewCallback = _preview?.onOpenConversation;
    if (previewCallback != null) {
      previewCallback(item);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AndrilChatScreen(
          moduleConfig: widget.moduleConfig,
          partner: item.partner,
          conversationId: item.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.moduleConfig.theme;
    return Scaffold(
      backgroundColor: theme.background,
      bottomNavigationBar: widget.bottomNavigationBar,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverToBoxAdapter(child: _buildHeader(theme)),
          SliverToBoxAdapter(child: _buildSearchBar(theme)),
          SliverToBoxAdapter(child: _buildFilters(theme)),
        ],
        body: _buildPresentation(theme),
      ),
    );
  }

  String get _moduleLabel => widget.moduleConfig.type == AndrilModuleType.social
      ? 'Dating'
      : widget.moduleConfig.name;

  void _openNotifications() {
    if (!mounted ||
        (_lifecycle != null &&
            (!_lifecycle!.isActive ||
                _lifecycle!.moduleType != widget.moduleConfig.type))) return;
    if (widget.onNotificationsTap != null) {
      widget.onNotificationsTap!();
    } else {
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => NotificationsUnavailableScreen(
              module:
                  NotificationModule.values[widget.moduleConfig.type.index])));
    }
  }

  Widget _buildHeader(AndrilChatTheme theme) => Container(
        decoration: BoxDecoration(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(32)),
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(theme.background, Colors.white, .6)!,
                Color.lerp(theme.background, theme.primary, .08)!
              ]),
        ),
        child: SafeArea(
            bottom: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        ColorFiltered(
                            // Remove white backing while preserving the black logo.
                            colorFilter: const ColorFilter.matrix([
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              0,
                              -.2126,
                              -.7152,
                              -.0722,
                              1,
                              0,
                            ]),
                            child: Image.asset(
                                'assets/branding/andril_black_logo.png',
                                width: 106,
                                height: 36,
                                fit: BoxFit.contain,
                                semanticLabel: 'Andril')),
                        const Spacer(),
                        if (widget.onBackPressed != null ||
                            Navigator.of(context).canPop())
                          IconButton(
                              key: const Key('chats_list_back_button'),
                              tooltip: 'Back',
                              onPressed: widget.onBackPressed ??
                                  () => Navigator.of(context).pop(),
                              icon: Icon(Icons.arrow_back, color: theme.ink)),
                        Stack(children: [
                          IconButton(
                              key: const Key('chat_notifications_button'),
                              tooltip: 'Notifications',
                              onPressed: _openNotifications,
                              style: IconButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: theme.primary,
                                  minimumSize: const Size(48, 48)),
                              icon:
                                  const Icon(Icons.notifications_none_rounded)),
                          if (widget.showPreviewBadge &&
                              widget.previewNotificationIndicator &&
                              _status == ChatListPreviewStatus.content)
                            Positioned(
                                top: 10,
                                right: 10,
                                child: Semantics(
                                    label: 'Unread notification preview',
                                    child: Container(
                                        key: const Key(
                                            'chat_notification_indicator'),
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                            color: theme.primary,
                                            shape: BoxShape.circle)))),
                        ]),
                      ]),
                      const SizedBox(height: 2),
                      Semantics(
                          header: true,
                          label: '$_moduleLabel Chats',
                          excludeSemantics: true,
                          child: Text('Chats',
                              key: const Key('chats_list_heading'),
                              style: TextStyle(
                                  fontSize: 30,
                                  height: 1.15,
                                  fontWeight: FontWeight.w800,
                                  color: theme.ink,
                                  letterSpacing: -.8))),
                      const SizedBox(height: 4),
                      Text('Continue meaningful conversations.',
                          style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: theme.ink.withValues(alpha: .65))),
                    ]))),
      );

  Widget _buildSearchBar(AndrilChatTheme theme) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
        child: TextField(
          key: const Key('conversation_search_input'),
          controller: _searchController,
          cursorColor: theme.primary,
          enabled: _status == ChatListPreviewStatus.content &&
              _conversations.isNotEmpty,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => FocusScope.of(context).unfocus(),
          style: TextStyle(fontSize: 14, color: theme.ink),
          decoration: InputDecoration(
              hintText: 'Search your conversations',
              filled: true,
              fillColor: Colors.white,
              hintStyle: TextStyle(
                  color: theme.ink.withValues(alpha: .5), fontSize: 13),
              prefixIcon: Icon(Icons.search_rounded, color: theme.primary),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: theme.border)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: theme.border)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: theme.primary)),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      key: const Key('clear_search_button'),
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close),
                      onPressed: _searchController.clear)),
        ),
      );

  Widget _buildFilters(AndrilChatTheme theme) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Wrap(children: [
        for (final unread in [false, true])
          Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: Key(unread ? 'chat_filter_unread' : 'chat_filter_all'),
                label: Text(unread ? 'Unread' : 'All'),
                selected: _unreadOnly == unread,
                showCheckmark: false,
                selectedColor: theme.primary,
                backgroundColor: Colors.white,
                side: BorderSide.none,
                labelStyle: TextStyle(
                    color: _unreadOnly == unread ? Colors.white : theme.ink,
                    fontWeight: FontWeight.w600),
                shape: const StadiumBorder(),
                onSelected: _status == ChatListPreviewStatus.content
                    ? (_) => setState(() => _unreadOnly = unread)
                    : null,
              )),
      ]));

  Widget _buildPresentation(AndrilChatTheme theme) {
    switch (_status) {
      case ChatListPreviewStatus.loading:
        return Center(
            child: Semantics(
                liveRegion: true,
                child: CircularProgressIndicator(
                    key: const Key('chats_list_loading'),
                    semanticsLabel: 'Loading mock conversations',
                    color: theme.primary)));
      case ChatListPreviewStatus.empty:
      case ChatListPreviewStatus.content:
        return _buildListContent(theme);
      case ChatListPreviewStatus.unavailable:
        return _buildNotice(theme,
            key: const Key('chats_list_unavailable'),
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Chat preview unavailable',
            description: 'Conversations are unavailable in this preview.');
      case ChatListPreviewStatus.retryableError:
        final captured = _preview;
        return _buildNotice(theme,
            key: const Key('chats_list_error'),
            icon: Icons.refresh_rounded,
            title: 'Unable to load chat preview',
            description: 'Try the preview again when you are ready.',
            onRetry: captured?.onRetry == null
                ? null
                : () {
                    if (mounted &&
                        identical(captured, _preview) &&
                        _status == ChatListPreviewStatus.retryableError) {
                      captured!.onRetry!();
                    }
                  });
    }
  }

  Widget _buildNotice(
    AndrilChatTheme theme, {
    required Key key,
    required IconData icon,
    required String title,
    required String description,
    VoidCallback? onRetry,
  }) =>
      LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Center(
                        child: Semantics(
                          key: const Key('chat_list_notice_semantics'),
                          container: true,
                          liveRegion: true,
                          child: Column(
                              key: key,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon,
                                    size: 54,
                                    color:
                                        theme.primary.withValues(alpha: 0.4)),
                                const SizedBox(height: 12),
                                Text(title,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: theme.ink)),
                                const SizedBox(height: 4),
                                Text(description,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 13,
                                        color:
                                            theme.ink.withValues(alpha: 0.6))),
                                if (onRetry != null) ...[
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                      key: const Key(
                                          'retry_chat_preview_button'),
                                      onPressed: onRetry,
                                      child: const Text('Retry preview')),
                                ],
                              ]),
                        ),
                      )),
                ),
              ));

  Widget _buildListContent(AndrilChatTheme theme) {
    final filtered = _filteredConversations;

    if (_conversations.isEmpty) {
      return _buildNotice(theme,
          key: const Key('empty_conversations_state'),
          icon: Icons.chat_bubble_outline_rounded,
          title: 'No ${widget.moduleConfig.name} chats yet',
          description:
              'Conversations with your ${widget.moduleConfig.name} connections will appear here.');
    }
    if (filtered.isEmpty) {
      return _buildNotice(theme,
          key: const Key('empty_search_state'),
          icon: Icons.search_off_rounded,
          title: _unreadOnly && _searchQuery.isEmpty
              ? 'No unread conversations'
              : 'No conversations found',
          description: _unreadOnly && _searchQuery.isEmpty
              ? 'You have no unread conversations in this module.'
              : 'No results matching "$_searchQuery".');
    }

    return ListView.separated(
      key: const Key('chats_list_view'),
      itemCount: filtered.length,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = filtered[index];
        final partner = item.partner;

        return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('conversation_${partner.name}'),
              onTap: () => _openChat(item),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    // Avatar with online status
                    Stack(
                      children: [
                        AndrilProfileAvatar(
                          avatarAsset: partner.avatarAsset,
                          moduleType: widget.moduleConfig.type,
                          size: 54,
                          fillFrame: true,
                          borderWidth: 2,
                          fallbackInitial:
                              partner.name.isNotEmpty ? partner.name[0] : '?',
                        ),
                        if (partner.status.toLowerCase() == 'online')
                          Positioned(
                            right: 2,
                            bottom: 2,
                            child: Container(
                              key: Key('online_status_${partner.name}'),
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: const Color(0xFF00C95B),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),

                    // Name and message preview
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  partner.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    color: theme.ink,
                                  ),
                                ),
                              ),
                              Flexible(
                                  child: Text(
                                item.lastMessageTime,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: item.unreadCount > 0
                                      ? theme.primary
                                      : const Color(0xFF8E9BA0),
                                  fontWeight: item.unreadCount > 0
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              )),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.lastMessage,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: item.unreadCount > 0
                                        ? theme.ink
                                        : theme.ink.withValues(alpha: 0.65),
                                    fontWeight: item.unreadCount > 0
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              if (item.unreadCount > 0)
                                Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.primary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${item.unreadCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ));
      },
    );
  }
}
