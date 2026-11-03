import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muscle_mapper/muscle_mapper.dart';

import '../../../design_system/components.dart';
import '../../../design_system/tokens.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/progress_provider.dart';
import '../domain/progress_analytics.dart';
import 'progress_read_state.dart';

extension MuscleZoneIdMapping on MuscleZoneId {
  Set<Muscle> get muscles {
    switch (this) {
      case MuscleZoneId.shoulders:
        return {
          Muscle.anteriorDeltoid,
          Muscle.lateralDeltoid,
          Muscle.posteriorDeltoid,
        };
      case MuscleZoneId.chest:
        return {Muscle.upperPectoralis, Muscle.midLowerPectoralis};
      case MuscleZoneId.arms:
        return {
          Muscle.longHeadBicep,
          Muscle.shortHeadBicep,
          Muscle.longHeadTriceps,
          Muscle.lateralHeadTriceps,
          Muscle.medialHeadTriceps,
          Muscle.wristFlexors,
          Muscle.wristExtensors,
          Muscle.hands,
        };
      case MuscleZoneId.abs:
        return {
          Muscle.upperAbdominals,
          Muscle.lowerAbdominals,
          Muscle.obliques,
          Muscle.groin,
        };
      case MuscleZoneId.quads:
        return {
          Muscle.outerQuadricep,
          Muscle.rectusFemoris,
          Muscle.innerQuadricep,
          Muscle.innerThigh,
        };
      case MuscleZoneId.calves:
        return {
          Muscle.gastrocnemius,
          Muscle.soleus,
          Muscle.tibialis,
          Muscle.feet,
        };
      case MuscleZoneId.back:
        return {Muscle.lats, Muscle.lowerBack};
      case MuscleZoneId.trapezius:
        return {
          Muscle.upperTrapezius,
          Muscle.trapsMiddle,
          Muscle.lowerTrapezius,
          Muscle.neck,
        };
      case MuscleZoneId.glutes:
        return {Muscle.gluteusMaximus, Muscle.gluteusMedius};
      case MuscleZoneId.hamstrings:
        return {Muscle.lateralHamstrings, Muscle.medialHamstrings};
    }
  }
}

MuscleZoneId? zoneForMuscle(Muscle m) {
  for (final zone in MuscleZoneId.values) {
    if (zone.muscles.contains(m)) return zone;
  }
  return null;
}

class MuscleMapPage extends ConsumerStatefulWidget {
  const MuscleMapPage({this.assetProvider, super.key});

  final AnatomyAssetProvider? assetProvider;

  @override
  ConsumerState<MuscleMapPage> createState() => _MuscleMapPageState();
}

class _MuscleMapPageState extends ConsumerState<MuscleMapPage> {
  bool isFront = true;
  int days = 7;
  MuscleZoneId selectedZone = MuscleZoneId.chest;

  @override
  Widget build(BuildContext context) {
    final state = progressReadState(ref, workouts: true);
    final load = ref.watch(muscleLoadForDaysProvider(days));
    final setup = ref.watch(workoutSetupProvider).value;
    final rawSex = (setup?['sex'] ?? setup?['gender'])
        ?.toString()
        .toLowerCase();
    final gender = rawSex == 'female' || rawSex == 'f'
        ? AnatomyGender.female
        : AnatomyGender.male;

    final maximum = load.values.fold<int>(
      0,
      (max, info) => math.max(max, info.setHits),
    );
    final intensities = <Muscle, double>{};
    final colors = <Muscle, Color>{};
    final p = FormaPalette.of(context);

    for (final info in load.values) {
      final isSelectedZone = info.zone == selectedZone;
      final baseIntensity = maximum == 0 ? 0.0 : info.setHits / maximum;
      for (final muscle in info.zone.muscles) {
        if (isSelectedZone) {
          intensities[muscle] = math.max(0.55, baseIntensity);
          colors[muscle] = FormaTokens.accent;
        } else if (baseIntensity > 0) {
          intensities[muscle] = baseIntensity;
          colors[muscle] = FormaTokens.accent.withValues(alpha: 0.72);
        }
      }
    }

    final info = load[selectedZone];
    return FormaScaffold(
      title: 'Muscle map',
      body:
          state ??
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              FormaSegmentBar<int>(
                items: const {7: '7 days', 30: '30 days'},
                selected: days,
                onSelected: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => days = v);
                },
              ),
              const SizedBox(height: 10),
              FormaSegmentBar<bool>(
                items: const {true: 'Front', false: 'Back'},
                selected: isFront,
                onSelected: (front) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    isFront = front;
                    if (front && !selectedZone.isFront) {
                      selectedZone = MuscleZoneId.chest;
                    }
                    if (!front && !selectedZone.isBack) {
                      selectedZone = MuscleZoneId.back;
                    }
                  });
                },
              ),
              const SizedBox(height: 14),
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 380,
                      child: AnimatedSwitcher(
                        duration: FormaMotion.duration(
                          context,
                          FormaMotion.block,
                        ),
                        switchInCurve: const Interval(
                          0.45,
                          1.0,
                          curve: Curves.easeOutCubic,
                        ),
                        switchOutCurve: const Interval(
                          0.55,
                          1.0,
                          curve: Curves.easeOutCubic,
                        ),
                        child: KeyedSubtree(
                          key: ValueKey('muscle-mapper-anim-$isFront-$gender'),
                          child: MuscleMapper(
                            key: ValueKey('muscle-mapper-$isFront'),
                            gender: gender,
                            view: isFront
                                ? AnatomyView.front
                                : AnatomyView.back,
                            assetProvider:
                                widget.assetProvider ??
                                const DefaultAnatomyProvider(
                                  style: AnatomyStyle.minimal,
                                ),
                            muscleIntensities: intensities,
                            muscleColors: colors,
                            highlightColor: FormaTokens.accent,
                            baseColor: p.inset,
                            onMuscleTapped: (muscle) {
                              final zone = zoneForMuscle(muscle);
                              if (zone != null) {
                                HapticFeedback.selectionClick();
                                setState(() => selectedZone = zone);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Less',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(width: 8),
                        for (final alpha in [0.15, 0.35, 0.65, 1.0]) ...[
                          Container(
                            width: 14,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: alpha == 0.15
                                  ? p.inset
                                  : FormaTokens.accent.withValues(alpha: alpha),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        Text(
                          'More',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FormaSelect<MuscleZoneId>(
                      label: 'Muscle group',
                      value: selectedZone,
                      items: {
                        for (final zone in MuscleZoneId.values.where(
                          (z) => isFront ? z.isFront : z.isBack,
                        ))
                          zone: zone.label,
                      },
                      onChanged: (zone) {
                        HapticFeedback.selectionClick();
                        setState(() => selectedZone = zone);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FormaIsland(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      selectedZone.label,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        info == null || info.setHits == 0
                            ? 'No logged sets'
                            : '${formaCount(info.setHits, 'set')} logged in $days days',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    if (info != null && info.exercises.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Divider(height: 1, thickness: 1, color: p.track),
                      for (var i = 0; i < info.exercises.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, thickness: 1, color: p.track),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: FormaFactRow(
                            label: info.exercises[i].name,
                            value: formaCount(info.exercises[i].sets, 'set'),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Shading reflects logged sets relative to other muscle groups over the selected period. One set may involve multiple groups. This map does not measure recovery or training optimality.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
    );
  }
}
