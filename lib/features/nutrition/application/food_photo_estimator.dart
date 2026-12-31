import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../core/time/clock.dart';
import '../../assistant/application/assistant_provider.dart';
import '../../assistant/domain/assistant.dart';
import '../domain/food_photo_estimate.dart';

final foodPhotoEstimatorProvider = Provider((ref) => FoodPhotoEstimator(ref));

class FoodPhotoEstimator {
  FoodPhotoEstimator(this.ref);
  final Ref ref;

  Future<FoodPhotoEstimate> estimate(
    AgentPhoto photo, {
    bool Function()? isCancelled,
  }) async {
    void checkCancelled() {
      if (isCancelled?.call() ?? false) {
        throw const AgentFailure('cancelled');
      }
    }

    await ref.read(activeProfileProvider.future);
    checkCancelled();
    final api = ref.read(agentApiProvider);
    final tools = await ref.read(assistantToolsProvider.future);
    checkCancelled();
    final today = diaryDate(ref.read(clockProvider).nowUtc().toLocal());
    final messages = [
      AgentMessage(
        role: 'user',
        image: photo.dataUrl,
        content:
            'I am filling out a single personal food item from a photo. Name the food and suggest approximate nutrition per 100 g via preview_photo_food: exactly one item with name and per_100g. If a nutrition label is visible, use its values. If a value cannot be estimated reliably, leave it null. This is only an editor draft; do not add anything to the diary. Date $today, meal snack, grams null.',
      ),
    ];
    // Only the read-only food lookup is executed here. Model mutations can
    // never bypass the editor's Save action or affect an existing chat.
    for (var round = 0; round < 4; round++) {
      checkCancelled();
      final response = await api.turn(today, messages);
      checkCancelled();
      messages.add(response);
      if (response.calls.isEmpty) break;
      for (final call in response.calls) {
        checkCancelled();
        final Object? decodedArgs;
        try {
          decodedArgs = jsonDecode(call.arguments);
        } catch (_) {
          throw const AgentFailure('invalid_response');
        }
        if (decodedArgs is! AgentJson) {
          throw const AgentFailure('invalid_response');
        }
        final args = decodedArgs;
        if (call.name == 'preview_photo_food') {
          final items = args['items'];
          if (items is! List ||
              items.length != 1 ||
              items.single is! AgentJson) {
            throw const AgentFailure('invalid_response');
          }
          final item = items.single as AgentJson;
          final productId = item['product_id'];
          if (productId != null) {
            if (productId is! String) {
              throw const AgentFailure('invalid_response');
            }
            final library = await tools.foods.load();
            checkCancelled();
            final product = library.find(productId)?.product;
            if (product == null || product.accountId != tools.accountId) {
              throw const AgentFailure('invalid_response');
            }
            return FoodPhotoEstimate(
              name: product.name,
              brand: product.brand,
              nutrients: product.nutrientsPer100g,
              estimated: product.nutrientsEstimated,
            );
          }
          try {
            return FoodPhotoEstimate.fromJson(item);
          } catch (_) {
            throw const AgentFailure('invalid_response');
          }
        }
        final result = call.name == 'search_food'
            ? await tools.execute('editor-read', 'search_food', args)
            : {
                'error': 'Use preview_photo_food for a single editable product. No diary actions allowed.',
              };
        checkCancelled();
        messages.add(
          AgentMessage(
            role: 'tool',
            toolCallId: call.id,
            content: jsonEncode(result),
          ),
        );
      }
    }
    throw const AgentFailure('invalid_response');
  }
}
