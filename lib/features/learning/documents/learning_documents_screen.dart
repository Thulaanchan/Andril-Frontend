import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';
import '../../../app/themes/learning/learning_colors.dart';
import '../../shared/presentation/widgets/andril_module_app_bar.dart';
import 'learning_document_repository.dart';

/// Private remote mode. Existing offline editors/designs remain intact; legacy
/// fields are never automatically classified into the server's seven sections.
class LearningDocumentsScreen extends StatefulWidget {
  const LearningDocumentsScreen(
      {super.key, required this.kind, required this.repository});
  final LearningDocumentKind kind;
  final LearningDocumentRepository? repository;
  @override
  State<LearningDocumentsScreen> createState() =>
      _LearningDocumentsScreenState();
}

class _LearningDocumentsScreenState extends State<LearningDocumentsScreen> {
  final _dialogs = <DialogRoute<dynamic>>[];
  List<String> _ids = [];
  PrivateLearningDocument? _document;
  bool _busy = false, _denied = false;
  String? _message;
  int _request = 0;
  VoidCallback? _unregister;
  LearningDocumentRepository? get _repo => widget.repository;
  bool get _cv => widget.kind == LearningDocumentKind.cv;
  @override
  void initState() {
    super.initState();
    _unregister = _repo?.session.registerPrivateStateClearer(_clear);
    _load();
  }

  void _clear() {
    ++_request;
    for (final route in List<DialogRoute<dynamic>>.from(_dialogs)) {
      if (route.isActive) route.navigator?.removeRoute(route);
    }
    _dialogs.clear();
    if (mounted)
      setState(() {
        _ids = [];
        _document = null;
        _busy = false;
        _denied = true;
        _message = 'Sign in again to access private documents.';
      });
  }

  @override
  void dispose() {
    ++_request;
    _unregister?.call();
    super.dispose();
  }

  Future<T?> _dialog<T>(Widget Function(BuildContext) builder) async {
    final session = _repo?.session.backendSession;
    if (session == null || _denied) return null;
    final route = DialogRoute<T>(context: context, builder: builder);
    _dialogs.add(route);
    try {
      final value = await Navigator.of(context).push(route);
      return mounted && _repo?.session.backendSession == session ? value : null;
    } finally {
      _dialogs.remove(route);
    }
  }

  Future<void> _run(
      Future<void> Function(LearningDocumentRepository) work) async {
    if (_busy || _denied) return;
    final repo = _repo;
    if (repo == null) {
      setState(() => _message = 'Private document service is unavailable.');
      return;
    }
    final request = ++_request;
    final session = repo.session.backendSession;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await work(repo);
      if (!mounted ||
          request != _request ||
          repo.session.backendSession != session) return;
      setState(() => _message = 'Server operation completed.');
    } catch (_) {
      if (mounted && request == _request)
        setState(() {
          _document = null;
          _ids = [];
          _message =
              'Private document operation could not be completed. Refresh after checking access; do not blindly repeat a write.';
        });
    } finally {
      if (mounted && request == _request) setState(() => _busy = false);
    }
  }

  Future<void> _load() => _run((r) async {
        final ids = await r.list(widget.kind);
        if (mounted && !_denied) setState(() => _ids = ids);
      });
  Future<void> _open(String id) => _run((r) async {
        final d = await r.open(widget.kind, id);
        if (mounted && !_denied) setState(() => _document = d);
      });
  Future<void> _refreshDocument(LearningDocumentRepository r, String id) async {
    final d = await r.open(widget.kind, id);
    if (mounted && !_denied) setState(() => _document = d);
  }

  List<String> get _templates => _cv
      ? ['Modern', 'Professional', 'Creative']
      : ['Developer', 'Creative', 'Professional'];
  Future<void> _create() async {
    final selected = await _dialog<int>((c) => SimpleDialog(
            title: Text('Create ${_cv ? 'CV' : 'Portfolio'}'),
            children: [
              for (var i = 0; i < _templates.length; i++)
                SimpleDialogOption(
                    onPressed: () => Navigator.pop(c, i + 1),
                    child: Text(_templates[i]))
            ]));
    if (selected == null || !mounted) return;
    await _run((r) async {
      final id = await r.create(widget.kind, selected);
      final ids = await r.list(widget.kind);
      final d = await r.open(widget.kind, id);
      if (mounted && !_denied)
        setState(() {
          _ids = ids;
          _document = d;
        });
    });
  }

  Future<void> _editFields(
      PrivateCvSection section, PrivateCvEntry? entry) async {
    final d = _document;
    if (d == null) return;
    final controllers = {
      for (final name in cvSectionFields[section.category]!)
        name: TextEditingController(text: entry?.fields[name] ?? '')
    };
    try {
      final confirmed = await _dialog<bool>((c) => AlertDialog(
              title: Text(section.category),
              content: SizedBox(
                  width: 450,
                  child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (entry?.legacyText != null)
                      const Text(
                          'Original unclassified content is preserved. Explicitly review structured fields; saving does not classify original text.'),
                    for (final name in controllers.keys)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                              controller: controllers[name],
                              maxLines: null,
                              decoration: InputDecoration(
                                  labelText: name,
                                  helperText: [
                                    'Email',
                                    'Phone',
                                    'CityCountry',
                                    'ProfessionalProfileLinks'
                                  ].contains(name)
                                      ? 'Contact consent required for output'
                                      : null))),
                  ]))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Save reviewed fields'))
              ]));
      if (confirmed != true || !mounted) return;
      final fields = {
        for (final item in controllers.entries) item.key: item.value.text
      };
      await _run((r) async {
        await r.fields(
            d.id, section.category, entry?.id ?? const Uuid().v4(), fields);
        await _refreshDocument(r, d.id);
      });
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _editProject(PrivatePortfolioProject? project) async {
    final d = _document;
    if (d == null) return;
    final title = TextEditingController(text: project?.title ?? '');
    final description = TextEditingController(text: project?.description ?? '');
    final media = TextEditingController(text: project?.media.join('\n') ?? '');
    final links = TextEditingController(text: project?.links.join('\n') ?? '');
    try {
      final ok = await _dialog<bool>((c) => AlertDialog(
              title: Text(project == null ? 'Add project' : 'Edit project'),
              content: SizedBox(
                  width: 450,
                  child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextField(
                        controller: title,
                        decoration: const InputDecoration(labelText: 'Title')),
                    TextField(
                        controller: description,
                        maxLines: null,
                        decoration:
                            const InputDecoration(labelText: 'Description')),
                    TextField(
                        controller: media,
                        maxLines: null,
                        decoration: const InputDecoration(
                            labelText: 'Media references',
                            helperText:
                                'One inert HTTP/HTTPS reference per line')),
                    TextField(
                        controller: links,
                        maxLines: null,
                        decoration: const InputDecoration(
                            labelText: 'External links',
                            helperText:
                                'One inert HTTP/HTTPS reference per line')),
                  ]))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Save project'))
              ]));
      if (ok != true || !mounted) return;
      List<String> lines(String value) =>
          value.split('\n').where((x) => x.trim().isNotEmpty).toList();
      final change = PrivatePortfolioProject(project?.id ?? '', title.text,
          description.text, lines(media.text), lines(links.text));
      await _run((r) async {
        await r.project(d.id, change, create: project == null);
        await _refreshDocument(r, d.id);
      });
    } finally {
      title.dispose();
      description.dispose();
      media.dispose();
      links.dispose();
    }
  }

  Future<void> _import() async {
    final d = _document;
    final repo = _repo;
    final session = repo?.session.backendSession;
    if (d == null || repo == null || session == null) return;
    List<String>? cvs;
    await _run((r) async {
      cvs = await r.list(LearningDocumentKind.cv);
    });
    if (!mounted || cvs == null || repo.session.backendSession != session)
      return;
    final cv = await _dialog<String>((c) =>
        SimpleDialog(title: const Text('Select destination CV'), children: [
          if (cvs!.isEmpty)
            const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Create a private CV first.')),
          for (var i = 0; i < cvs!.length; i++)
            SimpleDialogOption(
                onPressed: () => Navigator.pop(c, cvs![i]),
                child: Text('CV ${i + 1}'))
        ]));
    if (cv == null || !mounted) return;
    final selected = <String>{};
    final ok = await _dialog<bool>((c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
                title: const Text('Select projects for review'),
                content: SizedBox(
                    width: 450,
                    child: SingleChildScrollView(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                      for (final p in d.projects)
                        CheckboxListTile(
                            value: selected.contains(p.id),
                            title: Text(p.title ?? 'Project'),
                            onChanged: (value) => update(() {
                                  if (value == true) {
                                    selected.add(p.id);
                                  } else {
                                    selected.remove(p.id);
                                  }
                                }))
                    ]))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: selected.isEmpty
                          ? null
                          : () => Navigator.pop(c, true),
                      child: const Text('Review selected'))
                ])));
    if (ok != true || !mounted || repo.session.backendSession != session)
      return;
    await _run((r) async {
      final review = await r.review(d.id, cv, selected.toList());
      if (!mounted || repo.session.backendSession != session) return;
      final confirmed = await _dialog<bool>((c) => AlertDialog(
              title: const Text('Confirm private CV import'),
              content: SizedBox(
                  width: 450,
                  child: SingleChildScrollView(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text(
                        'Only the reviewed Title and Description will be appended. Original CV and Portfolio content is preserved. Imported text stays unclassified and excluded from preview/PDF.'),
                    for (final p in review.projects)
                      ListTile(
                          title: Text(p.title ?? ''),
                          subtitle: Text(p.description ?? ''))
                  ]))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Confirm import'))
              ]));
      if (confirmed != true ||
          !mounted ||
          repo.session.backendSession != session) return;
      await r.confirm(review);
    });
  }

  Future<void> _preview() async {
    final d = _document;
    final repo = _repo;
    if (d == null || repo == null) return;
    if (_cv) {
      // Server output only. No local draft renderer, external URL, persistent file
      // or automatic sharing. Each rebuild freshly authorizes output on backend.
      await _dialog<void>((c) => Dialog.fullscreen(
          child: Scaffold(
              appBar: AppBar(
                  title: const Text('Private CV preview / PDF'),
                  actions: [
                    IconButton(
                        tooltip: 'Print private PDF',
                        icon: const Icon(Icons.print_outlined),
                        onPressed: () async {
                          final session = repo.session.backendSession;
                          if (session == null) return;
                          try {
                            await Printing.layoutPdf(onLayout: (_) async {
                              if (repo.session.backendSession != session)
                                throw StateError('Session changed.');
                              return repo.pdf(d.id);
                            });
                          } catch (_) {
                            /* Native output remains denied; no private errors or fallback renderer. */
                          }
                        })
                  ],
                  leading: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(c))),
              body: PdfPreview(
                  build: (_) => repo.pdf(d.id),
                  allowPrinting: false,
                  allowSharing: false,
                  canChangeOrientation: false,
                  canChangePageFormat: false,
                  canDebug: false))));
    } else {
      String? html;
      await _run((r) async {
        html = await r.preview(d);
      });
      if (html == null || !mounted) return;
      // The native app has no approved HTML web renderer. Inert text projection
      // uses the server's privacy-filtered output; links/media are never fetched.
      final text = html!
          .replaceAll(RegExp(r'<[^>]*>'), ' ')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&quot;', '"')
          .replaceAll('&#39;', "'")
          .replaceAll('&amp;', '&');
      await _dialog<void>((c) => AlertDialog(
              title: const Text('Private Portfolio preview'),
              content: SizedBox(
                  width: 450,
                  child: SingleChildScrollView(child: SelectableText(text))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Close'))
              ]));
    }
  }

  Future<void> _delete() async {
    final d = _document;
    if (d == null) return;
    final ok = await _dialog<bool>((c) => AlertDialog(
            title: const Text('Delete this Portfolio?'),
            content: const Text(
                'Explicit deletion removes this private Portfolio. No CV will be deleted.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Cancel')),
              FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Delete'))
            ]));
    if (ok == true && mounted)
      await _run((r) async {
        await r.deletePortfolio(d.id);
        final ids = await r.list(widget.kind);
        if (mounted && !_denied)
          setState(() {
            _document = null;
            _ids = ids;
          });
      });
  }

  @override
  Widget build(BuildContext context) {
    final d = _document;
    return Scaffold(
        backgroundColor: LearningColors.background,
        appBar: const AndrilModuleAppBar(moduleName: 'Learning'),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(16), children: [
          if (_message != null)
            Text(_message!, key: const Key('private_document_status')),
          if (_busy) const LinearProgressIndicator(),
          Wrap(spacing: 12, children: [
            FilledButton.icon(
                onPressed: _busy || _denied || _repo == null ? null : _create,
                icon: const Icon(Icons.add),
                label: Text('Create ${_cv ? 'CV' : 'Portfolio'}')),
            TextButton(
                onPressed: _busy || _denied ? null : _load,
                child: const Text('Refresh'))
          ]),
          if (_ids.isEmpty && !_busy)
            const Text('No private documents available.'),
          for (var i = 0; i < _ids.length; i++)
            Card(
                child: ListTile(
                    title: Text('${_cv ? 'CV' : 'Portfolio'} ${i + 1}'),
                    selected: d?.id == _ids[i],
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _busy || _denied ? null : () => _open(_ids[i]))),
          if (d != null) ...[
            const Divider(),
            Text(_cv ? 'Private CV' : 'Private Portfolio',
                style: Theme.of(context).textTheme.titleLarge),
            DropdownButton<int>(
                value: d.template,
                items: [
                  for (var i = 0; i < _templates.length; i++)
                    DropdownMenuItem(value: i + 1, child: Text(_templates[i]))
                ],
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null)
                          _run((r) async {
                            await r.template(d, value);
                            await _refreshDocument(r, d.id);
                          });
                      }),
            if (_cv)
              SwitchListTile(
                  title: const Text('Include contact information in output'),
                  subtitle: const Text(
                      'Off by default. Explicit consent applies to approved contact fields only.'),
                  value: d.contact,
                  onChanged: _busy
                      ? null
                      : (value) => _run((r) async {
                            await r.consent(d.id, value);
                            await _refreshDocument(r, d.id);
                          })),
            OutlinedButton.icon(
                onPressed: _busy ? null : _preview,
                icon: const Icon(Icons.visibility_outlined),
                label: Text(_cv ? 'Private preview / PDF' : 'Private preview')),
            if (_cv)
              for (final section in d.sections)
                Card(
                    child:
                        ExpansionTile(title: Text(section.category), children: [
                  for (var i = 0; i < section.entries.length; i++)
                    ListTile(
                        title: Text('Entry ${i + 1}'),
                        subtitle: Text(section.entries[i].legacyText != null
                            ? 'Unclassified original content preserved'
                            : 'Reviewed structured fields'),
                        onTap: _busy
                            ? null
                            : () => _editFields(section, section.entries[i])),
                  TextButton(
                      onPressed:
                          _busy ? null : () => _editFields(section, null),
                      child: const Text('Add reviewed entry')),
                ])),
            if (!_cv) ...[
              for (var i = 0; i < d.projects.length; i++)
                Card(
                    child: ListTile(
                        title: Text(d.projects[i].title ?? 'Project'),
                        subtitle: Text(d.projects[i].description ?? ''),
                        onTap: _busy ? null : () => _editProject(d.projects[i]),
                        trailing: IconButton(
                            tooltip: 'Move up',
                            icon: const Icon(Icons.arrow_upward),
                            onPressed: _busy || i == 0
                                ? null
                                : () {
                                    final ids =
                                        d.projects.map((p) => p.id).toList();
                                    final prior = ids[i - 1];
                                    ids[i - 1] = ids[i];
                                    ids[i] = prior;
                                    _run((r) async {
                                      await r.order(d, ids);
                                      await _refreshDocument(r, d.id);
                                    });
                                  }))),
              TextButton(
                  onPressed: _busy ? null : () => _editProject(null),
                  child: const Text('Add project')),
              OutlinedButton(
                  onPressed: _busy || d.projects.isEmpty ? null : _import,
                  child: const Text('Import selected projects to CV')),
              TextButton(
                  onPressed: _busy ? null : _delete,
                  child: const Text('Delete Portfolio')),
            ],
          ],
        ])));
  }
}
