import 'package:flutter/material.dart';
import '../../domain/module_config.dart';
import 'package:andril_mobile/app/themes/common/chat_theme.dart';

/// The official asset with its white backing made transparent at paint time.
class AndrilChatLogo extends StatelessWidget {
  const AndrilChatLogo({super.key});
  @override
  Widget build(BuildContext context) => ColorFiltered(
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
        child: Image.asset('assets/branding/andril_black_logo.png',
            width: 106,
            height: 36,
            fit: BoxFit.contain,
            semanticLabel: 'Andril'),
      );
}

/// Presentation shared by private and group chat; callbacks retain caller scope guards.
abstract final class ChatSurfaceStyle {
  static TextStyle messageText(AndrilChatTheme theme, bool sent) => TextStyle(
      fontSize: 15.5, height: 1.34, color: sent ? Colors.white : theme.ink);
  static TextStyle timestamp(bool sent) => TextStyle(
      fontSize: 11.2,
      color:
          sent ? Colors.white.withValues(alpha: .85) : const Color(0xFF67798A),
      fontWeight: FontWeight.w500);
  static LinearGradient header(AndrilModuleType module) => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: switch (module) {
        AndrilModuleType.learning => [
            const Color(0xFFF6F8FF),
            const Color(0xFFE8EEFF)
          ],
        AndrilModuleType.hobbies => [
            const Color(0xFFF3FFFB),
            const Color(0xFFE6FBF5)
          ],
        AndrilModuleType.social => [
            const Color(0xFFFFFBFC),
            const Color(0xFFF8E8F3)
          ],
      });
  static LinearGradient outgoing(AndrilModuleType module,
          {bool send = false}) =>
      LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: switch (module) {
            AndrilModuleType.learning => send
                ? [const Color(0xFF428BFA), const Color(0xFF1D4ED8)]
                : [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)],
            AndrilModuleType.hobbies => send
                ? [const Color(0xFF02AAA0), const Color(0xFF006A63)]
                : [const Color(0xFF009C8F), const Color(0xFF007A70)],
            AndrilModuleType.social => [
                const Color(0xFF5B1CDA),
                const Color(0xFF330099)
              ],
          });
  static BoxDecoration bubble(AndrilModuleType module, bool sent) =>
      BoxDecoration(
          color: sent ? null : Colors.white,
          gradient: sent ? outgoing(module) : null,
          borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(sent ? 18 : 6),
              bottomRight: Radius.circular(sent ? 6 : 18)),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF005344).withValues(alpha: .09),
                blurRadius: 6,
                offset: const Offset(0, 3))
          ]);
}

class ChatComposerSurface extends StatelessWidget {
  const ChatComposerSurface(
      {super.key,
      required this.module,
      required this.controller,
      required this.focusNode,
      required this.onSend,
      required this.onEmoji,
      required this.onAttachment,
      this.onGift,
      this.blocked = false,
      this.moodSelector,
      this.group = false});
  final AndrilModuleConfig module;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend, onEmoji, onAttachment;
  final VoidCallback? onGift;
  final bool blocked, group;
  final Widget? moodSelector;
  Key _key(String private, String grouped) => Key(group ? grouped : private);
  @override
  Widget build(BuildContext context) {
    final theme = module.theme;
    final narrow = MediaQuery.sizeOf(context).width < 365;
    final giftBg = switch (module.type) {
      AndrilModuleType.learning => const Color(0xFFE2EAFF),
      AndrilModuleType.hobbies => const Color(0xFFDFF9F1),
      AndrilModuleType.social => const Color(0xFFF2E3FB)
    };
    final giftColor = switch (module.type) {
      AndrilModuleType.learning => const Color(0xFF2563EB),
      AndrilModuleType.hobbies => const Color(0xFF006653),
      AndrilModuleType.social => const Color(0xFF400DA3)
    };
    return SafeArea(
        top: false,
        child: Container(
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .95),
                border: Border(top: BorderSide(color: theme.border))),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (moodSelector != null) moodSelector!,
              Padding(
                  padding: EdgeInsets.fromLTRB(
                      narrow ? 7 : 10, 9, narrow ? 7 : 10, 2),
                  child: Row(children: [
                    if (onGift != null) ...[
                      Material(
                          color: giftBg,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                              key: _key(
                                  'open_gifts_button', 'group_gift_button'),
                              onTap: onGift,
                              child: SizedBox(
                                  width: 42,
                                  height: 42,
                                  child: Icon(Icons.card_giftcard_rounded,
                                      color: giftColor, size: 24)))),
                      const SizedBox(width: 8)
                    ],
                    Expanded(
                        child: Container(
                            height: 42,
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(23),
                                border: Border.all(
                                    width: 1.3,
                                    color: switch (module.type) {
                                      AndrilModuleType.learning =>
                                        const Color(0xFFCCD8F3),
                                      AndrilModuleType.hobbies =>
                                        const Color(0xFFCBD9D9),
                                      AndrilModuleType.social =>
                                        const Color(0xFFEAD5EE)
                                    })),
                            padding: const EdgeInsets.only(left: 14, right: 4),
                            child: Row(children: [
                              Expanded(
                                  child: TextField(
                                      key: _key('message_input',
                                          'group_message_composer'),
                                      controller: controller,
                                      focusNode: focusNode,
                                      enabled: !blocked,
                                      keyboardType: TextInputType.text,
                                      textInputAction: TextInputAction.send,
                                      onSubmitted: (_) => onSend(),
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: blocked
                                              ? theme.ink.withValues(alpha: .4)
                                              : theme.ink),
                                      decoration: InputDecoration(
                                          hintText: blocked
                                              ? 'You have blocked this user'
                                              : 'Type a message...',
                                          hintStyle: const TextStyle(
                                              color: Color(0xFF8E9BA0),
                                              fontSize: 14.5),
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.zero))),
                              IconButton(
                                  key: _key('emoji_btn', 'group_emoji_button'),
                                  tooltip: 'Choose emoji',
                                  onPressed: onEmoji,
                                  constraints: const BoxConstraints(
                                      minWidth: 32, minHeight: 38),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(
                                      Icons.sentiment_satisfied_alt_outlined,
                                      color: Color(0xFF4B6360),
                                      size: 23)),
                              IconButton(
                                  key: _key('attach_plus_button',
                                      'group_attach_button'),
                                  tooltip: 'Attach image or file',
                                  onPressed: onAttachment,
                                  constraints: const BoxConstraints(
                                      minWidth: 32, minHeight: 38),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.attach_file_rounded,
                                      color: Color(0xFF4B6360), size: 23)),
                            ]))),
                    const SizedBox(width: 8),
                    Material(
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                            key: _key(
                                'send_message_button', 'group_send_button'),
                            onTap: onSend,
                            child: Ink(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: ChatSurfaceStyle.outgoing(
                                        module.type,
                                        send: true)),
                                child: const Center(
                                    child: Icon(Icons.send_rounded,
                                        color: Colors.white, size: 20))))),
                  ])),
            ])));
  }
}

class ChatEmojiSurface extends StatelessWidget {
  const ChatEmojiSurface(
      {super.key, required this.onSelected, this.group = false});
  final ValueChanged<String> onSelected;
  final bool group;
  @override
  Widget build(BuildContext context) => Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(20),
      color: Colors.white,
      child: Container(
          key: group ? const Key('group_emoji_picker') : null,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFDCEFEA))),
          child:
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            for (final emoji in ['😊', '❤️', '😂', '🥰', '💗', '🌹'])
              Flexible(
                  child: InkWell(
                      key: group ? Key('group_emoji_$emoji') : null,
                      onTap: () => onSelected(emoji),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: FittedBox(
                              child: Text(emoji,
                                  style: const TextStyle(fontSize: 24)))))),
          ])));
}

class ChatAttachmentSurface extends StatelessWidget {
  const ChatAttachmentSurface(
      {super.key,
      required this.theme,
      required this.onImage,
      required this.onFile,
      this.group = false});
  final AndrilChatTheme theme;
  final VoidCallback onImage, onFile;
  final bool group;
  @override
  Widget build(BuildContext context) => Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(15),
      color: Colors.white,
      child: Container(
          key: Key(group ? 'group_attachment_options' : 'attachment_menu'),
          width: 165,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFDCEFEA))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final image in [true, false]) ...[
              if (!image) const Divider(height: 1),
              ListTile(
                  key: Key(group
                      ? (image
                          ? 'group_attach_image_preview'
                          : 'group_attach_file_preview')
                      : (image ? 'pick_image_button' : 'pick_file_button')),
                  dense: true,
                  visualDensity: const VisualDensity(vertical: -1),
                  minTileHeight: 43,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 13),
                  leading: Icon(
                      image ? Icons.image_outlined : Icons.description_outlined,
                      color: theme.primary,
                      size: 20),
                  title: Text(image ? 'Image' : 'File',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: image ? onImage : onFile),
            ]
          ])));
}
