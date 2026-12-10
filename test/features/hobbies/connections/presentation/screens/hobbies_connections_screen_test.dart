import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/connections/domain/entities/hobbies_connection.dart';
import 'package:andril_mobile/features/hobbies/connections/domain/entities/hobbies_connection_request.dart';
import 'package:andril_mobile/features/hobbies/connections/presentation/screens/hobbies_connections_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';

void main() {
  group('HobbiesConnectionsScreen Widget Tests', () {
    const testConnections = [
      HobbiesConnection(
        id: 'conn_01',
        userId: 'user_01',
        displayName: 'Arjun Perera',
        primaryHobby: 'Photography',
        city: 'Colombo',
        bio: 'Analog photography enthusiast capturing daily urban moments.',
        mutualInterests: ['Landscape', 'Street'],
        isVerified: true,
        lastMessageSnippet: 'Great workshop yesterday!',
      ),
      HobbiesConnection(
        id: 'conn_02',
        userId: 'user_02',
        displayName: 'Nivetha Raj',
        primaryHobby: 'Hiking',
        city: 'Kandy',
        bio: 'Exploring mountain trails and highland nature reserves.',
        mutualInterests: ['Trails', 'Outdoors'],
        isVerified: true,
      ),
      HobbiesConnection(
        id: 'conn_03',
        userId: 'user_03',
        displayName: 'Dilan Silva',
        primaryHobby: 'Pottery',
        city: 'Galle',
        bio: 'Working with terracotta and stoneware in southern coast studios.',
        mutualInterests: ['Ceramics'],
        isVerified: false,
      ),
    ];

    const testRequests = [
      HobbiesConnectionRequest(
        id: 'req_01',
        userId: 'user_04',
        displayName: 'Tharushi Fernando',
        primaryHobby: 'Painting',
        city: 'Colombo',
        bio: 'Expressive watercolor studies inspired by tropical flora.',
        mutualInterests: ['Watercolor'],
        isVerified: true,
        direction: HobbiesConnectionRequestDirection.incoming,
      ),
      HobbiesConnectionRequest(
        id: 'req_02',
        userId: 'user_05',
        displayName: 'Marcus Lee',
        primaryHobby: 'Chess',
        city: 'Negombo',
        bio: 'Rapid chess player enjoying weekend community tournaments.',
        mutualInterests: ['Rapid'],
        isVerified: false,
        direction: HobbiesConnectionRequestDirection.outgoing,
      ),
    ];

    testWidgets('1. Renders header with title, subtitle, and back button', (
      WidgetTester tester,
    ) async {
      bool backTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesConnectionsScreen(onBackTap: () => backTapped = true),
        ),
      );

      expect(find.text('My connections'), findsOneWidget);
      expect(
        find.text('Manage your connections and creator invitations'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hobbies_connections_back_button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const Key('hobbies_connections_back_button')),
      );
      await tester.pumpAndSettle();

      expect(backTapped, isTrue);
    });

    testWidgets(
      '2. Default state without data renders truthful integration-pending view',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: HobbiesConnectionsScreen()),
        );

        expect(
          find.byKey(const Key('hobbies_connections_pending_state')),
          findsOneWidget,
        );
        expect(find.text('Connections are unavailable'), findsOneWidget);
        expect(
          find.text(
            'Your Hobbies connections will appear when this service is ready. Please check back later.',
          ),
          findsOneWidget,
        );
        // Fail closed: No fabricated mock profiles or cards
        expect(find.byKey(const Key('hobbies_connections_list')), findsNothing);
        expect(find.text('Arjun Perera'), findsNothing);
      },
    );

    testWidgets(
      '3. Renders tab selector and connected list when data is supplied',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800 * 2, 1200 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesConnectionsScreen(
              initialConnections: testConnections,
              initialRequests: testRequests,
            ),
          ),
        );

        expect(
          find.byKey(const Key('hobbies_connections_tab_0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_connections_tab_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_connections_tab_2')),
          findsOneWidget,
        );

        expect(find.text('Connected'), findsOneWidget);
        expect(find.text('Received'), findsOneWidget);
        expect(find.text('Sent'), findsOneWidget);

        expect(
          find.byKey(const Key('hobbies_connections_list')),
          findsOneWidget,
        );
        expect(find.text('Arjun Perera'), findsOneWidget);
        expect(find.text('Nivetha Raj'), findsOneWidget);
        expect(find.text('Dilan Silva'), findsOneWidget);
        expect(find.text('Great workshop yesterday!'), findsOneWidget);
      },
    );

    testWidgets('4. Switches to Received tab and renders incoming requests', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesConnectionsScreen(
            initialConnections: testConnections,
            initialRequests: testRequests,
          ),
        ),
      );

      // Tap Received tab
      await tester.tap(find.byKey(const Key('hobbies_connections_tab_1')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_connections_received_list')),
        findsOneWidget,
      );
      expect(find.text('Tharushi Fernando'), findsOneWidget);
      expect(find.text('Painting'), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_connection_accept_btn_req_01')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hobbies_connection_decline_btn_req_01')),
        findsOneWidget,
      );
    });

    testWidgets('5. Switches to Sent tab and renders outgoing requests', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesConnectionsScreen(
            initialConnections: testConnections,
            initialRequests: testRequests,
          ),
        ),
      );

      // Tap Sent tab
      await tester.tap(find.byKey(const Key('hobbies_connections_tab_2')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_connections_sent_list')),
        findsOneWidget,
      );
      expect(find.text('Marcus Lee'), findsOneWidget);
      expect(find.text('Chess'), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_connection_cancel_btn_req_02')),
        findsOneWidget,
      );
    });

    testWidgets('6. Search query filters connected peers dynamically', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 2, 1200 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesConnectionsScreen(
            initialConnections: testConnections,
            initialRequests: testRequests,
          ),
        ),
      );

      // Search for Kandy (Nivetha Raj)
      await tester.enterText(
        find.byKey(const Key('hobbies_connections_search_input')),
        'Kandy',
      );
      await tester.pumpAndSettle();

      expect(find.text('Nivetha Raj'), findsOneWidget);
      expect(find.text('Arjun Perera'), findsNothing);
      expect(find.text('Dilan Silva'), findsNothing);

      // Clear search
      await tester.tap(
        find.byKey(const Key('hobbies_connections_search_clear_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Arjun Perera'), findsOneWidget);
      expect(find.text('Nivetha Raj'), findsOneWidget);
      expect(find.text('Dilan Silva'), findsOneWidget);
    });

    testWidgets('7. Search with no matches renders no-results placeholder', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesConnectionsScreen(
            initialConnections: testConnections,
            initialRequests: testRequests,
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('hobbies_connections_search_input')),
        'NonExistentNameXYZ',
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_connections_no_results')),
        findsOneWidget,
      );
      expect(find.text('No Connections Found'), findsOneWidget);
    });

    testWidgets(
      '8. Data withdrawal clears displayed connections immediately (fail-closed)',
      (WidgetTester tester) async {
        List<HobbiesConnection>? dynamicConnections = testConnections;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                home: Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        key: const Key('withdraw_connections_btn'),
                        onPressed: () =>
                            setState(() => dynamicConnections = null),
                        child: const Text('Withdraw Connections'),
                      ),
                      Expanded(
                        child: HobbiesConnectionsScreen(
                          initialConnections: dynamicConnections,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );

        expect(find.text('Arjun Perera'), findsOneWidget);

        await tester.tap(find.byKey(const Key('withdraw_connections_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Arjun Perera'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_connections_pending_state')),
          findsOneWidget,
        );
      },
    );

    testWidgets('9. Loading state renders skeleton placeholders', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesConnectionsScreen(
            state: HobbiesConnectionsState.loading,
          ),
        ),
      );

      expect(
        find.byKey(const Key('hobbies_connections_loading_skeleton')),
        findsOneWidget,
      );
    });

    testWidgets('10. Error state renders error banner with retry callback', (
      WidgetTester tester,
    ) async {
      bool retried = false;

      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesConnectionsScreen(
            state: HobbiesConnectionsState.error,
            errorMessage: 'Network timeout loading connections',
            onRetry: () => retried = true,
          ),
        ),
      );

      expect(
        find.byKey(const Key('hobbies_connections_error_banner')),
        findsOneWidget,
      );
      expect(find.text('Network timeout loading connections'), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_connections_retry_button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const Key('hobbies_connections_retry_button')),
      );
      await tester.pumpAndSettle();

      expect(retried, isTrue);
    });

    testWidgets('11. Access denied state renders access denied message', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesConnectionsScreen(
            state: HobbiesConnectionsState.accessDenied,
          ),
        ),
      );

      expect(
        find.byKey(const Key('hobbies_connections_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Connections Access Restricted'), findsOneWidget);
    });

    testWidgets('12. Card action callbacks invoke with expected identifiers', (
      WidgetTester tester,
    ) async {
      String? chatUserId;
      String? acceptedReqId;
      String? declinedReqId;
      String? cancelledReqId;

      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesConnectionsScreen(
            initialConnections: testConnections,
            initialRequests: testRequests,
            onChatTap: (connection) => chatUserId = connection.userId,
            onAcceptRequestTap: (id) => acceptedReqId = id,
            onDeclineRequestTap: (id) => declinedReqId = id,
            onCancelRequestTap: (id) => cancelledReqId = id,
          ),
        ),
      );

      // Chat tap on Connected tab
      await tester.tap(
        find.byKey(const Key('hobbies_connection_chat_btn_conn_01')),
      );
      await tester.pumpAndSettle();
      expect(chatUserId, equals('user_01'));

      // Switch to Received tab
      await tester.tap(find.byKey(const Key('hobbies_connections_tab_1')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('hobbies_connection_accept_btn_req_01')),
      );
      await tester.pumpAndSettle();
      expect(acceptedReqId, equals('req_01'));

      await tester.tap(
        find.byKey(const Key('hobbies_connection_decline_btn_req_01')),
      );
      await tester.pumpAndSettle();
      expect(declinedReqId, equals('req_01'));

      // Switch to Sent tab
      await tester.tap(find.byKey(const Key('hobbies_connections_tab_2')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('hobbies_connection_cancel_btn_req_02')),
      );
      await tester.pumpAndSettle();
      expect(cancelledReqId, equals('req_02'));
    });

    testWidgets(
      '13. Renders cleanly across 320dp, 390dp, and 412dp viewports without overflow',
      (WidgetTester tester) async {
        final viewports = [
          const Size(320, 568),
          const Size(390, 844),
          const Size(412, 915),
        ];

        for (final size in viewports) {
          tester.view.physicalSize = Size(size.width * 2, size.height * 2);
          tester.view.devicePixelRatio = 2.0;

          await tester.pumpWidget(
            const MaterialApp(
              home: HobbiesConnectionsScreen(
                initialConnections: testConnections,
                initialRequests: testRequests,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Failed at ${size.width}x${size.height}',
          );
          expect(find.text('My connections'), findsOneWidget);
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets('14. Bottom navigation bar renders and invokes onTabSelected', (
      WidgetTester tester,
    ) async {
      HobbiesNavTab? selectedTab;

      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesConnectionsScreen(
            initialConnections: testConnections,
            initialRequests: testRequests,
            onTabSelected: (tab) => selectedTab = tab,
          ),
        ),
      );

      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

      final Semantics homeTab = tester.widget<Semantics>(
        find.byKey(HobbiesNavTab.home.key),
      );
      expect(homeTab.properties.selected, isTrue);

      final Semantics exploreTab = tester.widget<Semantics>(
        find.byKey(HobbiesNavTab.explore.key),
      );
      expect(exploreTab.properties.selected, isFalse);
      expect(exploreTab.properties.enabled, isTrue);

      await tester.tap(find.byKey(HobbiesNavTab.explore.key));
      await tester.pumpAndSettle();

      expect(selectedTab, equals(HobbiesNavTab.explore));
    });

    testWidgets(
      '15. Action buttons and card tap are disabled with null callbacks (D03)',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesConnectionsScreen(
              initialConnections: testConnections,
              initialRequests: testRequests,
              // All callbacks null
              onChatTap: null,
              onConnectionTap: null,
              onAcceptRequestTap: null,
              onDeclineRequestTap: null,
              onCancelRequestTap: null,
            ),
          ),
        );

        // 1. Connected Tab: Chat button and Card disabled
        final chatBtnFinder = find.byKey(
          const Key('hobbies_connection_chat_btn_conn_01'),
        );
        expect(chatBtnFinder, findsOneWidget);
        final FilledButton chatBtn = tester.widget<FilledButton>(chatBtnFinder);
        expect(chatBtn.onPressed, isNull);

        final Semantics chatSemantics = tester.widget<Semantics>(
          find
              .ancestor(of: chatBtnFinder, matching: find.byType(Semantics))
              .first,
        );
        expect(chatSemantics.properties.enabled, isFalse);

        final cardFinder = find.byKey(
          const Key('hobbies_connection_card_conn_01'),
        );
        final Semantics cardSemantics = tester.widget<Semantics>(
          find
              .descendant(of: cardFinder, matching: find.byType(Semantics))
              .first,
        );
        expect(cardSemantics.properties.enabled, isFalse);

        // 2. Switch to Received Tab: Accept and Decline buttons disabled
        await tester.tap(find.byKey(const Key('hobbies_connections_tab_1')));
        await tester.pumpAndSettle();

        final acceptBtnFinder = find.byKey(
          const Key('hobbies_connection_accept_btn_req_01'),
        );
        final FilledButton acceptBtn = tester.widget<FilledButton>(
          acceptBtnFinder,
        );
        expect(acceptBtn.onPressed, isNull);

        final Semantics acceptSemantics = tester.widget<Semantics>(
          find
              .ancestor(of: acceptBtnFinder, matching: find.byType(Semantics))
              .first,
        );
        expect(acceptSemantics.properties.enabled, isFalse);

        final declineBtnFinder = find.byKey(
          const Key('hobbies_connection_decline_btn_req_01'),
        );
        final OutlinedButton declineBtn = tester.widget<OutlinedButton>(
          declineBtnFinder,
        );
        expect(declineBtn.onPressed, isNull);

        final Semantics declineSemantics = tester.widget<Semantics>(
          find
              .ancestor(of: declineBtnFinder, matching: find.byType(Semantics))
              .first,
        );
        expect(declineSemantics.properties.enabled, isFalse);

        // 3. Switch to Sent Tab: Cancel Request button disabled
        await tester.tap(find.byKey(const Key('hobbies_connections_tab_2')));
        await tester.pumpAndSettle();

        final cancelBtnFinder = find.byKey(
          const Key('hobbies_connection_cancel_btn_req_02'),
        );
        final OutlinedButton cancelBtn = tester.widget<OutlinedButton>(
          cancelBtnFinder,
        );
        expect(cancelBtn.onPressed, isNull);

        final Semantics cancelSemantics = tester.widget<Semantics>(
          find
              .ancestor(of: cancelBtnFinder, matching: find.byType(Semantics))
              .first,
        );
        expect(cancelSemantics.properties.enabled, isFalse);
      },
    );

    testWidgets(
      '16. Authorized empty data renders truthful empty presentation (D04)',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesConnectionsScreen(
              initialConnections: <HobbiesConnection>[],
              initialRequests: <HobbiesConnectionRequest>[],
            ),
          ),
        );

        // Does NOT render integration pending state when data is authorized empty
        expect(
          find.byKey(const Key('hobbies_connections_pending_state')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_connections_tab_0')),
          findsOneWidget,
        );

        // Tab 0: Empty connections
        expect(
          find.byKey(const Key('hobbies_connections_empty_state')),
          findsOneWidget,
        );
        expect(find.text('No Connections Yet'), findsOneWidget);

        // Tab 1: Empty received requests
        await tester.tap(find.byKey(const Key('hobbies_connections_tab_1')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_connections_received_empty_state')),
          findsOneWidget,
        );
        expect(find.text('No Pending Requests'), findsOneWidget);

        // Tab 2: Empty sent requests
        await tester.tap(find.byKey(const Key('hobbies_connections_tab_2')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_connections_sent_empty_state')),
          findsOneWidget,
        );
        expect(find.text('No Outgoing Requests'), findsOneWidget);
      },
    );

    testWidgets(
      '17. Partial data availability renders truthful tab states without fabricated counts (D04)',
      (WidgetTester tester) async {
        // Connections provided, Requests null
        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesConnectionsScreen(
              initialConnections: testConnections,
              initialRequests: null,
            ),
          ),
        );

        // Connected tab shows cards
        expect(find.text('Arjun Perera'), findsOneWidget);

        // Switch to Received tab (requests unavailable)
        await tester.tap(find.byKey(const Key('hobbies_connections_tab_1')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const Key(
              'hobbies_connections_received_requests_unavailable_state',
            ),
          ),
          findsOneWidget,
        );
        expect(find.text('Received Requests Service Pending'), findsOneWidget);
        expect(
          find.byKey(const Key('hobbies_connections_received_empty_state')),
          findsNothing,
        );

        // Switch to Sent tab (requests unavailable)
        await tester.tap(find.byKey(const Key('hobbies_connections_tab_2')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const Key('hobbies_connections_sent_requests_unavailable_state'),
          ),
          findsOneWidget,
        );
        expect(find.text('Sent Requests Service Pending'), findsOneWidget);
        expect(
          find.byKey(const Key('hobbies_connections_sent_empty_state')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '18. Action button taps do not cause optimistic relationship mutations (P-05)',
      (WidgetTester tester) async {
        String? tappedChatUser;
        String? acceptedReq;

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesConnectionsScreen(
              initialConnections: testConnections,
              initialRequests: testRequests,
              onChatTap: (connection) => tappedChatUser = connection.userId,
              onAcceptRequestTap: (id) => acceptedReq = id,
            ),
          ),
        );

        // Tap chat
        await tester.tap(
          find.byKey(const Key('hobbies_connection_chat_btn_conn_01')),
        );
        await tester.pumpAndSettle();
        expect(tappedChatUser, equals('user_01'));
        // Profile remains in tree without mutation
        expect(find.text('Arjun Perera'), findsOneWidget);

        // Tap accept on Received
        await tester.tap(find.byKey(const Key('hobbies_connections_tab_1')));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('hobbies_connection_accept_btn_req_01')),
        );
        await tester.pumpAndSettle();
        expect(acceptedReq, equals('req_01'));
        // Request remains in tree without fake optimistic disappearance
        expect(find.text('Tharushi Fernando'), findsOneWidget);
      },
    );

    testWidgets(
      '19. Reactive withdrawal of requests immediately purges cards (fail-closed)',
      (WidgetTester tester) async {
        List<HobbiesConnectionRequest>? dynamicRequests = testRequests;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                home: Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        key: const Key('withdraw_requests_btn'),
                        onPressed: () => setState(() => dynamicRequests = null),
                        child: const Text('Withdraw Requests'),
                      ),
                      Expanded(
                        child: HobbiesConnectionsScreen(
                          initialConnections: testConnections,
                          initialRequests: dynamicRequests,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );

        // Go to Received tab
        await tester.tap(find.byKey(const Key('hobbies_connections_tab_1')));
        await tester.pumpAndSettle();
        expect(find.text('Tharushi Fernando'), findsOneWidget);

        // Withdraw requests
        await tester.tap(find.byKey(const Key('withdraw_requests_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Tharushi Fernando'), findsNothing);
        expect(
          find.byKey(
            const Key(
              'hobbies_connections_received_requests_unavailable_state',
            ),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '20. Responsive compact viewport regression renders empty states without overflow (D05)',
      (WidgetTester tester) async {
        final viewports = [
          const Size(320, 568),
          const Size(390, 844),
          const Size(412, 915),
        ];

        for (final vp in viewports) {
          tester.view.physicalSize = Size(vp.width * 2, vp.height * 2);
          tester.view.devicePixelRatio = 2.0;

          await tester.pumpWidget(
            MaterialApp(
              theme: HobbiesTheme.lightTheme,
              home: HobbiesConnectionsScreen(
                key: ValueKey('connections_screen_${vp.width}_${vp.height}'),
                initialConnections: const [],
                initialRequests: const [],
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Zero RenderFlex overflow on Connected tab
          expect(
            tester.takeException(),
            isNull,
            reason:
                'RenderFlex overflow detected on Connected tab at ${vp.width}x${vp.height}',
          );

          // Tab 0: Connected empty state
          expect(
            find.byKey(const Key('hobbies_connections_empty_state')),
            findsOneWidget,
          );
          expect(find.text('No Connections Yet'), findsOneWidget);
          expect(
            find.text(
              'Discover fellow hobbyists and connect to share moments.',
            ),
            findsOneWidget,
          );

          // Tab 1: Received empty state
          await tester.tap(find.byKey(const Key('hobbies_connections_tab_1')));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason:
                'RenderFlex overflow detected on Received tab at ${vp.width}x${vp.height}',
          );
          expect(
            find.byKey(const Key('hobbies_connections_received_empty_state')),
            findsOneWidget,
          );
          expect(find.text('No Pending Requests'), findsOneWidget);

          // Tab 2: Sent empty state
          await tester.tap(find.byKey(const Key('hobbies_connections_tab_2')));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason:
                'RenderFlex overflow detected on Sent tab at ${vp.width}x${vp.height}',
          );
          expect(
            find.byKey(const Key('hobbies_connections_sent_empty_state')),
            findsOneWidget,
          );
          expect(find.text('No Outgoing Requests'), findsOneWidget);
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );
  });
}
