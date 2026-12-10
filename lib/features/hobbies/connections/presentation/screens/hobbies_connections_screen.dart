import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../../presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../../domain/entities/hobbies_connection.dart';
import '../../domain/entities/hobbies_connection_request.dart';
import '../widgets/hobbies_connection_card.dart';
import '../widgets/hobbies_connections_tab_selector.dart';

/// Presentation state options for [HobbiesConnectionsScreen].
enum HobbiesConnectionsState {
  /// Screen data is available and ready for presentation.
  ready,

  /// Screen is in an asynchronous loading state.
  loading,

  /// Error state displaying message and retry action.
  error,

  /// Access denied when user discovery or module permission is restricted.
  accessDenied,
}

/// Standalone Hobbies Connections Screen (CF-05, BRD v2.4-R1).
///
/// Features:
/// 1. Top header with back button and module identity.
/// 2. Segmented tab selector: Connected, Received, and Sent.
/// 3. Dynamic search input within the Connected tab.
/// 4. Complete presentation states: ready, loading, error, accessDenied, and empty.
/// 5. Truthful integration-pending view when connection services are dormant.
/// 6. Decoupled navigation and action callbacks without fake local mutations.
/// 7. Responsive layouts across 320dp, 390dp, and 412dp viewports.
class HobbiesConnectionsScreen extends StatefulWidget {
  /// Initial mutual connections list. If omitted or null, no connections are shown
  /// (fail-closed integration pending / empty state).
  final List<HobbiesConnection>? initialConnections;

  /// Initial connection requests list (incoming and outgoing).
  final List<HobbiesConnectionRequest>? initialRequests;

  /// Overall presentation state of the screen.
  final HobbiesConnectionsState state;

  /// Optional error message to display in an error state.
  final String? errorMessage;

  /// Callback to retry loading on error.
  final VoidCallback? onRetry;

  /// Callback when user taps back navigation button.
  final VoidCallback? onBackTap;

  /// Callback when user selects a bottom navigation destination.
  final ValueChanged<HobbiesNavTab>? onTabSelected;

  /// Current tab for the bottom navigation bar (defaults to home).
  final HobbiesNavTab currentTab;

  /// Set of available/enabled navigation destinations for [HobbiesBottomNavBar].
  final Set<HobbiesNavTab> availableNavTabs;

  /// Callback when user selects a connection card.
  final ValueChanged<String>? onConnectionTap;

  /// Callback when user activates chat for a connection.
  final ValueChanged<String>? onChatTap;

  /// Callback when user accepts an incoming connection request.
  final ValueChanged<String>? onAcceptRequestTap;

  /// Callback when user declines an incoming connection request.
  final ValueChanged<String>? onDeclineRequestTap;

  /// Callback when user cancels an outgoing connection request.
  final ValueChanged<String>? onCancelRequestTap;

  /// Sample mock connections strictly restricted to test fixtures and preview contexts.
  static const List<HobbiesConnection> samplePreviewConnections = [
    HobbiesConnection(
      id: 'hobbies_conn_01',
      userId: 'user_arjun_01',
      displayName: 'Arjun Perera',
      primaryHobby: 'Photography',
      city: 'Colombo',
      bio: 'Analog photography enthusiast capturing daily urban moments.',
      mutualInterests: ['Landscape', 'Street'],
      isVerified: true,
      lastMessageSnippet: 'Great workshop yesterday!',
    ),
    HobbiesConnection(
      id: 'hobbies_conn_02',
      userId: 'user_nivetha_02',
      displayName: 'Nivetha Raj',
      primaryHobby: 'Hiking',
      city: 'Kandy',
      bio: 'Exploring mountain trails and highland nature reserves.',
      mutualInterests: ['Trails', 'Outdoors'],
      isVerified: true,
      lastMessageSnippet: 'Are you heading to the ridge trail?',
    ),
    HobbiesConnection(
      id: 'hobbies_conn_03',
      userId: 'user_dilan_03',
      displayName: 'Dilan Silva',
      primaryHobby: 'Pottery',
      city: 'Galle',
      bio: 'Working with terracotta and stoneware in southern coast studios.',
      mutualInterests: ['Ceramics'],
      isVerified: false,
    ),
  ];

  /// Sample mock requests strictly restricted to test fixtures and preview contexts.
  static const List<HobbiesConnectionRequest> samplePreviewRequests = [
    HobbiesConnectionRequest(
      id: 'hobbies_req_01',
      userId: 'user_tharushi_04',
      displayName: 'Tharushi Fernando',
      primaryHobby: 'Painting',
      city: 'Colombo',
      bio: 'Expressive watercolor studies inspired by tropical flora.',
      mutualInterests: ['Watercolor'],
      isVerified: true,
      direction: HobbiesConnectionRequestDirection.incoming,
    ),
    HobbiesConnectionRequest(
      id: 'hobbies_req_02',
      userId: 'user_marcus_05',
      displayName: 'Marcus Lee',
      primaryHobby: 'Chess',
      city: 'Negombo',
      bio: 'Rapid chess player enjoying weekend community tournaments.',
      mutualInterests: ['Rapid'],
      isVerified: false,
      direction: HobbiesConnectionRequestDirection.outgoing,
    ),
  ];

  const HobbiesConnectionsScreen({
    super.key,
    this.initialConnections,
    this.initialRequests,
    this.state = HobbiesConnectionsState.ready,
    this.errorMessage,
    this.onRetry,
    this.onBackTap,
    this.onTabSelected,
    this.currentTab = HobbiesNavTab.home,
    this.availableNavTabs = const <HobbiesNavTab>{
      HobbiesNavTab.home,
      HobbiesNavTab.explore,
    },
    this.onConnectionTap,
    this.onChatTap,
    this.onAcceptRequestTap,
    this.onDeclineRequestTap,
    this.onCancelRequestTap,
  });

  @override
  State<HobbiesConnectionsScreen> createState() =>
      _HobbiesConnectionsScreenState();
}

class _HobbiesConnectionsScreenState extends State<HobbiesConnectionsScreen> {
  late final TextEditingController _searchController;
  List<HobbiesConnection>? _connections;
  List<HobbiesConnectionRequest>? _requests;
  int _selectedTabIndex = 0; // 0 = Connected, 1 = Received, 2 = Sent
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _connections = widget.initialConnections;
    _requests = widget.initialRequests;
  }

  @override
  void didUpdateWidget(HobbiesConnectionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialConnections != oldWidget.initialConnections) {
      _connections = widget.initialConnections;
    }
    if (widget.initialRequests != oldWidget.initialRequests) {
      _requests = widget.initialRequests;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _isConnectionsAvailable => _connections != null;
  bool get _isRequestsAvailable => _requests != null;
  bool get _isAnyDataAvailable =>
      _isConnectionsAvailable || _isRequestsAvailable;

  List<HobbiesConnection> get _filteredConnections {
    if (_connections == null) return const <HobbiesConnection>[];
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) {
      return _connections!;
    }
    return _connections!.where((conn) {
      return conn.displayName.toLowerCase().contains(query) ||
          conn.primaryHobby.toLowerCase().contains(query) ||
          conn.city.toLowerCase().contains(query);
    }).toList();
  }

  List<HobbiesConnectionRequest> get _incomingRequests {
    if (_requests == null) return const <HobbiesConnectionRequest>[];
    return _requests!
        .where((r) => r.direction == HobbiesConnectionRequestDirection.incoming)
        .toList();
  }

  List<HobbiesConnectionRequest> get _outgoingRequests {
    if (_requests == null) return const <HobbiesConnectionRequest>[];
    return _requests!
        .where((r) => r.direction == HobbiesConnectionRequestDirection.outgoing)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      bottomNavigationBar: HobbiesBottomNavBar(
        currentTab: widget.currentTab,
        onTabSelected: widget.onTabSelected,
        availableTabs: widget.availableNavTabs,
      ),
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: <Widget>[
            _buildHeader(context),
            Expanded(child: _buildBodyByState(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
      child: Row(
        children: <Widget>[
          Semantics(
            label: 'Back to Hobbies Home',
            button: true,
            child: IconButton(
              key: const Key('hobbies_connections_back_button'),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: HobbiesTheme.textDark,
                size: 24.0,
              ),
              onPressed:
                  widget.onBackTap ?? () => Navigator.of(context).maybePop(),
              splashRadius: 22.0,
            ),
          ),
          const SizedBox(width: 8.0),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Connections & Requests',
                  style: TextStyle(
                    fontSize: 20.0,
                    fontWeight: FontWeight.w800,
                    color: HobbiesTheme.textDark,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  'Manage your connections and creator invitations',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyByState(BuildContext context) {
    switch (widget.state) {
      case HobbiesConnectionsState.loading:
        return _buildLoadingSkeleton();
      case HobbiesConnectionsState.error:
        return _buildErrorState();
      case HobbiesConnectionsState.accessDenied:
        return _buildAccessDeniedState();
      case HobbiesConnectionsState.ready:
        return _buildReadyContent();
    }
  }

  Widget _buildReadyContent() {
    // Truthful integration-pending state when both connection data sources are unavailable
    if (!_isAnyDataAvailable) {
      return _buildIntegrationPendingState();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: <Widget>[
          const SizedBox(height: 8.0),
          HobbiesConnectionsTabSelector(
            selectedIndex: _selectedTabIndex,
            onTabChanged: (index) => setState(() => _selectedTabIndex = index),
            connectedCount: _connections?.length,
            receivedCount: _isRequestsAvailable
                ? _incomingRequests.length
                : null,
            sentCount: _isRequestsAvailable ? _outgoingRequests.length : null,
          ),
          const SizedBox(height: 12.0),
          if (_selectedTabIndex == 0 && _isConnectionsAvailable) ...[
            _buildSearchBar(),
            const SizedBox(height: 12.0),
          ],
          Expanded(child: _buildActiveTabContent()),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48.0,
      decoration: BoxDecoration(
        color: HobbiesTheme.cardSurface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.search_rounded,
            size: 20.0,
            color: HobbiesTheme.textSecondary,
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: TextField(
              key: const Key('hobbies_connections_search_input'),
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              style: const TextStyle(
                fontSize: 13.5,
                color: HobbiesTheme.textDark,
              ),
              decoration: const InputDecoration(
                hintText: 'Search connections by name or hobby...',
                hintStyle: TextStyle(
                  fontSize: 13.0,
                  color: HobbiesTheme.textSecondary,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            Semantics(
              button: true,
              label: 'Clear search query',
              child: IconButton(
                key: const Key('hobbies_connections_search_clear_button'),
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18.0,
                  color: HobbiesTheme.textSecondary,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                splashRadius: 18.0,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActiveTabContent() {
    switch (_selectedTabIndex) {
      case 0:
        return _buildConnectedTab();
      case 1:
        return _buildReceivedTab();
      case 2:
        return _buildSentTab();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildConnectedTab() {
    if (!_isConnectionsAvailable) {
      return _buildTabUnavailableState('Connections');
    }

    final filtered = _filteredConnections;

    if (filtered.isEmpty) {
      if (_searchQuery.isNotEmpty) {
        return _buildScrollablePlaceholder(
          key: const Key('hobbies_connections_no_results'),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.search_off_rounded,
                size: 40.0,
                color: HobbiesTheme.textSecondary,
              ),
              SizedBox(height: 12.0),
              Text(
                'No Connections Found',
                style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w700,
                  color: HobbiesTheme.textDark,
                ),
              ),
              SizedBox(height: 6.0),
              Text(
                'Try searching with different keywords.',
                style: TextStyle(
                  fontSize: 13.0,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            ],
          ),
        );
      }
      return _buildScrollablePlaceholder(
        key: const Key('hobbies_connections_empty_state'),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.people_outline_rounded,
              size: 40.0,
              color: Color(0xFF0F766E),
            ),
            SizedBox(height: 12.0),
            Text(
              'No Connections Yet',
              style: TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.w700,
                color: HobbiesTheme.textDark,
              ),
            ),
            SizedBox(height: 6.0),
            Text(
              'Discover fellow hobbyists and connect to share moments.',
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

    return ListView.builder(
      key: const Key('hobbies_connections_list'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.only(bottom: 24.0),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final conn = filtered[index];
        final bool isCardInteractive = widget.onConnectionTap != null;
        final bool isChatEnabled = widget.onChatTap != null;

        return HobbiesConnectionCard(
          key: Key('hobbies_connection_card_${conn.id}'),
          userId: conn.userId,
          displayName: conn.displayName,
          primaryHobby: conn.primaryHobby,
          city: conn.city,
          bio: conn.bio,
          isVerified: conn.isVerified,
          mutualInterests: conn.mutualInterests,
          lastMessageSnippet: conn.lastMessageSnippet,
          onTap: isCardInteractive
              ? () => widget.onConnectionTap!(conn.userId)
              : null,
          primaryAction: Semantics(
            button: true,
            enabled: isChatEnabled,
            label: 'Chat with ${conn.displayName}',
            child: FilledButton.icon(
              key: Key('hobbies_connection_chat_btn_${conn.id}'),
              onPressed: isChatEnabled
                  ? () => widget.onChatTap!(conn.userId)
                  : null,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 14.0),
              label: const Text(
                'Chat',
                style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF064E3B),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFE2E8F0),
                disabledForegroundColor: const Color(0xFF94A3B8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14.0,
                  vertical: 8.0,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildReceivedTab() {
    if (!_isRequestsAvailable) {
      return _buildTabUnavailableState('Received Requests');
    }

    final incoming = _incomingRequests;

    if (incoming.isEmpty) {
      return _buildScrollablePlaceholder(
        key: const Key('hobbies_connections_received_empty_state'),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.inbox_outlined, size: 40.0, color: Color(0xFF0F766E)),
            SizedBox(height: 12.0),
            Text(
              'No Pending Requests',
              style: TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.w700,
                color: HobbiesTheme.textDark,
              ),
            ),
            SizedBox(height: 6.0),
            Text(
              'When other creators ask to connect with you, they will appear here.',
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

    return ListView.builder(
      key: const Key('hobbies_connections_received_list'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.only(bottom: 24.0),
      itemCount: incoming.length,
      itemBuilder: (context, index) {
        final req = incoming[index];
        final bool isCardInteractive = widget.onConnectionTap != null;
        final bool isDeclineEnabled = widget.onDeclineRequestTap != null;
        final bool isAcceptEnabled = widget.onAcceptRequestTap != null;

        return HobbiesConnectionCard(
          key: Key('hobbies_connection_card_${req.id}'),
          userId: req.userId,
          displayName: req.displayName,
          primaryHobby: req.primaryHobby,
          city: req.city,
          bio: req.bio,
          isVerified: req.isVerified,
          mutualInterests: req.mutualInterests,
          onTap: isCardInteractive
              ? () => widget.onConnectionTap!(req.userId)
              : null,
          secondaryAction: Semantics(
            button: true,
            enabled: isDeclineEnabled,
            label: 'Decline request from ${req.displayName}',
            child: OutlinedButton(
              key: Key('hobbies_connection_decline_btn_${req.id}'),
              onPressed: isDeclineEnabled
                  ? () => widget.onDeclineRequestTap!(req.id)
                  : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                disabledForegroundColor: const Color(0xFF94A3B8),
                side: BorderSide(
                  color: isDeclineEnabled
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFFE2E8F0).withValues(alpha: 0.5),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 8.0,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
              child: const Text('Decline', style: TextStyle(fontSize: 12.0)),
            ),
          ),
          primaryAction: Semantics(
            button: true,
            enabled: isAcceptEnabled,
            label: 'Accept request from ${req.displayName}',
            child: FilledButton(
              key: Key('hobbies_connection_accept_btn_${req.id}'),
              onPressed: isAcceptEnabled
                  ? () => widget.onAcceptRequestTap!(req.id)
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF064E3B),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFE2E8F0),
                disabledForegroundColor: const Color(0xFF94A3B8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
              child: const Text(
                'Accept',
                style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSentTab() {
    if (!_isRequestsAvailable) {
      return _buildTabUnavailableState('Sent Requests');
    }

    final outgoing = _outgoingRequests;

    if (outgoing.isEmpty) {
      return _buildScrollablePlaceholder(
        key: const Key('hobbies_connections_sent_empty_state'),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.send_outlined, size: 40.0, color: Color(0xFF0F766E)),
            SizedBox(height: 12.0),
            Text(
              'No Outgoing Requests',
              style: TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.w700,
                color: HobbiesTheme.textDark,
              ),
            ),
            SizedBox(height: 6.0),
            Text(
              'You do not have any pending connection requests waiting for response.',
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

    return ListView.builder(
      key: const Key('hobbies_connections_sent_list'),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.only(bottom: 24.0),
      itemCount: outgoing.length,
      itemBuilder: (context, index) {
        final req = outgoing[index];
        final bool isCardInteractive = widget.onConnectionTap != null;
        final bool isCancelEnabled = widget.onCancelRequestTap != null;

        return HobbiesConnectionCard(
          key: Key('hobbies_connection_card_${req.id}'),
          userId: req.userId,
          displayName: req.displayName,
          primaryHobby: req.primaryHobby,
          city: req.city,
          bio: req.bio,
          isVerified: req.isVerified,
          mutualInterests: req.mutualInterests,
          onTap: isCardInteractive
              ? () => widget.onConnectionTap!(req.userId)
              : null,
          primaryAction: Semantics(
            button: true,
            enabled: isCancelEnabled,
            label: 'Cancel request to ${req.displayName}',
            child: OutlinedButton.icon(
              key: Key('hobbies_connection_cancel_btn_${req.id}'),
              onPressed: isCancelEnabled
                  ? () => widget.onCancelRequestTap!(req.id)
                  : null,
              icon: const Icon(Icons.close_rounded, size: 14.0),
              label: const Text(
                'Cancel Request',
                style: TextStyle(fontSize: 12.0),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: HobbiesTheme.textSecondary,
                disabledForegroundColor: const Color(0xFF94A3B8),
                side: BorderSide(
                  color: isCancelEnabled
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFFE2E8F0).withValues(alpha: 0.5),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 8.0,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildScrollablePlaceholder({
    required Key key,
    required Widget child,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          key: key,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(padding: const EdgeInsets.all(24.0), child: child),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabUnavailableState(String title) {
    final String keyPrefix = title.toLowerCase().replaceAll(' ', '_');
    return _buildScrollablePlaceholder(
      key: Key('hobbies_connections_${keyPrefix}_unavailable_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56.0,
            height: 56.0,
            decoration: const BoxDecoration(
              color: Color(0xFFE6FAF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.sync_problem_rounded,
              color: Color(0xFF0F766E),
              size: 28.0,
            ),
          ),
          const SizedBox(height: 14.0),
          Text(
            '$title Service Pending',
            style: const TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Authorized $title data is currently unavailable. Please check back later.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.0,
              color: HobbiesTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntegrationPendingState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_connections_pending_state'),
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
              Icons.people_outline_rounded,
              color: Color(0xFF0F766E),
              size: 32.0,
            ),
          ),
          const SizedBox(height: 16.0),
          const Text(
            'Connections are unavailable',
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Your Hobbies connections will appear when this service is ready. Please check back later.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.0, color: HobbiesTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return ListView.builder(
      key: const Key('hobbies_connections_loading_skeleton'),
      padding: const EdgeInsets.all(16.0),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12.0),
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.0),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 48.0,
                height: 48.0,
                decoration: const BoxDecoration(
                  color: Color(0xFFE2E8F0),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 120.0,
                      height: 14.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    Container(
                      width: 80.0,
                      height: 10.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_connections_error_banner'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 40.0,
          ),
          const SizedBox(height: 12.0),
          Text(
            widget.errorMessage ?? 'Unable to load connections',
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
              key: const Key('hobbies_connections_retry_button'),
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
      key: const Key('hobbies_connections_access_denied'),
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
            'Connections Access Restricted',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6.0),
          Text(
            'Community connections are currently restricted for your profile.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
