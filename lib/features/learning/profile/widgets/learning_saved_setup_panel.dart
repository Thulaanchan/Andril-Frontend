import 'package:flutter/material.dart';
import '../viewmodels/learning_setup_read_controller.dart';

/// Existing onboarding remains a draft. This separate, collapsed owner-only view
/// reads server state without overwriting drafts or enabling submission.
class LearningSavedSetupPanel extends StatefulWidget {
  const LearningSavedSetupPanel({super.key, required this.controller});
  final LearningSetupReadController controller;
  @override
  State<LearningSavedSetupPanel> createState() =>
      _LearningSavedSetupPanelState();
}

class _LearningSavedSetupPanelState extends State<LearningSavedSetupPanel> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller.state == LearningSetupReadState.idle) {
        widget.controller.refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final state = widget.controller.state;
          final saved = widget.controller.snapshot;
          return ExpansionTile(
            key: const Key('learning_saved_setup'),
            title: const Text('Saved Learning preferences'),
            subtitle: Text(switch (state) {
              LearningSetupReadState.available =>
                'Private server record · read only',
              LearningSetupReadState.loading => 'Loading saved preferences…',
              LearningSetupReadState.denied =>
                'Sign in with a confirmed Learning account.',
              _ => 'Saved preferences are unavailable.',
            }),
            children: [
              SizedBox(
                  height: 200,
                  child: ListView(children: [
                    if (saved != null) ...[
                      ListTile(
                          title: const Text('Skills to learn'),
                          trailing: Text('${saved.learningSkills.length}')),
                      ListTile(
                          title: const Text('Skills to share'),
                          trailing: Text('${saved.teachingSkills.length}')),
                      if (saved.goals.isEmpty)
                        const ListTile(title: Text('No saved goals yet.')),
                      for (final goal in saved.goals)
                        ListTile(title: Text(goal.text)),
                      const ListTile(
                          title: Text(
                              'Skill names and changes require the approved catalogue. Your current draft is unchanged.')),
                    ],
                    if (state != LearningSetupReadState.loading)
                      TextButton(
                          onPressed: widget.controller.refresh,
                          child: const Text('Refresh saved preferences')),
                  ]))
            ],
          );
        },
      );
}
