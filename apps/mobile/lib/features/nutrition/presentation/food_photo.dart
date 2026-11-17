import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/tokens.dart';
import '../application/food_provider.dart';

class FoodPhoto extends ConsumerWidget {
  const FoodPhoto({required this.productId, this.thumbnail = false, super.key});
  final String productId;
  final bool thumbnail;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(foodPhotoProvider(productId)).value;
    if (bytes == null) return const SizedBox.shrink();
    final palette = FormaPalette.of(context);
    final radius = thumbnail ? FormaTokens.fieldRadius : FormaTokens.rowRadius;
    return Padding(
      padding: thumbnail
          ? const EdgeInsets.only(right: 12)
          : const EdgeInsets.only(bottom: 16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: palette.hairline, width: 0.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: ColoredBox(
            color: FormaTokens.mediaSurface,
            child: Image.memory(
              bytes,
              width: thumbnail ? 56 : double.infinity,
              height: thumbnail ? 56 : 190,
              fit: thumbnail ? BoxFit.cover : BoxFit.contain,
              semanticLabel: 'Food photo',
              errorBuilder: (_, _, _) => SizedBox(
                width: thumbnail ? 56 : double.infinity,
                height: thumbnail ? 56 : 190,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
