import 'package:flutter/material.dart';
import '../../data/repositories/learning_classrooms_repository.dart';
import '../../../../../core/network/api_client/andril_api_client.dart';
import '../viewmodels/learning_classrooms_viewmodel.dart';

/// Authoritative Classroom presentation. No local persistence or sample grants.
class LearningClassroomsScreen extends StatefulWidget {
  const LearningClassroomsScreen(
      {super.key, this.viewModel, this.embedded = false});
  final LearningClassroomsViewModel? viewModel;
  final bool embedded;
  @override
  State<LearningClassroomsScreen> createState() =>
      _LearningClassroomsScreenState();
}

class _LearningClassroomsScreenState extends State<LearningClassroomsScreen> {
  final _search = TextEditingController();
  @override
  void initState() {
    super.initState();
    widget.viewModel?.addListener(_clearSearchOnRevocation);
    _load();
  }

  void _clearSearchOnRevocation() {
    if (widget.viewModel?.authorized != true) _search.clear();
  }

  void _load() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.viewModel?.status == ClassroomStatus.idle)
        widget.viewModel?.discover();
    });
  }

  @override
  void didUpdateWidget(covariant LearningClassroomsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel?.removeListener(_clearSearchOnRevocation);
      widget.viewModel?.addListener(_clearSearchOnRevocation);
      _search.clear();
      _load();
    }
  }

  @override
  void dispose() {
    widget.viewModel?.removeListener(_clearSearchOnRevocation);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final body = vm == null
        ? const Center(child: Text('Classrooms Service Unavailable'))
        : AnimatedBuilder(animation: vm, builder: (context, _) => _content(vm));
    return widget.embedded
        ? body
        : Scaffold(appBar: AppBar(title: const Text('Classrooms')), body: body);
  }

  Widget _content(LearningClassroomsViewModel vm) {
    if (!vm.authorized || vm.status == ClassroomStatus.denied) {
      return const Center(child: Text('Classrooms access denied.'));
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Classrooms', style: Theme.of(context).textTheme.headlineSmall),
      if (vm.busy)
        const LinearProgressIndicator(semanticsLabel: 'Loading Classrooms'),
      TextField(
          controller: _search,
          maxLength: 200,
          enabled: !vm.busy,
          decoration: const InputDecoration(labelText: 'Search Classrooms'),
          onSubmitted: (value) => vm.discover(value)),
      FilledButton(
          onPressed: vm.busy ? null : () => vm.discover(_search.text),
          child: const Text('Search')),
      if (vm.message != null)
        Semantics(liveRegion: true, child: Text(vm.message!)),
      if (vm.status == ClassroomStatus.empty) const Text('No Classrooms Found'),
      if (vm.status == ClassroomStatus.unavailable)
        const Text('Classrooms Service Unavailable'),
      if (vm.status == ClassroomStatus.error)
        const Text('Classrooms response could not be verified.'),
      if ([ClassroomStatus.unavailable, ClassroomStatus.error]
          .contains(vm.status))
        TextButton(
            onPressed: vm.busy ? null : vm.retry, child: const Text('Retry')),
      if (vm.selected case final detail?)
        ..._details(vm, detail)
      else
        for (final item in vm.items)
          Card(
              child: ListTile(
                  title: Text(item.name),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: vm.busy ? null : () => vm.open(item.id))),
    ]);
  }

  List<Widget> _details(
          LearningClassroomsViewModel vm, ClassroomDetails detail) =>
      [
        TextButton(
            onPressed: vm.busy ? null : vm.closeDetails,
            child: const Text('Back to results')),
        Text(detail.classroom.name,
            style: Theme.of(context).textTheme.titleLarge),
        if (detail.description case final description?) Text(description),
        Text('Visibility: ${detail.visibility}'),
        if (vm.participation == ClassroomParticipation.member)
          const Text('Membership confirmed'),
        if (vm.participation == ClassroomParticipation.pending)
          const Text('Join request pending'),
        if (vm.participation == ClassroomParticipation.none)
          FilledButton(
              onPressed:
                  vm.busy ? null : () => vm.act(ClassroomOperation.requestJoin),
              child: const Text('Request to join')),
        if (vm.participation == ClassroomParticipation.pending)
          OutlinedButton(
              onPressed:
                  vm.busy ? null : () => vm.act(ClassroomOperation.cancelJoin),
              child: const Text('Cancel join request')),
        // The server independently authorizes admission reads/decisions. No host
        // role is inferred from the discovery projection or current membership.
        TextButton(
            onPressed: vm.busy ? null : vm.loadAdmissions,
            child: const Text('Check admission management access')),
        if (vm.pending?.isEmpty == true)
          const Text('No pending admission requests'),
        for (final request in vm.pending ?? const <ClassroomAdmission>[])
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            'Requested ${request.requestedAt.toIso8601String()}'),
                        Wrap(spacing: 8, children: [
                          FilledButton(
                              onPressed: vm.busy
                                  ? null
                                  : () => vm.act(
                                      ClassroomOperation.decideAdmission,
                                      requestId: request.id,
                                      approve: true),
                              child: const Text('Approve')),
                          OutlinedButton(
                              onPressed: vm.busy
                                  ? null
                                  : () => vm.act(
                                      ClassroomOperation.decideAdmission,
                                      requestId: request.id,
                                      approve: false),
                              child: const Text('Decline')),
                        ]),
                      ]))),
      ];
}
