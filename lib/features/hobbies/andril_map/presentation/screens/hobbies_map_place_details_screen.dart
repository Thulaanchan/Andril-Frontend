import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_map_attraction.dart';
import '../../domain/policies/hobbies_map_contribution_policy.dart';
import '../widgets/hobbies_map_dialogs.dart';

/// Andril Map Place Details Screen (HOB-02 / H29).
///
/// Privacy & Reward Rules:
/// - Displays ONLY approved community photos (`approvedPhotoUrls`).
/// - Enforces <= 100m proximity barrier (`HobbiesMapOutsideProximityDialog`)
///   and <= 30m GPS accuracy barrier before launching live camera capture.
/// - Explicitly states Flight Points are granted ONLY after admin approval,
///   never upon submission.
class HobbiesMapPlaceDetailsScreen extends StatelessWidget {
  final HobbiesMapAttraction? attraction;
  final double? gpsAccuracyMeters;
  final bool isCameraPermissionGranted;
  final bool isAlreadyRewardedForPlace;
  final VoidCallback? onStartLiveCapture;

  /// Device capture performs permission and fresh GPS checks in the camera route.
  final bool useDeviceCaptureFlow;
  final VoidCallback? onBackTap;

  const HobbiesMapPlaceDetailsScreen({
    super.key,
    required this.attraction,
    this.gpsAccuracyMeters,
    this.isCameraPermissionGranted = false,
    this.isAlreadyRewardedForPlace = false,
    this.onStartLiveCapture,
    this.useDeviceCaptureFlow = false,
    this.onBackTap,
  });

  void _handleContributeTap(BuildContext context, HobbiesMapAttraction place) {
    if (useDeviceCaptureFlow) {
      onStartLiveCapture?.call();
      return;
    }
    final HobbiesMapEligibilityResult eligibility =
        HobbiesMapContributionPolicy.evaluateEligibility(
      distanceMeters: place.distanceMeters,
      accuracyMeters: gpsAccuracyMeters,
      isCameraPermissionGranted: isCameraPermissionGranted,
      isAlreadyRewardedForPlace: isAlreadyRewardedForPlace,
    );

    if (!eligibility.isCameraPermissionGranted) {
      showDialog<void>(
        context: context,
        builder: (_) => const HobbiesMapCameraPermissionDialog(),
      );
      return;
    }
    if (!eligibility.isGpsAccuracyValid) {
      showDialog<void>(
        context: context,
        builder: (_) => HobbiesMapGpsAccuracyDialog(
          currentAccuracyMeters: gpsAccuracyMeters ?? 50.0,
        ),
      );
      return;
    }
    if (!eligibility.isProximityValid) {
      showDialog<void>(
        context: context,
        builder: (_) => HobbiesMapOutsideProximityDialog(
          distanceMeters: place.distanceMeters ?? 250.0,
          attractionName: place.name,
        ),
      );
      return;
    }
    if (eligibility.isDuplicateReward) {
      showDialog<void>(
        context: context,
        builder: (_) => HobbiesMapAlreadyRewardedDialog(
          attractionName: place.name,
          onContinueAnyway: onStartLiveCapture,
        ),
      );
      return;
    }
    onStartLiveCapture?.call();
  }

  @override
  Widget build(BuildContext context) {
    final HobbiesMapAttraction? place = attraction;
    if (place == null) {
      return const AndrilHobbiesScaffold(
        title: 'Place Details',
        showWave: true,
        body: Center(
          key: Key('hobbies_map_place_unavailable'),
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Attraction details are currently unavailable.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final bool inRange = place.isWithin100mProximity;
    final int expectedPoints = place.isFirstExplorerRewardAvailable
        ? HobbiesMapContributionPolicy.combinedFirstExplorerFlightPoints
        : HobbiesMapContributionPolicy.baseApprovalFlightPoints;

    return AndrilHobbiesScaffold(
      title: 'Place Details',
      showWave: true,
      body: Column(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Approved Photos Placeholder / Carousel Card
                  Container(
                    key: const Key('hobbies_map_approved_photos_section'),
                    height: 180.0,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1FAE5),
                      borderRadius: BorderRadius.circular(18.0),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.photo_camera_back_outlined,
                            size: 40.0,
                            color: Color(0xFF064E3B),
                          ),
                          const SizedBox(height: 8.0),
                          Text(
                            place.approvedPhotoUrls.isEmpty
                                ? 'No approved community photos yet'
                                : '${place.approvedPhotoUrls.length} approved community photo(s)',
                            style: const TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF064E3B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  Wrap(
                    spacing: 8.0,
                    runSpacing: 6.0,
                    children: <Widget>[
                      Chip(label: Text(place.category)),
                      Chip(
                        label: Text(
                          place.distanceMeters != null
                              ? '${place.distanceMeters!.round()}m • ${inRange ? 'In Proximity (<= 100m)' : 'Outside 100m'}'
                              : 'Distance Unavailable',
                        ),
                        backgroundColor: inRange
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF3C7),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10.0),
                  Text(
                    place.name,
                    style: const TextStyle(
                      fontSize: 21.0,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    place.description,
                    style: const TextStyle(
                      fontSize: 14.0,
                      color: HobbiesTheme.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  Container(
                    key: const Key('hobbies_map_approval_policy_notice'),
                    padding: const EdgeInsets.all(14.0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14.0),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.verified_outlined,
                          size: 20.0,
                          color: HobbiesColors.primary,
                        ),
                        SizedBox(width: 10.0),
                        Expanded(
                          child: Text(
                            'Requires 1 fresh in-app camera photo within 100m (GPS <= 30m, 120s window). '
                            'Flight Points are granted only after admin approval, never immediately on submission.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: HobbiesTheme.textDark,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const Key('hobbies_map_contribute_btn'),
                  onPressed: onStartLiveCapture == null
                      ? null
                      : () => _handleContributeTap(context, place),
                  icon: const Icon(Icons.camera_alt_rounded),
                  label: Text(
                    onStartLiveCapture == null
                        ? 'Contribution Integration Pending'
                        : 'Contribute Photo (+$expectedPoints FP on Approval)',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
