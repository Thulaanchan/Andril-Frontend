import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:flutter/material.dart';

import '../../../connections/data/repositories/http_hobbies_community_repository.dart';
import '../../../presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../../domain/entities/hobbies_discovery_person.dart';
import '../screens/hobbies_people_discovery_screen.dart';

/// Route-owned wrapper connecting [HobbiesPeopleDiscoveryScreen] to
/// [HttpHobbiesCommunityRepository.discoverPeople] (`GET /api/v1/hobbies/people`).
class HobbiesPeopleDiscoveryRouteEntry extends StatefulWidget {
  const HobbiesPeopleDiscoveryRouteEntry({
    super.key,
    required this.repositoryBuilder,
    required this.onPersonTap,
    required this.onConnectionsTap,
    this.onClubsTap,
    required this.onBackTap,
    required this.onTabSelected,
    required this.availableNavTabs,
  });

  final HttpHobbiesCommunityRepository Function()? repositoryBuilder;
  final ValueChanged<String> onPersonTap;
  final VoidCallback onConnectionsTap;
  final VoidCallback? onClubsTap;
  final VoidCallback onBackTap;
  final ValueChanged<HobbiesNavTab> onTabSelected;
  final Set<HobbiesNavTab> availableNavTabs;

  @override
  State<HobbiesPeopleDiscoveryRouteEntry> createState() =>
      _HobbiesPeopleDiscoveryRouteEntryState();
}

class _HobbiesPeopleDiscoveryRouteEntryState
    extends State<HobbiesPeopleDiscoveryRouteEntry> {
  List<HobbiesDiscoveryPerson>? _people;
  final Set<String> _connecting = {};
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final builder = widget.repositoryBuilder;
    if (builder == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Discovery is unavailable.';
      });
      return;
    }
    try {
      final repo = builder();
      final people = await repo.discoverPeople();
      if (!mounted) return;
      setState(() {
        _people = people
            .map(
              (p) => HobbiesDiscoveryPerson(
                id: p.profileId,
                displayName: p.displayName,
                primaryHobby: p.activityStyle ?? 'Hobbies',
                interests: p.interests,
                city: '',
                bio: '',
                isVerified: false,
              ),
            )
            .toList(growable: false);
        _isLoading = false;
      });
    } on HandoffFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = failure.issue == HandoffIssue.forbidden
            ? 'Access denied for Hobbies discovery.'
            : 'Unable to load Hobbies discovery.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load Hobbies discovery.';
      });
    }
  }

  Future<void> _connect(String targetProfileId) async {
    final builder = widget.repositoryBuilder;
    if (builder == null || _connecting.contains(targetProfileId)) return;
    _connecting.add(targetProfileId);
    try {
      final response = await builder().requestConnection(targetProfileId);
      if (!mounted) return;
      final accepted =
          response['status'] == 2 || response['status'] == 'Accepted';
      final pending =
          (response['status'] == 1 || response['status'] == 'Pending') &&
          response['isRequester'] == true;
      setState(() {
        _people = _people
            ?.map(
              (person) => person.id == targetProfileId
                  ? person.copyWith(
                      isConnected: accepted,
                      isPendingOutgoing: pending,
                    )
                  : person,
            )
            .toList(growable: false);
      });
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              accepted
                  ? 'Connection confirmed.'
                  : pending
                  ? 'Connection request sent.'
                  : 'Check your incoming connection requests.',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Unable to send connection request.')),
        );
    } finally {
      _connecting.remove(targetProfileId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return HobbiesPeopleDiscoveryScreen(
      initialPeople: _people,
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      onRetry: _load,
      onPersonTap: widget.onPersonTap,
      onConnectTap: _connect,
      onConnectionsTap: widget.onConnectionsTap,
      onClubsTap: widget.onClubsTap,
      supportsLocationFilter: false,
      supportsVerificationFilter: false,
      onBackTap: widget.onBackTap,
      onTabSelected: widget.onTabSelected,
      availableNavTabs: widget.availableNavTabs,
    );
  }
}
