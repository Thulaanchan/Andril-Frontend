import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Regression guard: production Social mutual-match chat must reuse the same
/// verified conversation + SignalR builder path as connections.
void main() {
  test('social_router defines production mutual match chat with realtime builder', () {
    final source = File(
      'lib/app/router/routes/social/social_router.dart',
    ).readAsStringSync();
    expect(source, contains('productionMutualMatchChatHandler'));
    expect(source, contains('_openProductionMutualMatchChat'));
    expect(source, contains('prepareMatchConversation'));
    expect(source, contains('realtimeClientForVerifiedConversation'));
    expect(source, contains('VerifiedSocialTextChatScreen'));
  });
}