import 'package:flutter/material.dart';

import '../../data/repositories/personality_questionnaire_repository.dart';
import '../../domain/entities/personality_questionnaire.dart';

/// Owner-only recorded response, never a cached questionnaire draft.
/// A replacement or retake is not supported by the current v1 HTTP contract.
class PersonalityRecordedAnswersScreen extends StatefulWidget {
  const PersonalityRecordedAnswersScreen({
    super.key,
    required this.repository,
    required this.authorizationChanges,
    this.recordSkip = false,
  });

  final PersonalityQuestionnaireRepository repository;
  final Listenable authorizationChanges;
  final bool recordSkip;

  @override
  State<PersonalityRecordedAnswersScreen> createState() =>
      _PersonalityRecordedAnswersScreenState();
}

class _PersonalityRecordedAnswersScreenState
    extends State<PersonalityRecordedAnswersScreen> {
  PersonalityQuestionnaire? _definition;
  PersonalityAnswerDraft? _recorded;
  bool _busy = false;
  bool _invalidated = false;
  bool _skipAttempted = false;
  String? _message;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_authorizationChanged);
    if (!widget.recordSkip) _read();
  }

  void _authorizationChanged() {
    if (!mounted || _invalidated || widget.repository.isCurrent) return;
    setState(() {
      _invalidated = true;
      _generation++;
      _definition = null;
      _recorded = null;
      _busy = false;
      _message = 'Social access is unavailable.';
    });
  }

  bool _current(int generation) =>
      mounted && !_invalidated && generation == _generation &&
      widget.repository.isCurrent;

  Future<void> _read() async {
    if (_busy || _invalidated || !widget.repository.isCurrent) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _definition = null;
      _recorded = null;
      _message = null;
    });
    final response = await widget.repository.getSavedAnswers();
    if (!_current(generation)) {
      _authorizationChanged();
      return;
    }
    final recorded = response.data;
    if (!response.isSuccess || recorded == null) {
      setState(() {
        _busy = false;
        _message = 'No current response could be verified. It may not exist, or the service may be unavailable.';
      });
      return;
    }
    if (recorded.recordedStatus == 'Skipped') {
      setState(() {
        _busy = false;
        _recorded = recorded;
      });
      return;
    }
    final result = await widget.repository.getActiveQuestionnaire();
    if (!_current(generation)) {
      _authorizationChanged();
      return;
    }
    final definition = result.data;
    final valid = result.isSuccess && definition != null &&
        recorded.recordedStatus == 'Completed' &&
        recorded.isCompleteFor(definition) &&
        recorded.answers.entries.every((answer) =>
            definition.questions.any((q) => q.id == answer.key &&
                q.options.any((option) => option.id == answer.value)));
    setState(() {
      _busy = false;
      if (valid) {
        _definition = definition;
        _recorded = recorded;
      } else {
        _message = 'Saved answers cannot be displayed with the current questionnaire definition.';
      }
    });
  }

  Future<void> _recordSkip() async {
    if (_busy || _skipAttempted || !widget.repository.isCurrent) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _skipAttempted = true;
      _message = null;
    });
    final definition = await widget.repository.getActiveQuestionnaire();
    if (!_current(generation)) {
      _authorizationChanged();
      return;
    }
    final active = definition.data;
    if (!definition.isSuccess || active == null) {
      setState(() {
        _busy = false;
        _message = 'The questionnaire could not be verified. No skip was submitted.';
      });
      return;
    }
    final response = await widget.repository.submitAnswers(
      PersonalityAnswerDraft(questionnaireVersion: active.version),
      skip: true,
    );
    if (!_current(generation)) {
      _authorizationChanged();
      return;
    }
    setState(() {
      _busy = false;
      _message = response.isSuccess && response.data == true
          ? 'Your skip was saved. Load the recorded response to verify it.'
          : 'A skip could not be confirmed. Load your recorded response before taking any further action.';
    });
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_authorizationChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recorded = _recorded;
    final definition = _definition;
    return Scaffold(
      appBar: AppBar(title: Text(widget.recordSkip
          ? 'Record questionnaire skip' : 'Personality Answers')),
      body: SafeArea(
        child: _invalidated || !widget.repository.isCurrent
            ? const Center(child: Text('Social access is unavailable.'))
            : _busy
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text('Private to you. This response cannot be replaced here.'),
                      if (_message != null) Text(_message!),
                      if (widget.recordSkip && !_skipAttempted) ...[
                        const Text('Record an explicit skipped response without sending any answers. This is optional; you can go back without saving.'),
                        FilledButton(
                          onPressed: _recordSkip,
                          child: const Text('Confirm and record skip'),
                        ),
                      ],
                      if (recorded?.recordedStatus == 'Skipped')
                        const Text('Recorded response: Skipped'),
                      if (recorded != null && definition != null) ...[
                        const Text('Recorded response: Completed'),
                        for (final question in definition.questions)
                          ListTile(
                            title: Text(question.prompt),
                            subtitle: Text(question.options
                                .where((option) => option.id ==
                                    recorded.answers[question.id])
                                .map((option) => option.label)
                                .firstOrNull ?? 'Not answered'),
                          ),
                      ],
                      OutlinedButton(
                        onPressed: _read,
                        child: const Text('Load recorded response'),
                      ),
                    ],
                  ),
      ),
    );
  }
}
