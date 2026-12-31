import 'package:flutter/material.dart';

import '../../../design_system/design_system.dart';
import '../domain/onboarding_plan.dart';

/// Maps legacy goal identifiers to the canonical onboarding goal values so
/// migrated profiles display the matching selection.
String normalizeOnboardingGoal(String? raw) => switch (raw) {
  'weight_loss' || 'cut' => 'cut',
  'strength' || 'muscle' => 'muscle',
  'maintain' => 'maintain',
  'endurance' || 'active' => 'active',
  _ => 'muscle',
};

class OnboardingWelcomeSection extends StatelessWidget {
  const OnboardingWelcomeSection({super.key});

  @override
  Widget build(BuildContext context) {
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
}

class OnboardingStepSection extends StatelessWidget {
  const OnboardingStepSection({
    super.key,
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FormaEntryHeading(title, description),
      const SizedBox(height: 32),
      child,
    ],
  );
}

class OnboardingIdentitySection extends StatelessWidget {
  const OnboardingIdentitySection({
    super.key,
    required this.nameController,
    required this.gender,
    required this.onGenderChanged,
  });

  final TextEditingController nameController;
  final String gender;
  final ValueChanged<String> onGenderChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        key: const ValueKey('onboarding_name_input'),
        controller: nameController,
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
        selected: gender,
        onSelected: onGenderChanged,
      ),
    ],
  );
}

class OnboardingGoalsSection extends StatelessWidget {
  const OnboardingGoalsSection({
    super.key,
    required this.goal,
    required this.onGoalChanged,
  });

  final String goal;
  final ValueChanged<String> onGoalChanged;

  @override
  Widget build(BuildContext context) {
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
          FormaOptionCard(
            title: items[i].$2,
            subtitle: items[i].$3,
            selected: goal == items[i].$1,
            leading: FormaIcon(items[i].$4, size: 18),
            onTap: () => onGoalChanged(items[i].$1),
          ),
        ],
      ],
    );
  }
}

class OnboardingActivitySection extends StatelessWidget {
  const OnboardingActivitySection({
    super.key,
    required this.activity,
    required this.experience,
    required this.onActivityChanged,
    required this.onExperienceChanged,
  });

  final String activity;
  final String experience;
  final ValueChanged<String> onActivityChanged;
  final ValueChanged<String> onExperienceChanged;

  @override
  Widget build(BuildContext context) {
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
          FormaOptionCard(
            title: items[i].$2,
            subtitle: items[i].$3,
            selected: activity == items[i].$1,
            leading: FormaIcon(items[i].$4, size: 18),
            onTap: () => onActivityChanged(items[i].$1),
          ),
        ],
        const SizedBox(height: 28),
        Text(
          'Training experience',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        FormaSegmentBar<String>(
          items: const {
            'beginner': 'Beginner',
            'intermediate': '1–3 years',
            'advanced': '3+ years',
          },
          selected: experience,
          onSelected: onExperienceChanged,
        ),
      ],
    );
  }
}

class OnboardingBodyMetricsSection extends StatelessWidget {
  const OnboardingBodyMetricsSection({
    super.key,
    required this.ageInput,
    required this.heightInput,
    required this.weightInput,
    required this.ageError,
    required this.heightError,
    required this.weightError,
    required this.onAgeChanged,
    required this.onHeightChanged,
    required this.onWeightChanged,
  });

  final TextEditingController ageInput;
  final TextEditingController heightInput;
  final TextEditingController weightInput;
  final String? ageError;
  final String? heightError;
  final String? weightError;
  final VoidCallback onAgeChanged;
  final VoidCallback onHeightChanged;
  final VoidCallback onWeightChanged;

  @override
  Widget build(BuildContext context) => Column(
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
        controller: ageInput,
        min: 14,
        max: 99,
        step: 1,
        anchor: 28,
        decimals: 0,
        majorEvery: 5,
        labelEvery: 10,
        pixelsPerStep: 14,
        error: ageError,
        onChanged: onAgeChanged,
      ),
      const SizedBox(height: 12),
      FormaRulerField(
        key: const ValueKey('ruler_field_height'),
        rulerKey: const ValueKey('ruler_height'),
        fieldKey: const ValueKey('input_height'),
        label: 'Height, cm',
        unit: 'cm',
        controller: heightInput,
        min: 120,
        max: 240,
        step: 1,
        anchor: 172,
        decimals: 0,
        majorEvery: 5,
        labelEvery: 10,
        pixelsPerStep: 11,
        error: heightError,
        onChanged: onHeightChanged,
      ),
      const SizedBox(height: 12),
      FormaRulerField(
        key: const ValueKey('ruler_field_weight'),
        rulerKey: const ValueKey('ruler_weight'),
        fieldKey: const ValueKey('input_weight'),
        label: 'Weight, kg',
        unit: 'kg',
        controller: weightInput,
        min: 35,
        max: 250,
        step: 0.5,
        anchor: 70,
        decimals: 1,
        majorEvery: 1,
        labelEvery: 5,
        pixelsPerStep: 12,
        error: weightError,
        onChanged: onWeightChanged,
      ),
    ],
  );
}

class OnboardingResultSection extends StatelessWidget {
  const OnboardingResultSection({
    super.key,
    required this.plan,
    required this.experience,
    required this.onEditAnswers,
  });

  final OnboardingPlan? plan;
  final String experience;
  final VoidCallback onEditAnswers;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    final weeklyCount = OnboardingPlan.workoutsForExperience(experience);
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
                    : '${formaNumber(plan!.targetKcal, decimals: 0)} kcal',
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
                        : '${formaNumber(plan!.waterL)} L/day',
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
          onPressed: onEditAnswers,
        ),
      ],
    );
  }
}
