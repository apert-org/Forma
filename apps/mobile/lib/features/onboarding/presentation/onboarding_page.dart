import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../core/quantity.dart';
import '../../../design_system/components.dart';
import '../../../design_system/entry_frame.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/ruler_field.dart';
import '../../../design_system/tokens.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../workouts/application/workout_provider.dart';
import '../../workouts/domain/workout_plan.dart' show diaryDate;
import '../application/onboarding_provider.dart';
import '../domain/onboarding_plan.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({this.initialStep = 0, super.key});
  final int initialStep;
  @override
  Widget build(BuildContext context) => _ProfileForm(initialStep: initialStep);
}

/// An ordinary, prefilled editor. It has no welcome, progress or next steps.
class ProfileEditorPage extends StatelessWidget {
  const ProfileEditorPage({super.key});
  @override
  Widget build(BuildContext context) => const _ProfileForm(editing: true);
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({this.initialStep = 0, this.editing = false});
  final int initialStep;
  final bool editing;
  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm>
    with SingleTickerProviderStateMixin {
  late final _exit = AnimationController(
    vsync: this,
    duration: FormaMotion.outgoing,
    value: 1,
  );
  final _name = TextEditingController();
  Map<String, dynamic> _original = {};
  String? _profileId, _error, _ageError, _heightError, _weightError;
  bool _loading = true, _saving = false;
  late int _step = widget.initialStep.clamp(0, 5);
  String _goal = 'muscle',
      _gender = 'male',
      _activity = 'moderate',
      _experience = 'intermediate';
  final _ageInput = TextEditingController(),
      _heightInput = TextEditingController(),
      _weightInput = TextEditingController();
  int? _integer(TextEditingController input) =>
      RegExp(r'^\d+$').hasMatch(input.text.trim())
      ? int.tryParse(input.text.trim())
      : null;
  int? get _age => _integer(_ageInput);
  int? get _height => _integer(_heightInput);
  double? get _weight {
    try {
      final value = parseQuantity(_weightInput.text, 1000000);
      return value == null ? null : value / 1000000;
    } catch (_) {
      return null;
    }
  }

  bool _validateBody() {
    String? ageErr, heightErr, weightErr;
    if (_ageInput.text.trim().isNotEmpty &&
        (_age == null || _age! < 14 || _age! > 99)) {
      ageErr = 'Enter an age between 14 and 99 years';
    }
    if (_heightInput.text.trim().isNotEmpty &&
        (_height == null || _height! < 120 || _height! > 240)) {
      heightErr = 'Enter a height between 120 and 240 cm';
    }
    if (_weightInput.text.trim().isNotEmpty &&
        (_weight == null || _weight! < 35 || _weight! > 250)) {
      weightErr = 'Enter a weight between 35 and 250 kg';
    }
    _ageError = ageErr;
    _heightError = heightErr;
    _weightError = weightErr;
    return ageErr == null && heightErr == null && weightErr == null;
  }

  @override
  void initState() {
    super.initState();
    for (final input in [_name, _ageInput, _heightInput, _weightInput]) {
      input.addListener(_nameChanged);
    }
    _load();
  }

  void _nameChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _exit.dispose();
    for (final input in [_name, _ageInput, _heightInput, _weightInput]) {
      input.removeListener(_nameChanged);
      input.dispose();
    }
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
      // Completed questionnaires cannot be replayed through an old deep link.
      if (!widget.editing && p?['completed'] == true) {
        context.go('/today');
        return;
      }
      if (widget.editing && p == null) {
        context.go('/onboarding');
        return;
      }
      setState(() {
        _profileId = profile.id;
        _original = p ?? {};
        _name.text = p?['name'] as String? ?? profile.displayName ?? '';
        _goal = p?['goal'] as String? ?? _goal;
        _gender = p?['gender'] as String? ?? _gender;
        _activity = p?['activity'] as String? ?? _activity;
        _experience = p?['experience'] as String? ?? _experience;
        _ageInput.text = quantityText((p?['age'] as num?)?.toInt(), 1);
        _heightInput.text = quantityText((p?['height'] as num?)?.toInt(), 1);
        _weightInput.text = quantityText(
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

  OnboardingPlan? get _plan =>
      _age == null || _height == null || _weight == null
      ? null
      : OnboardingPlan(
          goal: _goal,
          gender: _gender,
          age: _age!,
          heightCm: _height!,
          weightKg: _weight!,
          activity: _activity,
          experience: _experience,
        );

  void _go(int step) {
    if (_saving || step == _step) return;
    if (_step == 3 && step > _step && !_validateBody()) {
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
    if (_saving || _loading || _profileId == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_validateBody()) {
      setState(() {
        _error = widget.editing
            ? 'Check your body metrics and fix the highlighted fields.'
            : null;
      });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final plan = _plan;
      final payload = <String, dynamic>{
        ..._original,
        'name': _name.text.trim(),
        'goal': _goal,
        'gender': _gender,
        'age': _age,
        'height': _height,
        'weight': _weight,
        'weight_text': _weight == null
            ? null
            : quantityText((_weight! * 1000000).round(), 1000000),
        'activity': _activity,
        'experience': _experience,
        'completed': true,
        'step': 5,
      };
      if (widget.editing) {
        // The questionnaire is not a nutrition calculator when editing a name,
        // body parameter or training preference. Preserve the actual target.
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
        await ref.read(profileSaveProvider)(_profileId!, payload);
      } else {
        payload.addAll({
          'days': OnboardingPlan.daysForExperience(_experience),
          'target_kcal': plan?.targetKcal,
          'protein_g': plan?.proteinG,
          'fat_g': plan?.fatG,
          'carbs_g': plan?.carbsG,
          'water_ml': plan == null ? null : (plan.waterL * 1000).round(),
        });
        final zone = await ref.read(deviceZoneProvider)();
        await ref.read(onboardingSaveProvider)(_profileId!, payload, zone);
      }
      if (!mounted) return;
      if (widget.editing && context.canPop()) {
        context.pop();
      } else {
        if (!widget.editing && !MediaQuery.disableAnimationsOf(context)) {
          await _exit.reverse().orCancel;
          if (!mounted) return;
        }
        context.go('/today');
      }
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

  bool get _dirty =>
      widget.editing &&
      _original.isNotEmpty &&
      (_name.text.trim() != (_original['name'] ?? '') ||
          _goal != _original['goal'] ||
          _gender != _original['gender'] ||
          _ageInput.text.trim() !=
              quantityText((_original['age'] as num?)?.toInt(), 1) ||
          _heightInput.text.trim() !=
              quantityText((_original['height'] as num?)?.toInt(), 1) ||
          _weightInput.text.trim() !=
              quantityText(
                _original['weight'] is num
                    ? ((_original['weight'] as num) * 1000000).round()
                    : null,
                1000000,
              ) ||
          _activity != _original['activity'] ||
          _experience != _original['experience']);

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
      // Explicit pop follows the confirmed discard, bypassing PopScope's system-back gate.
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
    final editing = widget.editing;
    final footer = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_profileId != null && _error != null) ...[
          FormaStatus(kind: FormaStatusKind.error, message: _error!),
          const SizedBox(height: 12),
        ],
        if (_profileId != null && !_loading)
          FormaButton(
            key: ValueKey(
              editing
                  ? 'profile_save_btn'
                  : _step == 0
                  ? 'onboarding_start_btn'
                  : _step == 4
                  ? 'onboarding_calculate_btn'
                  : _step == 5
                  ? 'onboarding_finish_btn'
                  : 'onboarding_next_btn_$_step',
            ),
            label: editing
                ? 'Save changes'
                : _step == 0
                ? 'Set up Forma'
                : _step == 4
                ? 'See targets'
                : _step == 5
                ? 'Open Forma'
                : 'Continue',
            loading: _saving,
            onPressed: _saving
                ? null
                : editing || _step == 5
                ? _save
                : () => _go(_step + 1),
          ),
      ],
    );
    return PopScope(
      canPop: !_saving && (editing ? !_dirty : _step == 0),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) {
          if (editing) {
            _leave();
          } else {
            _go(_step - 1);
          }
        }
      },
      child: FormaEntryFade(
        animation: _exit,
        child: FormaEntryFrame(
          onBack: editing
              ? _leave
              : _step > 0
              ? () => _go(_step - 1)
              : null,
          caption: editing
              ? 'Profile'
              : _step == 0
              ? null
              : '${_step.toString().padLeft(2, '0')} / 05',
          progress: editing || _step == 0 ? null : _step / 5,
          contentKey: _loading
              ? 'loading'
              : editing
              ? 'editor'
              : _step,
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
                : _profileId == null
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
                : editing
                ? _editor()
                : _stage(),
          ),
        ),
      ),
    );
  }

  Widget _stage() => switch (_step) {
    0 => _welcome(),
    1 => _section(
      'What is your goal?',
      'Pick what matters most right now.',
      _goals(),
    ),
    2 => _section('About you', 'What should we call you?', _identity()),
    3 => _section(
      'Body metrics',
      'A starting point for your daily targets.',
      _body(),
    ),
    4 => _section(
      'Activity level',
      'Choose your typical daily movement and training experience.',
      _activityFields(),
    ),
    _ => _result(),
  };

  Widget _welcome() {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: FormaTokens.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'WORKOUTS · NUTRITION · PROGRESS',
                style: t.labelSmall?.copyWith(
                  letterSpacing: 1.2,
                  color: p.secondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              style: t.headlineLarge?.copyWith(
                fontSize: largeText ? 38 : 50,
                height: 1.03,
                letterSpacing: -2.0,
                fontWeight: FontWeight.w700,
                color: p.text,
              ),
              children: [
                const TextSpan(text: 'At your\n'),
                TextSpan(
                  text: 'own pace.',
                  style: TextStyle(color: p.accentText),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Everything essential. Nothing extra.',
          style: t.bodyLarge?.copyWith(
            fontSize: 17,
            height: 1.45,
            color: p.secondary,
          ),
        ),
      ],
    );
  }

  Widget _section(String title, String description, Widget child) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FormaEntryHeading(title, description),
      const SizedBox(height: 32),
      child,
    ],
  );

  Widget _editor() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const FormaEntryHeading(
        'Your metrics',
        'Update what you need. Leave unknown values blank.',
      ),
      const SizedBox(height: 32),
      _identity(),
      const SizedBox(height: 32),
      _label('Goal'),
      const SizedBox(height: 12),
      _goals(),
      const SizedBox(height: 32),
      _label('Body metrics'),
      const SizedBox(height: 12),
      _body(),
      const SizedBox(height: 32),
      _label('Activity'),
      const SizedBox(height: 12),
      _activityFields(),
      const SizedBox(height: 24),
      FormaButton(
        label: 'Nutrition goals',
        secondary: true,
        onPressed: _openNutritionGoals,
      ),
    ],
  );

  Widget _label(String text) =>
      Text(text, style: Theme.of(context).textTheme.titleMedium);

  Widget _identity() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const ValueKey('onboarding_name_input'),
        controller: _name,
        maxLength: 80,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.givenName],
        decoration: InputDecoration(
          labelText: 'Name',
          hintText: 'Optional',
          counterText: '',
          prefixIconConstraints: const BoxConstraints(
            minWidth: 44,
            minHeight: 44,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 14, right: 8),
            child: FormaIcon(
              FormaSymbol.profile,
              size: 18,
              color: FormaPalette.of(context).secondary,
            ),
          ),
        ),
      ),
      const SizedBox(height: 24),
      FormaSegmentBar<String>(
        items: const {'male': 'Male', 'female': 'Female'},
        selected: _gender,
        onSelected: (v) => setState(() => _gender = v),
      ),
    ],
  );

  Widget _goals() {
    const items = [
      ('cut', 'Lose weight', 'Steady, sustainable pace', FormaSymbol.body),
      (
        'muscle',
        'Build muscle',
        'Strength and consistency',
        FormaSymbol.workouts,
      ),
      (
        'maintain',
        'Maintain shape',
        'Keep your current balance',
        FormaSymbol.target,
      ),
      ('active', 'Stay active', 'Start with a habit', FormaSymbol.sparkle),
    ];
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _option(
            items[i].$2,
            items[i].$3,
            _goal == items[i].$1,
            () => setState(() => _goal = items[i].$1),
            leading: FormaIcon(items[i].$4, size: 18),
          ),
        ],
      ],
    );
  }

  Widget _activityFields() {
    const items = [
      ('sedentary', 'Sedentary', 'Most of the day at a desk', FormaSymbol.moon),
      (
        'moderate',
        'Moderately active',
        'Walks and regular workouts',
        FormaSymbol.calendar,
      ),
      ('high', 'Very active', 'Lots of movement every day', FormaSymbol.trophy),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _option(
            items[i].$2,
            items[i].$3,
            _activity == items[i].$1,
            () => setState(() => _activity = items[i].$1),
            leading: FormaIcon(items[i].$4, size: 18),
          ),
        ],
        const SizedBox(height: 28),
        _label('Training experience'),
        const SizedBox(height: 12),
        FormaSegmentBar<String>(
          items: const {
            'beginner': 'Beginner',
            'intermediate': '1–3 years',
            'advanced': '3+ years',
          },
          selected: _experience,
          onSelected: (v) => setState(() => _experience = v),
        ),
      ],
    );
  }

  Widget _option(
    String title,
    String subtitle,
    bool selected,
    VoidCallback onTap, {
    Widget? leading,
  }) => FormaOptionCard(
    title: title,
    subtitle: subtitle,
    selected: selected,
    leading: leading,
    onTap: onTap,
  );

  Widget _body() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Drag the ruler or tap a value. Unknown metrics can be left blank.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: 16),
      FormaRulerField(
        key: const ValueKey('ruler_field_age'),
        rulerKey: const ValueKey('ruler_age'),
        fieldKey: const ValueKey('input_age'),
        label: 'Age, years',
        unit: 'years',
        controller: _ageInput,
        min: 14,
        max: 99,
        step: 1,
        anchor: 28,
        decimals: 0,
        majorEvery: 5,
        labelEvery: 10,
        pixelsPerStep: 14,
        error: _ageError,
        onChanged: () {
          if (_ageError != null || _error != null) {
            setState(() {
              _ageError = null;
              if (widget.editing) _error = null;
            });
          }
        },
      ),
      const SizedBox(height: 12),
      FormaRulerField(
        key: const ValueKey('ruler_field_height'),
        rulerKey: const ValueKey('ruler_height'),
        fieldKey: const ValueKey('input_height'),
        label: 'Height, cm',
        unit: 'cm',
        controller: _heightInput,
        min: 120,
        max: 240,
        step: 1,
        anchor: 172,
        decimals: 0,
        majorEvery: 5,
        labelEvery: 10,
        pixelsPerStep: 11,
        error: _heightError,
        onChanged: () {
          if (_heightError != null || _error != null) {
            setState(() {
              _heightError = null;
              if (widget.editing) _error = null;
            });
          }
        },
      ),
      const SizedBox(height: 12),
      FormaRulerField(
        key: const ValueKey('ruler_field_weight'),
        rulerKey: const ValueKey('ruler_weight'),
        fieldKey: const ValueKey('input_weight'),
        label: 'Weight, kg',
        unit: 'kg',
        controller: _weightInput,
        min: 35,
        max: 250,
        step: 0.5,
        anchor: 70,
        decimals: 1,
        majorEvery: 1,
        labelEvery: 5,
        pixelsPerStep: 12,
        error: _weightError,
        onChanged: () {
          if (_weightError != null || _error != null) {
            setState(() {
              _weightError = null;
              if (widget.editing) _error = null;
            });
          }
        },
      ),
    ],
  );

  Widget _result() {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final plan = _plan;
    final weeklyCount = OnboardingPlan.workoutsForExperience(_experience);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormaEntryHeading(
          'Initial targets',
          plan == null ? 'You can continue without a target and set it later.' : 'Estimated from your answers. You can adjust targets in your profile.',
        ),
        const SizedBox(height: 28),
        FormaIsland(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Nutrition target',
                style: t.labelMedium?.copyWith(color: p.secondary),
              ),
              const SizedBox(height: 8),
              Text(
                plan == null
                    ? 'Calculate later'
                    : '${formaNumber(plan.targetKcal, decimals: 0)} kcal',
                style: t.headlineLarge?.copyWith(
                  fontFeatures: FormaText.figures,
                ),
              ),
              const SizedBox(height: 16),
              FormaMacroPanel(
                kcal: plan?.targetKcal.toDouble(),
                proteinG: plan?.proteinG.toDouble(),
                fatG: plan?.fatG.toDouble(),
                carbsG: plan?.carbsG.toDouble(),
                showHero: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FormaIsland(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: FormaIcon(
                      FormaSymbol.workouts,
                      size: 20,
                      color: p.accentText,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Workouts', style: t.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          'Suggested rhythm: ${formaCount(weeklyCount, 'workout')} per week. Choose days and exercises in your program.',
                          style: t.bodySmall?.copyWith(color: p.secondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, thickness: 0.5, color: p.hairline),
              ),
              Row(
                children: [
                  FormaIcon(FormaSymbol.water, size: 20, color: p.accentText),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Water', style: t.titleSmall)),
                  const SizedBox(width: 8),
                  Text(
                    plan == null
                        ? 'Add weight'
                        : '${formaNumber(plan.waterL)} L/day',
                    style: t.titleSmall?.copyWith(
                      color: plan == null ? p.secondary : p.text,
                      fontFeatures: FormaText.figures,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FormaButton(
          label: 'Edit answers',
          secondary: true,
          onPressed: () => _go(1),
        ),
      ],
    );
  }
}
