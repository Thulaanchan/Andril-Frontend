import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../data/datasources/http_hobbies_gallery_data_source.dart';
import '../../data/repositories/hobbies_gallery_repository_impl.dart';
import '../../domain/usecases/get_hobbies_gallery_media_usecase.dart';
import '../../../presentation/screens/hobbies_gallery_screen.dart';
import '../screens/hobbies_photo_lightbox_screen.dart';
import '../viewmodels/hobbies_gallery_viewmodel.dart';
import 'hobbies_gallery_binding.dart';
import 'hobbies_private_thumbnail.dart';
import '../screens/hobbies_gallery_camera_screen.dart';

/// Owns Gallery state and composes only authenticated owner operations.
class HobbiesGalleryOwnerRouteEntry extends StatefulWidget {
  const HobbiesGalleryOwnerRouteEntry({super.key, required this.sourceBuilder});
  final HttpHobbiesGalleryDataSource Function() sourceBuilder;

  @override
  State<HobbiesGalleryOwnerRouteEntry> createState() => _OwnerState();
}

class _OwnerState extends State<HobbiesGalleryOwnerRouteEntry> {
  late final HttpHobbiesGalleryDataSource _source;
  late final HobbiesGalleryViewModel _model;
  late final Listenable _thumbnailChanges;

  @override
  void initState() {
    super.initState();
    _source = widget.sourceBuilder();
    _model = HobbiesGalleryViewModel(
      GetHobbiesGalleryMediaUseCase(HobbiesGalleryRepositoryImpl(_source)),
    );
    _thumbnailChanges = Listenable.merge([_source.changes, _model]);
    _source.changes.addListener(_checkAccess);
  }

  void _checkAccess() {
    if (!_source.isCurrent) _model.handleAccessDenied();
  }

  @override
  void dispose() {
    _source.changes.removeListener(_checkAccess);
    _model.dispose();
    super.dispose();
  }

  Future<void> _upload() async {
    final uploaded = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => HobbiesGalleryUploadDialog(source: _source),
    );
    if (mounted && uploaded == true) {
      await _model.load();
      if (mounted && !_model.isRevoked) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Photo uploaded.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => HobbiesGalleryBinding(
    viewModel: _model,
    isUploadEnabled: _source.isCurrent && !_model.isRevoked,
    onUploadPressed: _upload,
    mediaPreviewBuilder: (context, item) => HobbiesPrivateThumbnail(
      key: ValueKey(item.id),
      mediaId: item.id,
      readGrant: _source.getAccessGrant,
      changes: _thumbnailChanges,
      isAuthorized: () =>
          _source.isCurrent &&
          !_model.isRevoked &&
          _model.items.any((current) => current.id == item.id),
    ),
    onItemTapped: (item) => Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            _PrivateMedia(itemId: item.id, source: _source, model: _model),
      ),
    ),
  );
}

/// Keeps retry bytes and their operation ID together until confirmed or cancelled.
class HobbiesGalleryUploadDialog extends StatefulWidget {
  const HobbiesGalleryUploadDialog({
    super.key,
    required this.source,
    this.pickPhoto,
    this.takePhoto,
  });
  final HttpHobbiesGalleryDataSource source;
  final Future<Uint8List?> Function()? pickPhoto;
  final Future<Uint8List?> Function()? takePhoto;

  @override
  State<HobbiesGalleryUploadDialog> createState() => _UploadState();
}

class _UploadState extends State<HobbiesGalleryUploadDialog> {
  Uint8List? _bytes;
  String? _operationId;
  String? _message;
  bool _busy = false;
  double? _progress;

  @override
  void initState() {
    super.initState();
    widget.source.changes.addListener(_checkAccess);
  }

  void _checkAccess() {
    if (!widget.source.isCurrent && mounted) {
      setState(() {
        _bytes = null;
        _operationId = null;
      });
    }
  }

  @override
  void dispose() {
    widget.source.changes.removeListener(_checkAccess);
    _bytes = null;
    super.dispose();
  }

  String _newOperationId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _choose({bool camera = false}) async {
    if (_busy || !widget.source.isCurrent) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      Uint8List? bytes;
      if (camera) {
        bytes = widget.takePhoto != null
            ? await widget.takePhoto!()
            : await Navigator.of(context).push<Uint8List>(
                MaterialPageRoute(
                  builder: (_) => const HobbiesGalleryCameraScreen(),
                ),
              );
      } else if (widget.pickPhoto != null) {
        bytes = await widget.pickPhoto!();
      } else {
        final result = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: const ['jpg', 'jpeg'],
        );
        if (result?.path != null)
          bytes = await File(result!.path!).readAsBytes();
      }
      if (!mounted || !widget.source.isCurrent) return;
      if (bytes != null && bytes.isNotEmpty) {
        setState(() {
          _bytes = bytes;
          _operationId = _newOperationId();
        });
      }
    } catch (_) {
      if (mounted)
        setState(
          () => _message =
              'Photo access was cancelled or unavailable. Please retry.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload() async {
    if (_busy || _bytes == null || !widget.source.isCurrent) return;
    setState(() {
      _busy = true;
      _progress = null;
      _message = null;
    });
    try {
      await widget.source.uploadPhoto(
        _bytes!,
        _operationId!,
        onProgress: (sent, total) {
          if (mounted && widget.source.isCurrent) {
            setState(
              () => _progress = total > 0 ? (sent / total).clamp(0, 1) : null,
            );
          }
        },
      );
      if (mounted && widget.source.isCurrent) Navigator.of(context).pop(true);
    } on HobbiesGalleryAccessDeniedException {
      if (mounted)
        setState(() {
          _bytes = null;
          _message = 'Photo access denied.';
        });
    } catch (_) {
      if (mounted)
        setState(
          () => _message =
              'Upload could not be confirmed. Retry the same photo or cancel.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: const Text('Upload a photo'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!widget.source.isCurrent)
              const Text('Photo access denied.')
            else ...[
              const Text('Choose a JPEG photo for your Hobbies gallery.'),
              if (_bytes != null) ...[
                const Text('Photo selected'),
                const SizedBox(height: 8),
                Image.memory(
                  _bytes!,
                  height: 160,
                  width: 240,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Text('Preview unavailable. Choose a JPEG photo.'),
                ),
              ],
              if (_busy) LinearProgressIndicator(value: _progress),
              if (_busy) const Text('Waiting for confirmation…'),
              if (_message != null) Text(_message!),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        if (widget.source.isCurrent) ...[
          TextButton(
            onPressed: _busy ? null : () => _choose(),
            child: const Text('Choose photo'),
          ),
          TextButton(
            onPressed: _busy ? null : () => _choose(camera: true),
            child: const Text('Take a photo'),
          ),
          FilledButton(
            onPressed: _busy || _bytes == null ? null : _upload,
            child: const Text('Upload'),
          ),
        ],
      ],
    ),
  );
}

class _PrivateMedia extends StatefulWidget {
  const _PrivateMedia({
    required this.itemId,
    required this.source,
    required this.model,
  });
  final String itemId;
  final HttpHobbiesGalleryDataSource source;
  final HobbiesGalleryViewModel model;
  @override
  State<_PrivateMedia> createState() => _PrivateMediaState();
}

class _PrivateMediaState extends State<_PrivateMedia> {
  HobbiesGalleryAccessGrant? _grant;
  Timer? _expiry;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.source.changes.addListener(_checkAccess);
    _load();
  }

  void _clearGrant() {
    final grant = _grant;
    _grant = null;
    _expiry?.cancel();
    if (grant != null) NetworkImage(grant.url).evict();
  }

  void _checkAccess() {
    if (!widget.source.isCurrent && mounted) {
      _clearGrant();
      widget.model.handleAccessDenied();
      setState(() {});
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _clearGrant();
    });
    try {
      final grant = await widget.source.getAccessGrant(widget.itemId);
      if (!mounted || !widget.source.isCurrent || widget.model.isRevoked)
        return;
      setState(() => _grant = grant);
      _expiry = Timer(
        grant.expiresAtUtc.difference(DateTime.now().toUtc()),
        () {
          if (mounted)
            setState(() {
              _clearGrant();
              _error = 'Photo access expired. Please reload.';
            });
        },
      );
    } on HobbiesGalleryAccessDeniedException {
      widget.model.handleAccessDenied();
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Unable to open this photo. Please retry.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    if (_busy || !widget.source.isCurrent || widget.model.isRevoked)
      return false;
    setState(() => _busy = true);
    try {
      await action();
      await widget.model.load();
      return widget.source.isCurrent && !widget.model.isRevoked;
    } on HobbiesGalleryAccessDeniedException {
      widget.model.handleAccessDenied();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Change could not be confirmed. Please retry.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return false;
  }

  Future<void> _editTitle(HobbiesGalleryItem item) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _TitleDialog(initialTitle: item.title),
    );
    if (mounted && title != null)
      await _mutate(() => widget.source.updateTitle(item.id, title));
  }

  @override
  void dispose() {
    widget.source.changes.removeListener(_checkAccess);
    _clearGrant();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) {
      if (!widget.source.isCurrent || widget.model.isRevoked) {
        return const HobbiesPhotoLightboxScreen(
          item: null,
          isAccessDenied: true,
        );
      }
      if (_loading || _error != null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Media Viewer')),
          body: Center(
            child: _loading
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  ),
          ),
        );
      }
      HobbiesGalleryItem? current;
      for (final item in widget.model.items) {
        if (item.id == widget.itemId) current = item;
      }
      final item = current;
      return Stack(
        children: [
          HobbiesPhotoLightboxScreen(
            item: item == null
                ? null
                : HobbiesGalleryItem(
                    id: item.id,
                    title: item.title,
                    caption: item.caption,
                    mediaUrl: _grant?.url,
                    hobbyTag: item.hobbyTag,
                    createdAt: item.createdAt,
                    mediaType: item.mediaType,
                    visibility: item.visibility,
                    isCover: item.isCover,
                  ),
            onSetCover: _busy || item == null
                ? null
                : () => _mutate(() => widget.source.selectCover(item.id)),
            onEditTitle: _busy || item == null ? null : () => _editTitle(item),
            onDeleteConfirmed: _busy || item == null
                ? null
                : (_) async {
                    if (await _mutate(
                          () => widget.source.deleteMedia(item.id),
                        ) &&
                        context.mounted)
                      Navigator.of(context).pop();
                  },
          ),
          if (_busy)
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LinearProgressIndicator(),
            ),
        ],
      );
    },
  );
}

class _TitleDialog extends StatefulWidget {
  const _TitleDialog({required this.initialTitle});
  final String initialTitle;
  @override
  State<_TitleDialog> createState() => _TitleDialogState();
}

class _TitleDialogState extends State<_TitleDialog> {
  late final TextEditingController _controller;
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTitle);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit photo title'),
    content: TextField(
      key: const Key('hobbies_gallery_title_field'),
      controller: _controller,
      autofocus: true,
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'Title'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _controller.text.trim().isEmpty
            ? null
            : () => Navigator.of(context).pop(_controller.text.trim()),
        child: const Text('Save'),
      ),
    ],
  );
}
