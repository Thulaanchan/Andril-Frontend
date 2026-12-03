import 'package:flutter/material.dart';
import 'package:andril_mobile/app/themes/common/chat_theme.dart';
import 'package:andril_mobile/features/common/chat/domain/entities/chat_models.dart';
import 'package:andril_mobile/features/common/chat/domain/group_chat_models.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/widgets/andril_chat_background.dart';
import 'package:andril_mobile/features/common/virtual_gifts/presentation/widgets/gift_picker_sheet.dart';

/// Production defaults are unavailable. Content is rendered only by explicit
/// preview/test mode; this widget never treats a caller-provided member flag as
/// production authorization.
class GroupChatsScreen extends StatelessWidget {
  const GroupChatsScreen({
    super.key,
    required this.moduleConfig,
    this.state = GroupChatSurfaceState.unavailable,
    this.previewMode = false,
    this.previewMembershipAuthorized = false,
    this.groups = const [],
    this.onRetry,
    this.onOpenGroup,
  });

  final AndrilModuleConfig moduleConfig;
  final GroupChatSurfaceState state;
  final bool previewMode;
  final bool previewMembershipAuthorized;
  final List<GroupChatPreview> groups;
  final VoidCallback? onRetry;
  final ValueChanged<GroupChatPreview>? onOpenGroup;

  @override
  Widget build(BuildContext context) {
    final scope = GroupChatScope.forModule(moduleConfig.type);
    final visibleState =
        previewMode ? state : GroupChatSurfaceState.unavailable;
    final validGroups =
        groups.where((group) => group.belongsTo(scope)).toList();
    final invalidContent = groups.length != validGroups.length;
    final denied = visibleState == GroupChatSurfaceState.accessDenied ||
        (visibleState == GroupChatSurfaceState.content &&
            (!previewMode || !previewMembershipAuthorized || invalidContent));
    final title = '${scope.label} Chats';

    return Scaffold(
      key: const Key('group_chats_screen'),
      backgroundColor: moduleConfig.theme.background,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: moduleConfig.theme.background,
        foregroundColor: moduleConfig.theme.ink,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AndrilChatBackground(moduleType: moduleConfig.type),
          ),
          if (denied)
            const _GroupChatStatus(
              key: Key('group_chat_access_denied'),
              icon: Icons.lock_outline,
              title: 'Group chats unavailable',
              message: 'You do not have access to these group conversations.',
            )
          else
            switch (visibleState) {
              GroupChatSurfaceState.loading => const _GroupChatLoading(),
              GroupChatSurfaceState.empty => const _GroupChatStatus(
                  key: Key('group_chat_empty'),
                  icon: Icons.forum_outlined,
                  title: 'No group chats yet',
                  message: 'Authorized group conversations will appear here.',
                ),
              GroupChatSurfaceState.unavailable => _GroupChatStatus(
                  key: const Key('group_chat_unavailable'),
                  icon: Icons.cloud_off_outlined,
                  title: 'Group chat unavailable',
                  message:
                      'Group communication is not available for this module yet.',
                  onRetry: onRetry,
                ),
              GroupChatSurfaceState.accessDenied => const SizedBox.shrink(),
              GroupChatSurfaceState.error => _GroupChatStatus(
                  key: const Key('group_chat_error'),
                  icon: Icons.error_outline,
                  title: 'Could not load group chats',
                  message:
                      'Try again when the group chat service is available.',
                  onRetry: onRetry,
                ),
              GroupChatSurfaceState.content => _buildGroups(
                  context,
                  scope,
                  validGroups,
                ),
            },
        ],
      ),
    );
  }

  Widget _buildGroups(
    BuildContext context,
    GroupChatScope scope,
    List<GroupChatPreview> visibleGroups,
  ) {
    if (visibleGroups.isEmpty) {
      return const _GroupChatStatus(
        key: Key('group_chat_empty'),
        icon: Icons.forum_outlined,
        title: 'No group chats yet',
        message: 'Authorized group conversations will appear here.',
      );
    }

    return Column(
      children: [
        const _PreviewOnlyBanner(),
        Expanded(
          child: ListView.separated(
            key: const Key('group_chat_list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: visibleGroups.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final group = visibleGroups[index];
              return _GroupChatListTile(
                group: group,
                theme: moduleConfig.theme,
                scope: scope,
                onTap: () {
                  if (onOpenGroup != null) {
                    onOpenGroup!(group);
                    return;
                  }
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => GroupConversationScreen(
                        moduleConfig: moduleConfig,
                        group: group,
                        state: GroupChatSurfaceState.content,
                        previewMode: true,
                        previewMembershipAuthorized: true,
                        messages: group.messages,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class GroupConversationScreen extends StatefulWidget {
  const GroupConversationScreen({
    super.key,
    required this.moduleConfig,
    this.group,
    this.state = GroupChatSurfaceState.unavailable,
    this.previewMode = false,
    this.previewMembershipAuthorized = false,
    this.previewGiftAuthorized = false,
    this.previewSocialMoodToneEligible = false,
    this.messages = const [],
    this.onRetry,
  });

  final AndrilModuleConfig moduleConfig;
  final GroupChatPreview? group;
  final GroupChatSurfaceState state;
  final bool previewMode;
  final bool previewMembershipAuthorized;
  final bool previewGiftAuthorized;
  final bool previewSocialMoodToneEligible;
  final List<GroupChatMessagePreview> messages;
  final VoidCallback? onRetry;

  @override
  State<GroupConversationScreen> createState() =>
      _GroupConversationScreenState();
}

class _GroupConversationScreenState extends State<GroupConversationScreen> {
  final TextEditingController _composer = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();
  late List<GroupChatMessagePreview> _messages;
  bool _emojiOpen = false;
  String? _selectedMoodTone;

  @override
  void initState() {
    super.initState();
    _messages = List.of(widget.messages.isEmpty
        ? (widget.group?.messages ?? const <GroupChatMessagePreview>[])
        : widget.messages);
  }

  @override
  void didUpdateWidget(covariant GroupConversationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final groupOrModuleChanged = oldWidget.group?.id != widget.group?.id ||
        oldWidget.moduleConfig.type != widget.moduleConfig.type;
    final accessChanged = oldWidget.previewMode != widget.previewMode ||
        oldWidget.previewMembershipAuthorized !=
            widget.previewMembershipAuthorized;
    if (groupOrModuleChanged || accessChanged) {
      _composer.clear();
      _selectedMoodTone = null;
      _emojiOpen = false;
      final group = widget.group;
      final hasCurrentPreviewAuthority = widget.previewMode &&
          widget.previewMembershipAuthorized &&
          group != null &&
          group.belongsTo(GroupChatScope.forModule(widget.moduleConfig.type));
      _messages = hasCurrentPreviewAuthority && !accessChanged
          ? List.of(widget.messages.where((message) =>
              message.moduleType == widget.moduleConfig.type &&
              message.groupId == group.id &&
              (message.moodTone == null ||
                  widget.moduleConfig.type == AndrilModuleType.social)))
          : <GroupChatMessagePreview>[];
    }
  }

  @override
  void dispose() {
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
        !group.belongsTo(GroupChatScope.forModule(widget.moduleConfig.type))) {
      return GroupChatSurfaceState.accessDenied;
    }
    final messagesMatch = _messages.every(
      (message) =>
          message.moduleType == widget.moduleConfig.type &&
          message.groupId == group.id &&
          (message.moodTone == null ||
              (widget.moduleConfig.type == AndrilModuleType.social &&
                  widget.previewSocialMoodToneEligible)),
    );
    return messagesMatch
        ? GroupChatSurfaceState.content
        : GroupChatSurfaceState.accessDenied;
  }

  bool get _canUsePreviewMoodTone =>
      widget.previewMode &&
      widget.previewMembershipAuthorized &&
      widget.moduleConfig.type == AndrilModuleType.social &&
      widget.previewSocialMoodToneEligible;

  void _appendPreviewMessage(
    String text, {
    String? attachmentLabel,
    String? moodTone,
  }) {
    final group = widget.group;
    if (!widget.previewMode ||
        !widget.previewMembershipAuthorized ||
        group == null ||
        text.trim().isEmpty) {
      return;
    }
    setState(() {
      _messages.add(
        GroupChatMessagePreview(
          id: 'preview-${_messages.length + 1}',
          groupId: group.id,
          moduleType: widget.moduleConfig.type,
          senderName: 'You',
          text: text.trim(),
          createdAt: DateTime.now().toUtc(),
          isOwnMessage: true,
          attachmentLabel: attachmentLabel,
          moodTone: moodTone,
        ),
      );
      _selectedMoodTone = null;
      _emojiOpen = false;
      _composer.clear();
    });
    _focus.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final surfaceState = _visibleState;
    final canShowContent = surfaceState == GroupChatSurfaceState.content;
    final group = canShowContent ? widget.group : null;
    final theme = widget.moduleConfig.theme;

    return Scaffold(
      key: const Key('group_conversation_screen'),
      resizeToAvoidBottomInset: true,
      backgroundColor: theme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(group?.name ?? 'Group chat',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            if (group != null)
              Text(
                '${group.participantCount} participants · Preview',
                style: TextStyle(
                    color: theme.ink.withValues(alpha: .7), fontSize: 12),
              ),
          ],
        ),
        backgroundColor: theme.background,
        foregroundColor: theme.ink,
        actions: [
          if (group != null)
            IconButton(
              key: const Key('group_chat_info_button'),
              tooltip: 'Group information',
              onPressed: _showGroupInformation,
              icon: const Icon(Icons.info_outline_rounded),
            ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AndrilChatBackground(moduleType: widget.moduleConfig.type),
          ),
          if (!canShowContent)
            _statusFor(surfaceState)
          else
            Column(
              children: [
                const _PreviewOnlyBanner(),
                if (_canUsePreviewMoodTone) _buildMoodTonePicker(theme),
                Expanded(
                  child: _messages.isEmpty
                      ? const _GroupChatStatus(
                          key: Key('group_conversation_empty'),
                          icon: Icons.forum_outlined,
                          title: 'Start the conversation',
                          message: 'No messages are available in this preview.',
                        )
                      : ListView.builder(
                          key: const Key('group_message_list'),
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final message = _messages[index];
                            final previous =
                                index > 0 ? _messages[index - 1] : null;
                            final next = index + 1 < _messages.length
                                ? _messages[index + 1]
                                : null;
                            return _GroupMessageBubble(
                              message: message,
                              theme: theme,
                              startsGroup:
                                  !_sameMessageGroup(previous, message),
                              endsGroup: !_sameMessageGroup(message, next),
                            );
                          },
                        ),
                ),
                _buildComposer(theme),
              ],
            ),
        ],
      ),
    );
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

  Widget _statusFor(GroupChatSurfaceState value) => switch (value) {
        GroupChatSurfaceState.loading => const _GroupChatLoading(),
        GroupChatSurfaceState.empty => const _GroupChatStatus(
            key: Key('group_conversation_empty'),
            icon: Icons.forum_outlined,
            title: 'No messages yet',
            message: 'Start the conversation when group chat is available.',
          ),
        GroupChatSurfaceState.unavailable => _GroupChatStatus(
            key: const Key('group_conversation_unavailable'),
            icon: Icons.cloud_off_outlined,
            title: 'Group chat unavailable',
            message:
                'Messaging is unavailable until group communication is authorized.',
            onRetry: widget.onRetry,
          ),
        GroupChatSurfaceState.accessDenied => const _GroupChatStatus(
            key: Key('group_conversation_denied'),
            icon: Icons.lock_outline,
            title: 'Access denied',
            message:
                'This group conversation is not available to this profile.',
          ),
        GroupChatSurfaceState.error => _GroupChatStatus(
            key: const Key('group_conversation_error'),
            icon: Icons.error_outline,
            title: 'Could not load messages',
            message: 'Try again when the group chat service is available.',
            onRetry: widget.onRetry,
          ),
        GroupChatSurfaceState.content => const SizedBox.shrink(),
      };

  Widget _buildMoodTonePicker(AndrilChatTheme theme) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            for (final tone in socialMoodTones)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  key: Key('group_mood_tone_${tone.id}'),
                  selected: _selectedMoodTone == '${tone.emoji} ${tone.label}',
                  label: Text('${tone.emoji} ${tone.label}'),
                  onSelected: (_) => setState(() {
                    _selectedMoodTone = '${tone.emoji} ${tone.label}';
                  }),
                  selectedColor: theme.primary.withValues(alpha: .14),
                ),
              ),
          ],
        ),
      );

  Widget _buildComposer(AndrilChatTheme theme) {
    final giftEnabled = widget.previewMode &&
        widget.previewMembershipAuthorized &&
        widget.previewGiftAuthorized;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          MediaQuery.sizeOf(context).width < 365 ? 7 : 10,
          8,
          MediaQuery.sizeOf(context).width < 365 ? 7 : 10,
          4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_emojiOpen) _emojiPicker(theme),
            Row(
              children: [
                IconButton(
                  key: const Key('group_attach_button'),
                  tooltip: 'Add an image or file preview',
                  onPressed: _showAttachmentOptions,
                  icon: Icon(Icons.add_circle_outline, color: theme.primary),
                ),
                Expanded(
                  child: TextField(
                    key: const Key('group_message_composer'),
                    controller: _composer,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: 'Message group (preview only)',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: theme.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: theme.border),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('group_emoji_button'),
                  tooltip: _emojiOpen ? 'Close emoji picker' : 'Choose emoji',
                  onPressed: () => setState(() => _emojiOpen = !_emojiOpen),
                  icon:
                      Icon(Icons.emoji_emotions_outlined, color: theme.primary),
                ),
                if (giftEnabled)
                  IconButton(
                    key: const Key('group_gift_button'),
                    tooltip: 'Choose preview gift',
                    onPressed: _showGiftPicker,
                    icon: Icon(Icons.card_giftcard, color: theme.primary),
                  ),
                IconButton(
                  key: const Key('group_send_button'),
                  tooltip: 'Add preview message',
                  onPressed: _sendPreviewText,
                  icon: Icon(Icons.send_rounded, color: theme.primary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _emojiPicker(AndrilChatTheme theme) => Container(
        key: const Key('group_emoji_picker'),
        margin: const EdgeInsets.fromLTRB(58, 0, 44, 8),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: theme.border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (final emoji in ['😊', '❤️', '😂', '🥰', '👏', '🎉'])
              IconButton(
                key: Key('group_emoji_$emoji'),
                tooltip: 'Insert $emoji',
                onPressed: () {
                  _composer.text = '${_composer.text}$emoji';
                  _composer.selection = TextSelection.collapsed(
                    offset: _composer.text.length,
                  );
                  setState(() => _emojiOpen = false);
                },
                icon: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
          ],
        ),
      );

  void _sendPreviewText() {
    _appendPreviewMessage(
      _composer.text,
      moodTone: _canUsePreviewMoodTone ? _selectedMoodTone : null,
    );
  }

  void _showAttachmentOptions() {
    if (!widget.previewMode || !widget.previewMembershipAuthorized) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          key: const Key('group_attachment_options'),
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('group_attach_image_preview'),
              leading: const Icon(Icons.image_outlined),
              title: const Text('Image preview'),
              onTap: () {
                Navigator.pop(sheetContext);
                _appendPreviewMessage(
                  'Local image preview',
                  attachmentLabel: 'Image — not uploaded',
                );
                _previewNotice('Nothing was uploaded.');
              },
            ),
            ListTile(
              key: const Key('group_attach_file_preview'),
              leading: const Icon(Icons.attach_file),
              title: const Text('File preview'),
              onTap: () {
                Navigator.pop(sheetContext);
                _appendPreviewMessage(
                  'Local file preview',
                  attachmentLabel: 'File — not uploaded',
                );
                _previewNotice('Nothing was uploaded.');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showGiftPicker() {
    if (!widget.previewMode ||
        !widget.previewMembershipAuthorized ||
        !widget.previewGiftAuthorized) {
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GiftPickerSheet(
        balance: 40,
        theme: widget.moduleConfig.theme,
        giftCatalog: widget.moduleConfig.giftCatalog,
        onBuyCoins: () => _previewNotice('Purchases are unavailable.'),
        onGiftTap: (gift) {
          Navigator.pop(context);
          _appendPreviewMessage(
            'Gift preview: ${gift.name}',
            attachmentLabel: 'Gift preview — not delivered',
          );
          _previewNotice('No coins were charged; no gift was delivered.');
        },
      ),
    );
  }

  void _showGroupInformation() {
    final group = widget.group;
    if (_visibleState != GroupChatSurfaceState.content || group == null) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _GroupInformationSheet(
        group: group,
        scope: GroupChatScope.forModule(widget.moduleConfig.type),
      ),
    );
  }

  void _previewNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _GroupChatListTile extends StatelessWidget {
  const _GroupChatListTile({
    required this.group,
    required this.theme,
    required this.scope,
    required this.onTap,
  });

  final GroupChatPreview group;
  final AndrilChatTheme theme;
  final GroupChatScope scope;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        color: Colors.white.withValues(alpha: .94),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ListTile(
          key: Key('group_chat_tile_${group.id}'),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          leading: _GroupAvatar(group: group, theme: theme, size: 52),
          title: Text(group.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            '${scope.label} · ${group.participantCount} participants',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Icon(Icons.chevron_right, color: theme.primary),
          onTap: onTap,
        ),
      );
}

class _GroupMessageBubble extends StatelessWidget {
  const _GroupMessageBubble({
    required this.message,
    required this.theme,
    required this.startsGroup,
    required this.endsGroup,
  });

  final GroupChatMessagePreview message;
  final AndrilChatTheme theme;
  final bool startsGroup;
  final bool endsGroup;

  @override
  Widget build(BuildContext context) {
    final own = message.isOwnMessage;
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .78),
        child: Container(
          key: Key('group_message_${message.id}'),
          margin: EdgeInsets.only(
              top: startsGroup ? 10 : 2, bottom: endsGroup ? 5 : 2),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: own ? theme.outgoingBubble : theme.incomingBubble,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(own ? 16 : 4),
              bottomRight: Radius.circular(own ? 4 : 16),
            ),
            border: own ? null : Border.all(color: theme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!own && startsGroup)
                Text(
                  message.senderName,
                  style: TextStyle(
                    color: theme.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              if (message.attachmentLabel != null) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.attach_file, size: 16),
                    const SizedBox(width: 4),
                    Flexible(child: Text(message.attachmentLabel!)),
                  ],
                ),
              ],
              Text(
                message.text,
                style: TextStyle(
                  color: own ? theme.outgoingText : theme.incomingText,
                ),
              ),
              if (message.moodTone != null &&
                  message.moduleType == AndrilModuleType.social)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    message.moodTone!,
                    key: Key('group_message_mood_${message.id}'),
                    style:
                        TextStyle(color: own ? Colors.white70 : theme.primary),
                  ),
                ),
              if (endsGroup) ...[
                const SizedBox(height: 3),
                Text(
                  TimeOfDay.fromDateTime(message.createdAt.toLocal())
                      .format(context),
                  style: TextStyle(
                    color:
                        own ? Colors.white70 : theme.ink.withValues(alpha: .62),
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupAvatar extends StatelessWidget {
  const _GroupAvatar(
      {required this.group, required this.theme, this.size = 56});

  final GroupChatPreview group;
  final AndrilChatTheme theme;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = group.imageAsset;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: theme.primary.withValues(alpha: .1),
        border:
            Border.all(color: theme.primary.withValues(alpha: .35), width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: image == null
          ? Icon(Icons.groups_rounded, color: theme.primary, size: size * .52)
          : Image.asset(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Icon(
                Icons.groups_rounded,
                color: theme.primary,
                size: size * .52,
              ),
            ),
    );
  }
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
            Center(child: _GroupAvatar(group: group, theme: theme, size: 76)),
            const SizedBox(height: 12),
            Text(
              group.name,
              key: const Key('group_info_name'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              '${scope.label} · ${group.participantCount} participants',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            Text('Participants',
                style: Theme.of(context).textTheme.titleMedium),
            for (final person in group.participants)
              ListTile(
                key: Key('group_participant_${person.displayName}'),
                leading: CircleAvatar(
                  backgroundColor: theme.primary.withValues(alpha: .12),
                  child: Text(
                    person.displayName.isEmpty
                        ? '?'
                        : person.displayName.characters.first.toUpperCase(),
                    style: TextStyle(color: theme.primary),
                  ),
                ),
                title: Text(person.displayName),
              ),
          ],
        ),
      ),
    );
  }
}

class _PreviewOnlyBanner extends StatelessWidget {
  const _PreviewOnlyBanner();

  @override
  Widget build(BuildContext context) => Container(
        key: const Key('group_chat_preview_banner'),
        width: double.infinity,
        color: const Color(0xFFFFF3CD),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: const Text(
          'Preview only — nothing is sent, uploaded, or charged.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF765400), fontSize: 12),
        ),
      );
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
