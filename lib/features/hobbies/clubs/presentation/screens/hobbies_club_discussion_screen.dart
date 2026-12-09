import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';

/// Immutable club discussion post preview (`H13`, `J07`).
@immutable
class HobbiesClubDiscussionPost {
  const HobbiesClubDiscussionPost({
    required this.postId,
    required this.authorName,
    required this.content,
    required this.createdAt,
  });

  final String postId;
  final String authorName;
  final String content;
  final DateTime createdAt;
}

/// Fail-closed Club Discussions Feed Screen (`H13`, `H104`, `H105`).
class HobbiesClubDiscussionScreen extends StatefulWidget {
  const HobbiesClubDiscussionScreen({
    super.key,
    required this.clubId,
    this.clubName = 'Club Discussions',
    this.isMemberAuthorized = false,
    this.isBackendAvailable = false,
    this.posts = const <HobbiesClubDiscussionPost>[],
    this.onPublishPost,
  });

  final String clubId;
  final String clubName;
  final bool isMemberAuthorized;
  final bool isBackendAvailable;
  final List<HobbiesClubDiscussionPost> posts;
  final ValueChanged<String>? onPublishPost;

  @override
  State<HobbiesClubDiscussionScreen> createState() =>
      _HobbiesClubDiscussionScreenState();
}

class _HobbiesClubDiscussionScreenState
    extends State<HobbiesClubDiscussionScreen> {
  final TextEditingController _postController = TextEditingController();

  @override
  void dispose() {
    _postController.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _postController.text.trim();
    if (text.isEmpty ||
        !widget.isMemberAuthorized ||
        !widget.isBackendAvailable ||
        widget.onPublishPost == null) {
      return;
    }
    widget.onPublishPost!(text);
    _postController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: widget.clubName,
      body: !widget.isMemberAuthorized
          ? const Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 40,
                            color: HobbiesTheme.errorColor,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Members-Only Discussions',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: HobbiesTheme.textDark,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Join and receive club approval before viewing or posting in club discussions.',
                            style: TextStyle(
                              fontSize: 13,
                              color: HobbiesTheme.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          : Column(
              children: <Widget>[
                if (!widget.isBackendAvailable)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: const Text(
                      'Club discussions are unavailable right now. Posting is disabled until this service is ready.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF78350F),
                      ),
                    ),
                  ),
                Expanded(
                  child: widget.posts.isEmpty
                      ? const Center(
                          child: Text(
                            'No club discussion posts yet.',
                            style: TextStyle(color: HobbiesTheme.textSecondary),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: widget.posts.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final post = widget.posts[index];
                            return Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  backgroundColor: Color(0xFFDCFCE7),
                                  child: Icon(
                                    Icons.forum_outlined,
                                    color: HobbiesColors.primary,
                                  ),
                                ),
                                title: Text(post.authorName),
                                subtitle: Text(post.content),
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _postController,
                          enabled:
                              widget.isBackendAvailable &&
                              widget.onPublishPost != null,
                          decoration: const InputDecoration(
                            hintText: 'Share an update with club members...',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed:
                            widget.isBackendAvailable &&
                                widget.onPublishPost != null
                            ? _submit
                            : null,
                        child: const Text('Post'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
