import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/components.dart';
import '../../../design_system/icons.dart';
import '../../../design_system/tokens.dart';
import '../application/progress_provider.dart';
import 'progress_read_state.dart';
import 'record_radar.dart';

class RecordRadarPage extends ConsumerWidget {
  const RecordRadarPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = progressReadState(ref, workouts: true);
    return FormaScaffold(
      title: 'Record progress',
      headerAction: FormaIconButton(
        symbol: FormaSymbol.info,
        tooltip: 'How progress is calculated',
        onPressed: () => showFormaSheet<void>(
          context: context,
          title: 'How to read the radar chart',
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HelpPoint(
                title: 'What is compared',
                body: 'Each exercise is compared against your first logged day using weight and reps, reps, or duration.',
              ),
              SizedBox(height: 14),
              _HelpPoint(
                title: 'How growth is calculated',
                body: 'The further a point sits from the center, the greater the average improvement for that muscle group. Requires entries on at least two different days.',
              ),
              SizedBox(height: 14),
              _HelpPoint(
                title: 'What "—" means',
                body: 'There is not enough data across two separate days yet. This chart tracks growth, not absolute muscle strength.',
              ),
            ],
          ),
        ),
      ),
      body:
          state ??
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [RecordRadar(values: ref.watch(recordGrowthProvider))],
          ),
    );
  }
}

class _HelpPoint extends StatelessWidget {
  const _HelpPoint({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final p = FormaPalette.of(context);
    final t = Theme.of(context).textTheme;
    return FormaIsland(
      tile: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleSmall?.copyWith(color: p.accentText)),
          const SizedBox(height: 6),
          Text(body, style: t.bodyMedium?.copyWith(color: p.secondary)),
        ],
      ),
    );
  }
}
