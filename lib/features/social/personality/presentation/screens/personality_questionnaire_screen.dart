import 'package:flutter/material.dart';
import 'package:andril_mobile/features/social/profile/screens/social_profile_prototype.dart';
import '../../domain/entities/personality_questionnaire.dart';
import '../viewmodels/personality_questionnaire_viewmodel.dart';

/// Presentation screen for the interactive Personality Questionnaire.
///
/// Follows M5 Personality & Privacy Governance:
/// - Renders canonical questions dynamically from the authoritative definition.
/// - Single-choice selection per question with distinct active/unselected visual styling.
/// - Required questions enforce selection before advancing or completing.
/// - Provides full support for loading, empty, access denied, and service unavailable states.
class PersonalityQuestionnaireScreen extends StatefulWidget {
  final PersonalityQuestionnaireViewModel viewModel;
  final VoidCallback? onComplete;
  final VoidCallback? onCancel;

  const PersonalityQuestionnaireScreen({
    super.key,
    required this.viewModel,
    this.onComplete,
    this.onCancel,
  });

  @override
  State<PersonalityQuestionnaireScreen> createState() =>
      _PersonalityQuestionnaireScreenState();
}

class _PersonalityQuestionnaireScreenState
    extends State<PersonalityQuestionnaireScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
    if (widget.viewModel.status == PersonalityQuestionnaireStatus.initial) {
      widget.viewModel.loadQuestionnaire();
    }
  }

  @override
  void didUpdateWidget(covariant PersonalityQuestionnaireScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_onViewModelChanged);
      widget.viewModel.addListener(_onViewModelChanged);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = SocialProfilePresentation.theme;
    final vm = widget.viewModel;

    return Theme(
      data: theme,
      child: Scaffold(
        backgroundColor: SocialPrototypeColors.creamBackground,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildTopBar(vm),
              Expanded(child: _buildBody(context, vm, theme)),
              const SizedBox(
                height: 44,
                width: double.infinity,
                child: CustomPaint(painter: SocialSetupWavesPainter()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(PersonalityQuestionnaireViewModel vm) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 20, 2),
        child: Row(
          children: [
            IconButton(
              key: const Key('cancel_quiz_button'),
              tooltip: 'Cancel questionnaire',
              onPressed: () {
                vm.cancelDraft();
                widget.onCancel?.call();
              },
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 24,
                color: SocialPrototypeColors.s01Purple,
              ),
            ),
            const Spacer(),
            Semantics(
              label: 'Social community',
              child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Color(0xFFF6DBC7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.groups_rounded,
                  color: SocialPrototypeColors.copperAccent,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildBody(
    BuildContext context,
    PersonalityQuestionnaireViewModel vm,
    ThemeData theme,
  ) {
    if (vm.isAccessDenied) {
      return _buildAccessDeniedState(theme, vm);
    }

    if (vm.isServiceUnavailable) {
      return _buildServiceUnavailableState(theme, vm);
    }

    if (vm.status == PersonalityQuestionnaireStatus.error) {
      return _buildErrorState(theme, vm);
    }

    if (vm.isLoading || vm.questionnaire == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final question = vm.currentQuestion;
    if (question == null) {
      return _buildEmptyState(theme, vm);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text.rich(
            TextSpan(children: [
              TextSpan(
                text: 'Discover Your\n',
                style: TextStyle(color: SocialPrototypeColors.s01Purple),
              ),
              TextSpan(
                text: 'Personality Style',
                style: TextStyle(color: SocialPrototypeColors.copperAccent),
              ),
            ]),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -.5,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Answer these optional questions to improve your Social matching.',
            style: TextStyle(
              fontSize: 14.5,
              height: 1.35,
              color: SocialPrototypeColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          _buildAnswerScaleLegend(vm.currentQuestion, theme),
          const SizedBox(height: 18),
          _buildProgressBar(vm, theme),
          const SizedBox(height: 14),
          _buildQuestionHeader(question, vm, theme),
          const SizedBox(height: 12),
          ..._buildOptionCards(question, vm, theme),
          const SizedBox(height: 12),
          _buildNavigationControls(vm, theme),
        ],
      ),
    );
  }

  Widget _buildAnswerScaleLegend(
    PersonalityQuestion? question,
    ThemeData theme,
  ) {
    if (question == null || question.options.length != 5) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF0E8DF), width: 1.2),
        ),
        child: Text(
          'How to answer',
          style: theme.textTheme.titleSmall?.copyWith(
            color: SocialPrototypeColors.s01Purple,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0E8DF), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How to answer',
            style: theme.textTheme.titleSmall?.copyWith(
              color: SocialPrototypeColors.s01Purple,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0;
                    index < question.options.length;
                    index++) ...[
                  if (index > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: SizedBox(
                        height: 16,
                        child: VerticalDivider(
                          width: 1,
                          color: Color(0xFFE2D6CB),
                        ),
                      ),
                    ),
                  Text(
                    '${index + 1} = ${question.options[index].label}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SocialPrototypeColors.s01Purple,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(
    PersonalityQuestionnaireViewModel vm,
    ThemeData theme,
  ) {
    final current = vm.currentQuestionIndex + 1;
    final total = vm.totalQuestions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Question $current of $total',
          style: theme.textTheme.titleMedium?.copyWith(
            color: SocialPrototypeColors.s01Purple,
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -.3,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: vm.progress,
            minHeight: 5,
            backgroundColor: SocialPrototypeColors.borderSubtle,
            valueColor: const AlwaysStoppedAnimation<Color>(
              SocialPrototypeColors.s01Purple,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionHeader(
    PersonalityQuestion question,
    PersonalityQuestionnaireViewModel vm,
    ThemeData theme,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF0E8DF), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDEEE3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Q${vm.currentQuestionIndex + 1}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SocialPrototypeColors.s01Purple,
                  ),
                ),
              ),
              if (question.isRequired) ...[
                const SizedBox(width: 8),
                Text(
                  'Required',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: SocialPrototypeColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            question.prompt,
            style: const TextStyle(
              fontSize: 17,
              height: 1.32,
              fontWeight: FontWeight.w700,
              color: SocialPrototypeColors.s01Purple,
              letterSpacing: -.2,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOptionCards(
    PersonalityQuestion question,
    PersonalityQuestionnaireViewModel vm,
    ThemeData theme,
  ) {
    final selectedOptionId = vm.selectedOptionForCurrentQuestion();

    return question.options.map((option) {
      final isSelected = option.id == selectedOptionId;

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          key: Key('option_${option.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => vm.selectOption(option.id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFF4ECFF) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected
                    ? SocialPrototypeColors.primaryPurple
                    : const Color(0xFFF0E8DF),
                width: isSelected ? 1.8 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .025),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isSelected
                      ? SocialPrototypeColors.primaryPurple
                      : SocialPrototypeColors.iconInactive,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    option.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected
                          ? SocialPrototypeColors.s01Purple
                          : SocialPrototypeColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildNavigationControls(
      PersonalityQuestionnaireViewModel vm, ThemeData theme) {
    final hasPrev = vm.hasPreviousQuestion;
    final isLast = vm.isLastQuestion;
    final currentQ = vm.currentQuestion;
    final currentAnswer = vm.selectedOptionForCurrentQuestion();
    final canAdvance = currentQ == null ||
        !currentQ.isRequired ||
        (currentAnswer != null && currentAnswer.isNotEmpty);

    return Row(
      children: [
        if (hasPrev) ...[
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                key: const Key('prev_question_button'),
                onPressed: vm.previousQuestion,
                child: const Text('Previous'),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 52,
            child: FilledButton(
              key: Key(isLast ? 'finish_quiz_button' : 'next_question_button'),
              onPressed: canAdvance
                  ? () {
                      if (isLast) {
                        widget.onComplete?.call();
                      } else {
                        vm.nextQuestion();
                      }
                    }
                  : null,
              style: FilledButton.styleFrom(
                backgroundColor: SocialPrototypeColors.s01Purple,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: Text(isLast ? 'Review Answers' : 'Continue'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccessDeniedState(
      ThemeData theme, PersonalityQuestionnaireViewModel vm) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Access Restricted', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              vm.errorMessage ??
                  'Adult eligibility verification and Social opt-in are required.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => vm.loadQuestionnaire(refresh: true),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceUnavailableState(
      ThemeData theme, PersonalityQuestionnaireViewModel vm) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_outlined,
                size: 56, color: theme.colorScheme.secondary),
            const SizedBox(height: 16),
            Text('Quiz Unavailable', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              vm.errorMessage ??
                  'The personality questionnaire is currently preparing and unavailable.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => vm.loadQuestionnaire(refresh: true),
              child: const Text('Check Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(
      ThemeData theme, PersonalityQuestionnaireViewModel vm) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Something Went Wrong', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(vm.errorMessage ?? 'Failed to load questionnaire.',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => vm.loadQuestionnaire(refresh: true),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      ThemeData theme, PersonalityQuestionnaireViewModel vm) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined,
                size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text('No Questions Available', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'No questionnaire questions were returned by the server.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => vm.loadQuestionnaire(refresh: true),
              child: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
