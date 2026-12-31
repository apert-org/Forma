import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../core/quantity.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../application/onboarding_provider.dart';
import 'onboarding_sections.dart';

/// Shared form controller mixin for body metrics parsing and validation.
mixin OnboardingMetricsMixin {
  final TextEditingController ageInput = TextEditingController();
  final TextEditingController heightInput = TextEditingController();
  final TextEditingController weightInput = TextEditingController();
  String? ageError, heightError, weightError;

  int? _integer(TextEditingController input) =>
      RegExp(r'^\d+$').hasMatch(input.text.trim())
      ? int.tryParse(input.text.trim())
      : null;

  int? get parsedAge => _integer(ageInput);
  int? get parsedHeight => _integer(heightInput);

  double? get parsedWeight {
    try {
      final value = parseQuantity(weightInput.text, 1000000);
      return value == null ? null : value / 1000000;
    } catch (_) {
      return null;
    }
  }

  bool validateBodyMetrics() {
    String? nextAgeErr, nextHeightErr, nextWeightErr;
    final age = parsedAge;
    final height = parsedHeight;
    final weight = parsedWeight;
    if (ageInput.text.trim().isNotEmpty &&
        (age == null || age < 14 || age > 99)) {
      nextAgeErr = 'Enter an age between 14 and 99 years';
    }
    if (heightInput.text.trim().isNotEmpty &&
        (height == null || height < 120 || height > 240)) {
      nextHeightErr = 'Enter a height between 120 and 240 cm';
    }
    if (weightInput.text.trim().isNotEmpty &&
        (weight == null || weight < 35 || weight > 250)) {
      nextWeightErr = 'Enter a weight between 35 and 250 kg';
    }
    ageError = nextAgeErr;
    heightError = nextHeightErr;
    weightError = nextWeightErr;
    return nextAgeErr == null && nextHeightErr == null && nextWeightErr == null;
  }

  void disposeMetricsControllers() {
    ageInput.dispose();
    heightInput.dispose();
    weightInput.dispose();
  }
}

/// An ordinary, prefilled editor. It has no welcome, progress, or next steps.
class ProfileEditorPage extends ConsumerStatefulWidget {
  const ProfileEditorPage({super.key});

  @override
  ConsumerState<ProfileEditorPage> createState() => _ProfileEditorPageState();
}

class _ProfileEditorPageState extends ConsumerState<ProfileEditorPage>
    with OnboardingMetricsMixin {
  final _name = TextEditingController();
  Map<String, dynamic> _original = {};
  bool _loaded = false;
  bool _loading = true;
  bool _saving = false;
  String? _error;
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
      if (p == null) {
        context.go('/onboarding');
        return;
      }
      setState(() {
        _loaded = true;
        _original = p;
        _name.text = p['name'] as String? ?? profile.displayName ?? '';
        _goal = normalizeOnboardingGoal(p['goal'] as String?);
        _gender = p['gender'] as String? ?? _gender;
        _activity = p['activity'] as String? ?? _activity;
        _experience = p['experience'] as String? ?? _experience;
        ageInput.text = quantityText((p['age'] as num?)?.toInt(), 1);
        heightInput.text = quantityText((p['height'] as num?)?.toInt(), 1);
        weightInput.text = quantityText(
          p['weight'] is num ? ((p['weight'] as num) * 1000000).round() : null,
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

  bool get _dirty =>
      _loaded &&
      _original.isNotEmpty &&
      (_name.text.trim() != (_original['name'] ?? '') ||
          _goal != normalizeOnboardingGoal(_original['goal'] as String?) ||
          _gender != _original['gender'] ||
          ageInput.text.trim() !=
              quantityText((_original['age'] as num?)?.toInt(), 1) ||
          heightInput.text.trim() !=
              quantityText((_original['height'] as num?)?.toInt(), 1) ||
          weightInput.text.trim() !=
              quantityText(
                _original['weight'] is num
                    ? ((_original['weight'] as num) * 1000000).round()
                    : null,
                1000000,
              ) ||
          _activity != _original['activity'] ||
          _experience != _original['experience']);

  Future<void> _save() async {
    if (_saving || _loading || !_loaded) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!validateBodyMetrics()) {
      setState(
        () =>
            _error = 'Check your body metrics and fix the highlighted fields.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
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
      };
      // Preserve the active nutrition target when editing profile details.
      final store = await ref.read(nutritionDiaryStoreProvider.future);
      final target = (await store.loadDay(
        diaryDate(ref.read(clockProvider).nowUtc().toLocal()),
      )).target;
      if (target != null) {
        payload.addAll({
          'target_kcal': target.energyKcal,
          'protein_g': target.proteinG,
          'fat_g': target.fatG,
          'carbs_g': target.carbsG,
          'water_ml': target.waterMl,
        });
      }
      await ref.read(profileSaveProvider)(payload);
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/today');
      }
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

  Future<void> _leave() async {
    if (_saving) return;
    if (_dirty) {
      final discard = await showFormaConfirmDialog(
        context: context,
        title: 'Discard changes?',
        message: 'Changes to your profile will be lost.',
        confirmLabel: 'Discard',
        cancelLabel: 'Stay',
        destructive: true,
      );
      if (discard != true || !mounted) return;
    }
    if (context.canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/today');
    }
  }

  Future<void> _openNutritionGoals() async {
    if (_dirty) {
      final go = await showFormaConfirmDialog(
        context: context,
        title: 'Unsaved changes',
        message: 'Your profile edits are not saved yet. Open nutrition goals without saving?',
        confirmLabel: 'Continue',
        cancelLabel: 'Stay',
      );
      if (go != true || !mounted) return;
    }
    if (mounted) await context.push('/nutrition/goals');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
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
            key: const ValueKey('profile_save_btn'),
            label: 'Save changes',
            loading: _saving,
            onPressed: _saving ? null : _save,
          ),
      ],
    );
    return PopScope(
      // Let _leave() guard unsaved edits on system back without rebuilding
      // the entire form on every keystroke.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) {
          unawaited(_leave());
        }
      },
      child: FormaEntryFrame(
        onBack: _leave,
        caption: 'Profile',
        contentKey: _loading ? 'loading' : 'editor',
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
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const FormaEntryHeading(
                      'Your metrics',
                      'Update what you need. Leave unknown values blank.',
                    ),
                    const SizedBox(height: 32),
                    OnboardingIdentitySection(
                      nameController: _name,
                      gender: _gender,
                      onGenderChanged: (v) => setState(() => _gender = v),
                    ),
                    const SizedBox(height: 32),
                    Text('Goal', style: t.titleMedium),
                    const SizedBox(height: 12),
                    OnboardingGoalsSection(
                      goal: _goal,
                      onGoalChanged: (v) => setState(() => _goal = v),
                    ),
                    const SizedBox(height: 32),
                    Text('Body metrics', style: t.titleMedium),
                    const SizedBox(height: 12),
                    OnboardingBodyMetricsSection(
                      ageInput: ageInput,
                      heightInput: heightInput,
                      weightInput: weightInput,
                      ageError: ageError,
                      heightError: heightError,
                      weightError: weightError,
                      onAgeChanged: () {
                        if (ageError != null || _error != null) {
                          setState(() {
                            ageError = null;
                            _error = null;
                          });
                        }
                      },
                      onHeightChanged: () {
                        if (heightError != null || _error != null) {
                          setState(() {
                            heightError = null;
                            _error = null;
                          });
                        }
                      },
                      onWeightChanged: () {
                        if (weightError != null || _error != null) {
                          setState(() {
                            weightError = null;
                            _error = null;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 32),
                    Text('Activity', style: t.titleMedium),
                    const SizedBox(height: 12),
                    OnboardingActivitySection(
                      activity: _activity,
                      experience: _experience,
                      onActivityChanged: (v) => setState(() => _activity = v),
                      onExperienceChanged: (v) =>
                          setState(() => _experience = v),
                    ),
                    const SizedBox(height: 24),
                    FormaButton(
                      label: 'Nutrition goals',
                      secondary: true,
                      onPressed: _openNutritionGoals,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
