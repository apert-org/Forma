import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/profile/local_profile_provider.dart';
import '../../../core/quantity.dart';
import '../../../design_system/design_system.dart';
import '../../workouts/application/workout_provider.dart';
import '../application/onboarding_provider.dart';
import '../domain/onboarding_plan.dart';
import 'onboarding_sections.dart';
import 'profile_editor_page.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({this.initialStep = 0, super.key});

  final int initialStep;

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage>
    with SingleTickerProviderStateMixin, OnboardingMetricsMixin {
  late final _exit = AnimationController(
    vsync: this,
    duration: FormaMotion.outgoing,
    value: 1,
  );
  final _name = TextEditingController();
  Map<String, dynamic> _original = {};
  bool _loaded = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  late int _step = widget.initialStep.clamp(0, 5);
  String _goal = 'muscle';
  String _gender = 'male';
  String _activity = 'moderate';
  String _experience = 'intermediate';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _exit.dispose();
    _name.dispose();
    disposeMetricsControllers();
    super.dispose();
  }

  Future<void> _retryLoad() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    ref.invalidate(activeProfileProvider);
    ref.invalidate(workoutSetupProvider);
    await _load();
  }

  Future<void> _load() async {
    try {
      final profile = await ref.read(activeProfileProvider.future);
      final p = await ref.read(workoutSetupProvider.future);
      if (!mounted) return;
      if (p?['completed'] == true) {
        context.go('/today');
        return;
      }
      setState(() {
        _loaded = true;
        _original = p ?? {};
        _name.text = p?['name'] as String? ?? profile.displayName ?? '';
        _goal = normalizeOnboardingGoal(p?['goal'] as String?);
        _gender = p?['gender'] as String? ?? _gender;
        _activity = p?['activity'] as String? ?? _activity;
        _experience = p?['experience'] as String? ?? _experience;
        ageInput.text = quantityText((p?['age'] as num?)?.toInt(), 1);
        heightInput.text = quantityText((p?['height'] as num?)?.toInt(), 1);
        weightInput.text = quantityText(
          p?['weight'] is num
              ? ((p!['weight'] as num) * 1000000).round()
              : null,
          1000000,
        );
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not open profile. Please try again.';
        });
      }
    }
  }

  OnboardingPlan? get _plan {
    final age = parsedAge;
    final height = parsedHeight;
    final weight = parsedWeight;
    if (age == null || height == null || weight == null) return null;
    return OnboardingPlan(
      goal: _goal,
      gender: _gender,
      age: age,
      heightCm: height,
      weightKg: weight,
      activity: _activity,
      experience: _experience,
    );
  }

  void _go(int step) {
    if (_saving || step == _step) return;
    if (_step == 3 && step > _step && !validateBodyMetrics()) {
      setState(() {});
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step.clamp(0, 5);
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving || _loading || !_loaded) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!validateBodyMetrics()) {
      setState(() {});
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final plan = _plan;
      final weight = parsedWeight;
      final payload = <String, dynamic>{
        ..._original,
        'name': _name.text.trim(),
        'goal': _goal,
        'gender': _gender,
        'age': parsedAge,
        'height': parsedHeight,
        'weight': weight,
        'weight_text': weight == null
            ? null
            : quantityText((weight * 1000000).round(), 1000000),
        'activity': _activity,
        'experience': _experience,
        'completed': true,
        'step': 5,
        'days': OnboardingPlan.daysForExperience(_experience),
        'target_kcal': plan?.targetKcal,
        'protein_g': plan?.proteinG,
        'fat_g': plan?.fatG,
        'carbs_g': plan?.carbsG,
        'water_ml': plan == null ? null : (plan.waterL * 1000).round(),
      };
      final zone = await ref.read(deviceZoneProvider)();
      await ref.read(onboardingSaveProvider)(payload, zone);
      if (!mounted) return;
      if (!MediaQuery.disableAnimationsOf(context)) {
        await _exit.reverse().orCancel;
        if (!mounted) return;
      }
      context.go('/today');
    } on TickerCanceled {
      return;
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not save profile. Your answers are still here—please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _stage() => switch (_step) {
    0 => const OnboardingWelcomeSection(),
    1 => OnboardingStepSection(
      title: 'What is your goal?',
      description: 'Pick what matters most right now.',
      child: OnboardingGoalsSection(
        goal: _goal,
        onGoalChanged: (v) => setState(() => _goal = v),
      ),
    ),
    2 => OnboardingStepSection(
      title: 'About you',
      description: 'What should we call you?',
      child: OnboardingIdentitySection(
        nameController: _name,
        gender: _gender,
        onGenderChanged: (v) => setState(() => _gender = v),
      ),
    ),
    3 => OnboardingStepSection(
      title: 'Body metrics',
      description: 'A starting point for your daily targets.',
      child: OnboardingBodyMetricsSection(
        ageInput: ageInput,
        heightInput: heightInput,
        weightInput: weightInput,
        ageError: ageError,
        heightError: heightError,
        weightError: weightError,
        onAgeChanged: () {
          if (ageError != null) setState(() => ageError = null);
        },
        onHeightChanged: () {
          if (heightError != null) setState(() => heightError = null);
        },
        onWeightChanged: () {
          if (weightError != null) setState(() => weightError = null);
        },
      ),
    ),
    4 => OnboardingStepSection(
      title: 'Activity level',
      description:
          'Choose your typical daily movement and training experience.',
      child: OnboardingActivitySection(
        activity: _activity,
        experience: _experience,
        onActivityChanged: (v) => setState(() => _activity = v),
        onExperienceChanged: (v) => setState(() => _experience = v),
      ),
    ),
    _ => OnboardingResultSection(
      plan: _plan,
      experience: _experience,
      onEditAnswers: () => _go(1),
    ),
  };

  @override
  Widget build(BuildContext context) {
    final footer = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loaded && _error != null) ...[
          FormaStatus(kind: FormaStatusKind.error, message: _error!),
          const SizedBox(height: 12),
        ],
        if (_loaded && !_loading)
          FormaButton(
            key: ValueKey(
              _step == 0
                  ? 'onboarding_start_btn'
                  : _step == 4
                  ? 'onboarding_calculate_btn'
                  : _step == 5
                  ? 'onboarding_finish_btn'
                  : 'onboarding_next_btn_$_step',
            ),
            label: _step == 0
                ? 'Set up Forma'
                : _step == 4
                ? 'See targets'
                : _step == 5
                ? 'Open Forma'
                : 'Continue',
            loading: _saving,
            onPressed: _saving
                ? null
                : _step == 5
                ? _save
                : () => _go(_step + 1),
          ),
      ],
    );
    return PopScope(
      canPop: !_saving && _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) {
          _go(_step - 1);
        }
      },
      child: FormaEntryFade(
        animation: _exit,
        child: FormaEntryFrame(
          onBack: _step > 0 ? () => _go(_step - 1) : null,
          caption: _step == 0
              ? null
              : '${_step.toString().padLeft(2, '0')} / 05',
          progress: _step == 0 ? null : _step / 5,
          contentKey: _loading ? 'loading' : _step,
          footer: footer,
          child: AbsorbPointer(
            absorbing: _saving,
            child: _loading
                ? const Center(
                    child: FormaDelayedReveal(
                      child: FormaStatus(
                        kind: FormaStatusKind.loading,
                        message: 'Loading profile…',
                      ),
                    ),
                  )
                : !_loaded
                ? Center(
                    child: FormaStatus(
                      kind: FormaStatusKind.error,
                      message:
                          _error ?? 'Could not load profile. Please try again.',
                      action: FormaButton(
                        label: 'Retry',
                        secondary: true,
                        onPressed: _retryLoad,
                      ),
                    ),
                  )
                : _stage(),
          ),
        ),
      ),
    );
  }
}
