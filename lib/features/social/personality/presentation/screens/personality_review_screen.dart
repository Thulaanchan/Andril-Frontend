import 'package:flutter/material.dart';
import 'package:andril_mobile/features/social/profile/screens/social_profile_prototype.dart';

import '../viewmodels/personality_questionnaire_viewmodel.dart';

/// Presentation screen for reviewing answers before final completion (S82 Questionnaire Review).
///
/// Follows M5 Personality & Contract Readiness Governance:
/// - Distinguishes between local answer draft completion and server-confirmed submission.
/// - Does NOT claim successful server submission while the backend response endpoint is dormant.
/// - Allows reviewing each question's selected answer and jumping back to edit answers.
/// - Informs user that responses are stored locally and submission is pending backend activation.
class PersonalityReviewScreen extends StatelessWidget {
  final PersonalityQuestionnaireViewModel viewModel;
  final ValueChanged<int>? onEditQuestion;
  final VoidCallback? onDone;
  final Future<bool> Function()? onPersist;

  const PersonalityReviewScreen({
    super.key,
    required this.viewModel,
    this.onEditQuestion,
    this.onDone,
    this.onPersist,
  });

  @override
  Widget build(BuildContext context) => onPersist == null
      ? _buildReview(context)
      : AnimatedBuilder(
          animation: viewModel,
          builder: (context, _) => _buildReview(context),
        );

  Widget _buildReview(BuildContext context) {
    final theme = SocialProfilePresentation.theme;
    final questionnaire = viewModel.questionnaire;
    final draft = viewModel.answerDraft;

    if (questionnaire == null || draft == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review Answers')),
        body: const Center(
          child: Text('No active questionnaire draft to review.'),
        ),
      );
    }

    final isDraftComplete = viewModel.isComplete;

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: SocialPrototypeColors.creamBackground,
        appBar: AppBar(
          backgroundColor: SocialPrototypeColors.creamBackground,
          elevation: 0,
          title: const Text('Andril'),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 32,
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Questionnaire Review',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.3,
                            color: SocialPrototypeColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Review or skip optional personality questions.',
                          style: TextStyle(
                            fontSize: 14,
                            color: SocialPrototypeColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildHeaderCard(theme, isDraftComplete),
                        const SizedBox(height: 20),
                        Text(
                          'Your Responses',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // List of question summaries
                        ...questionnaire.questions.asMap().entries.map((entry) {
                          final index = entry.key;
                          final q = entry.value;
                          final chosenOptionId = draft.answers[q.id];
                          final chosenOption = q.options
                              .where((opt) => opt.id == chosenOptionId)
                              .firstOrNull;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            color: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: BorderSide(
                                color: chosenOption != null
                                    ? theme.colorScheme.outlineVariant
                                        .withAlpha(128)
                                    : theme.colorScheme.error.withAlpha(128),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme
                                              .colorScheme.primaryContainer,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          'Q${index + 1}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: theme
                                                .colorScheme.onPrimaryContainer,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        key: Key('edit_question_$index'),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 20,
                                        ),
                                        tooltip: 'Edit Answer',
                                        onPressed: viewModel.isSubmitting ? null : () {
                                          viewModel.goToQuestion(index);
                                          onEditQuestion?.call(index);
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    q.prompt,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: chosenOption != null
                                          ? theme.colorScheme
                                              .surfaceContainerHighest
                                              .withAlpha(128)
                                          : theme.colorScheme.errorContainer
                                              .withAlpha(64),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      chosenOption != null
                                          ? chosenOption.label
                                          : (q.isRequired
                                              ? 'Answer Required'
                                              : 'Skipped (Optional)'),
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: chosenOption != null
                                            ? theme.colorScheme.onSurface
                                            : theme.colorScheme.error,
                                        fontWeight: chosenOption != null
                                            ? FontWeight.normal
                                            : FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const Spacer(),
                        const SizedBox(height: 20),
                        // Dormant notice & confirmation
                        if (onPersist == null)
                          _buildDormantSubmissionNotice(theme)
                        else ...[
                          const Text('Save your private answers to the server. A current response cannot be replaced here.'),
                          if (viewModel.errorMessage != null)
                            Text(viewModel.errorMessage!),
                        ],
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: FilledButton(
                            key: const Key('save_review_button'),
                            onPressed: !isDraftComplete || viewModel.isSubmitting
                                ? null
                                : onPersist == null
                                    ? onDone
                                    : () async {
                                        final saved = await onPersist!();
                                        if (context.mounted && saved) onDone?.call();
                                      },
                            child: Text(onPersist == null
                                ? 'Return to Profile'
                                : viewModel.isSubmitting ? 'Saving…' : 'Save Answers'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: const SizedBox(
          height: 44,
          width: double.infinity,
          child: CustomPaint(painter: SocialSetupWavesPainter()),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(ThemeData theme, bool isComplete) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isComplete ? const Color(0xFFF4ECFF) : const Color(0xFFFFF0E6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2D1FC)),
      ),
      child: Row(
        children: [
          Icon(
            isComplete ? Icons.task_alt : Icons.warning_amber_rounded,
            size: 36,
            color: isComplete
                ? SocialPrototypeColors.primaryPurple
                : SocialPrototypeColors.copperAccent,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isComplete
                      ? 'All Required Questions Answered'
                      : 'Incomplete Responses',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isComplete
                      ? 'You can review and adjust any answer before saving.'
                      : 'Please answer all required questions before saving.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SocialPrototypeColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDormantSubmissionNotice(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F6F0),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            size: 20,
            color: SocialPrototypeColors.copperAccent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Your answers remain a private draft in this session. Submission is unavailable until server response processing is enabled.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: SocialPrototypeColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
