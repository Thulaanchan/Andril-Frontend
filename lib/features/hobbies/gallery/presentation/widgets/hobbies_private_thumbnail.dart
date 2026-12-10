import 'dart:async';
import 'package:flutter/material.dart';

import '../../data/datasources/http_hobbies_gallery_data_source.dart';

/// A volatile access grant belongs to this visible owner thumbnail, never to
/// metadata. Revocation, expiry, replacement and disposal remove its image.
class HobbiesPrivateThumbnail extends StatefulWidget {
  const HobbiesPrivateThumbnail({
    super.key,
    required this.mediaId,
    required this.readGrant,
    required this.changes,
    required this.isAuthorized,
    this.imageBuilder,
  });
  final String mediaId;
  final Future<HobbiesGalleryAccessGrant> Function(String) readGrant;
  final Listenable changes;
  final bool Function() isAuthorized;
  final Widget Function(BuildContext, String)? imageBuilder;

  @override
  State<HobbiesPrivateThumbnail> createState() => _ThumbnailState();
}

class _ThumbnailState extends State<HobbiesPrivateThumbnail> {
  HobbiesGalleryAccessGrant? _grant;
  Timer? _expiry;
  bool _loading = true;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    widget.changes.addListener(_check);
    _load();
  }

  void _clear() {
    _expiry?.cancel();
    final grant = _grant;
    _grant = null;
    if (grant != null) unawaited(NetworkImage(grant.url).evict());
  }

  void _check() {
    if (!widget.isAuthorized() && mounted) {
      _request++;
      _clear();
      setState(() => _loading = false);
    }
  }

  Future<void> _load() async {
    final request = ++_request;
    _clear();
    if (!widget.isAuthorized()) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final grant = await widget.readGrant(widget.mediaId);
      if (!mounted || request != _request || !widget.isAuthorized()) return;
      if (!grant.expiresAtUtc.isAfter(DateTime.now().toUtc())) return;
      setState(() => _grant = grant);
      _expiry = Timer(
        grant.expiresAtUtc.difference(DateTime.now().toUtc()),
        () {
          if (mounted) setState(_clear);
        },
      );
    } catch (_) {
      // Do not expose URL, token or provider diagnostics.
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  @override
  void didUpdateWidget(covariant HobbiesPrivateThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.changes != widget.changes) {
      oldWidget.changes.removeListener(_check);
      widget.changes.addListener(_check);
    }
    if (oldWidget.mediaId != widget.mediaId ||
        oldWidget.changes != widget.changes)
      _load();
  }

  @override
  void dispose() {
    _request++;
    widget.changes.removeListener(_check);
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isAuthorized())
      return const Center(child: Icon(Icons.lock_outline));
    if (_loading)
      return const Center(child: CircularProgressIndicator.adaptive());
    final grant = _grant;
    if (grant == null)
      return Center(
        child: IconButton(
          tooltip: 'Reload private photo preview',
          onPressed: _load,
          icon: const Icon(Icons.refresh),
        ),
      );
    return widget.imageBuilder?.call(context, grant.url) ??
        Image.network(
          grant.url,
          fit: BoxFit.cover,
          semanticLabel: 'Authorized private hobby photo',
          loadingBuilder: (_, child, progress) => progress == null
              ? child
              : const Center(child: CircularProgressIndicator.adaptive()),
          errorBuilder: (_, __, ___) => Center(
            child: IconButton(
              tooltip: 'Retry private photo preview',
              onPressed: _load,
              icon: const Icon(Icons.broken_image_outlined),
            ),
          ),
        );
  }
}
