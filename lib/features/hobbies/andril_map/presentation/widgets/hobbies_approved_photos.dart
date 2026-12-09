import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

/// Only the attraction's server-approved URLs are supplied here. This widget
/// never discovers, uploads or promotes private/pending contributions.
class HobbiesApprovedPhotos extends StatefulWidget {
  const HobbiesApprovedPhotos({
    super.key,
    required this.urls,
    this.imageBuilder,
  });

  final List<String> urls;
  final Widget Function(BuildContext, String)? imageBuilder;

  @override
  State<HobbiesApprovedPhotos> createState() => _PhotosState();
}

class _PhotosState extends State<HobbiesApprovedPhotos> {
  final _controller = PageController();
  int _index = 0;
  int _reload = 0;

  List<String> get _urls => widget.urls
      .where((value) {
        final uri = Uri.tryParse(value);
        return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty &&
            !uri.hasFragment;
      })
      .toList(growable: false);

  @override
  void didUpdateWidget(covariant HobbiesApprovedPhotos oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.urls, widget.urls)) {
      _index = 0;
      if (_controller.hasClients) _controller.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _image(BuildContext context, String url, int index) =>
      widget.imageBuilder?.call(context, url) ??
      Image.network(
        url,
        key: ValueKey((url, _reload)),
        fit: BoxFit.cover,
        semanticLabel: 'Approved community photo ${index + 1}',
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : const Center(child: CircularProgressIndicator.adaptive()),
        errorBuilder: (_, __, ___) => Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Photo unavailable.', textAlign: TextAlign.center),
                TextButton(
                  onPressed: () async {
                    await NetworkImage(url).evict();
                    if (mounted) setState(() => _reload++);
                  },
                  child: const Text('Retry photo'),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final urls = _urls;
    return Card(
      key: const Key('hobbies_map_approved_photos_section'),
      clipBehavior: Clip.antiAlias,
      child: urls.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.photo_library_outlined, size: 40),
                  const SizedBox(height: 12),
                  Text(
                    widget.urls.isEmpty
                        ? 'No approved community photos yet'
                        : 'Approved photos are unavailable.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : Column(
              children: [
                SizedBox(
                  height: 200,
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: urls.length,
                    onPageChanged: (index) => setState(() => _index = index),
                    itemBuilder: (context, index) =>
                        _image(context, urls[index], index),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous approved photo',
                        onPressed: _index == 0
                            ? null
                            : () => _controller.previousPage(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                              ),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            'Approved photo ${_index + 1} of ${urls.length}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next approved photo',
                        onPressed: _index >= urls.length - 1
                            ? null
                            : () => _controller.nextPage(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                              ),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
