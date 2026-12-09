import 'package:flutter/material.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import '../dependencies/registrations/social/social_dependencies.dart';
import '../router/routes/social/social_router.dart';
import '../router/routes/social/social_routes.dart';

/// A Social-only navigator that owns its transport and private session scope.
class SocialModuleEntry extends StatefulWidget {
  const SocialModuleEntry(
      {super.key, required this.controller, required this.owner});

  final SessionController controller;
  final BackendSession owner;

  @override
  State<SocialModuleEntry> createState() => _SocialModuleEntryState();
}

class _SocialModuleEntryState extends State<SocialModuleEntry> {
  AndrilApiClient? _api;
  SocialDependenciesScope? _scope;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _authorize();
  }

  Future<void> _authorize() async {
    _scope?.dispose();
    _scope = null;
    _api?.close();
    _api = null;
    try {
      final config = AppConfig.fromEnvironment();
      final client = AndrilApiClient(config, widget.controller);
      _api = client;
      // This route verifies confirmed identity and an active eligible Social
      // profile inside the backend authorization transaction.
      final response = await client.requestSocial(
        SocialEndpoint.sentLikes,
        widget.owner,
        query: {'limit': '1'},
      );
      if (!mounted || widget.controller.backendSession != widget.owner) return;
      if (response['items'] is! List<Object?> ||
          !response.containsKey('nextCursor')) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      _scope = SocialDependenciesScope(
        sessionController: widget.controller,
        accessEvidence: SocialAccessEvidence.authorized(
          userId: widget.owner.subject,
          sessionEpoch: widget.owner.epoch,
        ),
        apiClient: client,
        appConfig: config,
      );
    } catch (_) {
      // A failed or stale eligibility check leaves the private navigator unavailable.
      _api?.close();
      _api = null;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _scope?.dispose();
    _api?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = _scope;
    if (scope != null && !scope.isDisposed) {
      return Navigator(
        initialRoute: SocialRoutes.home,
        onGenerateInitialRoutes: (_, route) => [
          SocialRouter(scope: scope)
              .onGenerateRoute(RouteSettings(name: route)),
        ],
        onGenerateRoute: SocialRouter(scope: scope).onGenerateRoute,
      );
    }
    return Scaffold(
      body: Center(
        child: _loading
            ? const CircularProgressIndicator(
                semanticsLabel: 'Checking Social access')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Social access is currently unavailable.'),
                  TextButton(
                    onPressed: () {
                      setState(() => _loading = true);
                      _authorize();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
      ),
    );
  }
}
