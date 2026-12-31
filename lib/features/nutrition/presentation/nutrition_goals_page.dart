import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/quantity.dart';
import '../../../core/time/clock.dart';
import '../../../design_system/design_system.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../onboarding/domain/onboarding_plan.dart';
import '../application/nutrition_diary_provider.dart';
import '../domain/nutrition_diary.dart';

class NutritionGoalsPage extends ConsumerStatefulWidget {
  const NutritionGoalsPage({super.key});
  @override
  ConsumerState<NutritionGoalsPage> createState() => _NutritionGoalsPageState();
}

class _NutritionGoalsPageState extends ConsumerState<NutritionGoalsPage> {
  static const _ratioPresets = [
    (label: 'Balanced\n30/30/40', p: 0.30, f: 0.30, c: 0.40),
    (label: 'Cut\n35/25/40', p: 0.35, f: 0.25, c: 0.40),
    (label: 'Low carb\n35/40/25', p: 0.35, f: 0.40, c: 0.25),
  ];
  static const _waterPresets = [
    (label: '1.5 L', ml: 1500),
    (label: '2.0 L', ml: 2000),
    (label: '2.5 L', ml: 2500),
    (label: '3.0 L', ml: 3000),
  ];

  final values = List.generate(5, (_) => TextEditingController());
  late final Listenable _valuesListenable = Listenable.merge(values);
  bool loading = true, loaded = false, saving = false;
  String? error;
  OnboardingPlan? recommendedPlan;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final c in values) {
      c.dispose();
    }
    super.dispose();
  }

  double? _readValue(int index) {
    try {
      final parsed = parseQuantity(values[index].text, 1000);
      return parsed == null ? null : parsed / 1000.0;
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final store = await ref.read(nutritionDiaryStoreProvider.future);
      final target = (await store.loadDay(
        diaryDate(ref.read(clockProvider).nowUtc().toLocal()),
      )).target;

      OnboardingPlan? plan;
      try {
        final setup = await ref.read(workoutSetupProvider.future);
        if (setup != null) {
          final gender = setup['gender'] as String?;
          final age = setup['age'] as num?;
          final height = setup['height'] as num?;
          final weight = setup['weight'] as num?;
          if (gender != null &&
              age != null &&
              height != null &&
              weight != null &&
              age > 0 &&
              height > 0 &&
              weight > 0) {
            plan = OnboardingPlan(
              goal: (setup['goal'] as String?) ?? 'maintain',
              gender: gender,
              age: age.round(),
              heightCm: height.round(),
              weightKg: weight.toDouble(),
              activity: (setup['activity'] as String?) ?? 'medium',
              experience: (setup['experience'] as String?) ?? 'intermediate',
            );
          }
        }
      } catch (_) {
        plan = null;
      }

      if (!mounted) return;
      if (target != null) {
        final data = [
          target.energyKcal,
          target.proteinG,
          target.fatG,
          target.carbsG,
          target.waterMl.toDouble(),
        ];
        for (var i = 0; i < 5; i++) {
          values[i].text = quantityText((data[i] * 1000).round(), 1000);
        }
      }
      setState(() {
        recommendedPlan = plan;
        loading = false;
        loaded = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          error = 'Could not load targets. Please try again.';
        });
      }
    }
  }

  void _applyRatio(double pShare, double fShare, double cShare) {
    final baseKcal = _readValue(0) ?? 2000;
    if (baseKcal <= 0) return;
    HapticFeedback.selectionClick();
    if (_readValue(0) == null || _readValue(0)! <= 0) {
      values[0].text = quantityText((baseKcal * 1000).round(), 1000);
    }
    values[1].text = quantityText(
      ((baseKcal * pShare / 4).round() * 1000),
      1000,
    );
    values[2].text = quantityText(
      ((baseKcal * fShare / 9).round() * 1000),
      1000,
    );
    values[3].text = quantityText(
      ((baseKcal * cShare / 4).round() * 1000),
      1000,
    );
  }

  void _applyRecommended() {
    final plan = recommendedPlan;
    if (plan == null) return;
    HapticFeedback.selectionClick();
    values[0].text = quantityText(plan.targetKcal * 1000, 1000);
    values[1].text = quantityText(plan.proteinG * 1000, 1000);
    values[2].text = quantityText(plan.fatG * 1000, 1000);
    values[3].text = quantityText(plan.carbsG * 1000, 1000);
    values[4].text = quantityText((plan.waterL * 1000).round() * 1000, 1000);
  }

  Future<void> save() async {
    if (saving || !loaded) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final parsed = values.map((c) => parseQuantity(c.text, 1000)).toList();
      if (parsed.any((v) => v == null) ||
          parsed[0]! <= 0 ||
          parsed[4]! < 1000) {
        throw const FormatException();
      }
      final waterMl = (parsed[4]! / 1000).round();
      if (waterMl < 1) throw const FormatException();
      final store = await ref.read(nutritionDiaryStoreProvider.future);
      await store.saveTarget(
        DiaryNutritionTarget(
          id: ref.read(idGeneratorProvider).next(),
          energyKcal: parsed[0]! / 1000,
          proteinG: parsed[1]! / 1000,
          fatG: parsed[2]! / 1000,
          carbsG: parsed[3]! / 1000,
          waterMl: waterMl,
          source: 'manual',
        ),
        effectiveFrom: diaryDate(ref.read(clockProvider).nowUtc().toLocal()),
      );
      if (mounted) Navigator.of(context).pop();
    } on FormatException {
      if (mounted) {
        setState(
          () => error = 'Enter valid targets: calories above zero, water at least 1 ml, macros zero or higher.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not save targets. Please try again.');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FormaPalette.of(context);
    final text = Theme.of(context).textTheme;

    return PopScope(
      canPop: !saving,
      child: FormaScaffold(
        title: 'Nutrition targets',
        bottomAction: loaded
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          error!,
                          style: TextStyle(color: palette.errorText),
                        ),
                      ),
                    ),
                  FormaButton(
                    label: 'Save targets',
                    loading: saving,
                    onPressed: save,
                  ),
                ],
              )
            : null,
        body: loading
            ? const Center(
                child: FormaDelayedReveal(child: Text('Loading targets…')),
              )
            : !loaded
            ? FormaStatus(
                kind: FormaStatusKind.error,
                message: error ?? 'Could not load targets.',
                action: FormaButton(label: 'Retry', onPressed: load),
              )
            : AbsorbPointer(
                absorbing: saving,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    FormaTokens.screenPadding,
                    8,
                    FormaTokens.screenPadding,
                    24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FormaIsland(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ListenableBuilder(
                              listenable: _valuesListenable,
                              builder: (context, _) {
                                final kcal = _readValue(0);
                                final protein = _readValue(1);
                                final fat = _readValue(2);
                                final carbs = _readValue(3);
                                final macroKcal =
                                    protein != null &&
                                        fat != null &&
                                        carbs != null
                                    ? macroCalories(protein, fat, carbs)
                                    : null;
                                final kcalMismatch =
                                    macroKcal != null &&
                                    macroKcal > 0 &&
                                    kcal != null &&
                                    (macroKcal - kcal).abs() >= 25;
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    FormaMacroPanel(
                                      caption: 'Daily targets',
                                      kcal: kcal,
                                      proteinG: protein,
                                      fatG: fat,
                                      carbsG: carbs,
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          macroKcal == null
                                              ? 'Macro balance not calculated'
                                              : 'From macros: ${formaNumber(macroKcal, decimals: 0)} kcal',
                                          style: text.bodySmall?.copyWith(
                                            color: kcalMismatch
                                                ? FormaTokens.warning
                                                : palette.secondary,
                                            fontFeatures: FormaText.figures,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        if (kcalMismatch)
                                          GestureDetector(
                                            onTap: () {
                                              HapticFeedback.selectionClick();
                                              values[0].text = quantityText(
                                                macroKcal.round() * 1000,
                                                1000,
                                              );
                                            },
                                            child: Text(
                                              'Match macros',
                                              style: text.bodySmall?.copyWith(
                                                color: palette.accentText,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            FormaChipRow(
                              children: [
                                for (final preset in _ratioPresets)
                                  FormaChoiceChip(
                                    label: preset.label,
                                    selected: false,
                                    multiline: preset.label.contains('\n'),
                                    onTap: () => _applyRatio(
                                      preset.p,
                                      preset.f,
                                      preset.c,
                                    ),
                                  ),
                              ],
                            ),
                            if (recommendedPlan != null) ...[
                              const SizedBox(height: 12),
                              FormaButton(
                                label: 'Use profile estimate',
                                secondary: true,
                                compact: true,
                                onPressed: _applyRecommended,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FormaIsland(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Calories & macros', style: text.titleSmall),
                            const SizedBox(height: 14),
                            for (var i = 0; i < 4; i++)
                              QuantityControl(
                                label: const [
                                  'Calories, kcal',
                                  'Protein, g',
                                  'Fat, g',
                                  'Carbs, g',
                                ][i],
                                controller: values[i],
                                step: const [50000, 5000, 5000, 5000][i],
                                scale: 1000,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      FormaIsland(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            QuantityControl(
                              label: 'Water, ml',
                              controller: values[4],
                              step: 50000,
                              scale: 1000,
                            ),
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: values[4],
                              builder: (context, _, _) {
                                final water = _readValue(4);
                                return FormaChipRow(
                                  children: [
                                    for (final preset in _waterPresets)
                                      FormaChoiceChip(
                                        label: preset.label,
                                        selected:
                                            water != null &&
                                            (water - preset.ml).abs() < 1,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          values[4].text = quantityText(
                                            preset.ml * 1000,
                                            1000,
                                          );
                                        },
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
