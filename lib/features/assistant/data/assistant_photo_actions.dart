part of 'assistant_tools.dart';

extension AssistantPhotoActions on AssistantTools {
  Future<AgentJson> _previewPhotoFood(AgentJson args) async {
    _fields('preview_photo_food', args);
    final date = _date(args, 'date'), meal = _meal(args);
    final rawSource = args['source'];
    if (rawSource != null && rawSource != 'photo' && rawSource != 'web') {
      throw const AgentFailure(
        'invalid_arguments',
        'Field "source" in preview_photo_food must be "photo" or "web".',
      );
    }
    final isWeb = rawSource == 'web';
    final raw = args['items'];
    if (raw is! List || raw.isEmpty || raw.length > 12) {
      throw const AgentFailure(
        'invalid_arguments',
        'Field "items" in preview_photo_food must contain 1 to 12 foods.',
      );
    }
    final products = await _products();
    final items = <AgentJson>[];
    for (var i = 0; i < raw.length; i++) {
      final value = raw[i];
      if (value is! AgentJson) {
        throw AgentFailure(
          'invalid_arguments',
          'Item items[$i] in preview_photo_food must be an object.',
        );
      }
      final extraKeys = value.keys
          .where(
            (k) => ![
              'name',
              'grams',
              'product_id',
              'per_100g',
              'brand',
              'source_note',
            ].contains(k),
          )
          .toList();
      if (extraKeys.isNotEmpty) {
        throw AgentFailure(
          'invalid_arguments',
          'Unexpected fields in items[$i]: ${extraKeys.join(', ')}.',
        );
      }
      final name = _text(value, 'name', 200);
      FoodPhotoEstimate estimate;
      try {
        estimate = FoodPhotoEstimate.fromJson(value, fromWeb: isWeb);
      } on FormatException catch (e) {
        throw AgentFailure(
          'invalid_arguments',
          'Invalid nutrition or metadata for "$name": ${e.message}.',
        );
      } catch (_) {
        throw AgentFailure(
          'invalid_arguments',
          'Invalid nutrition values for "$name" (kcal 0..1000, macros 0..100).',
        );
      }
      final rawProductId = value['product_id'];
      if (rawProductId != null && rawProductId is! String) {
        throw AgentFailure(
          'invalid_arguments',
          'Field product_id for "$name" must be a string or null.',
        );
      }
      final productId = rawProductId is String && rawProductId.trim().isNotEmpty
          ? rawProductId.trim()
          : null;
      final product = productId == null
          ? null
          : products.where((p) => p.id == productId).firstOrNull;
      if (productId != null && product == null) {
        throw AgentFailure(
          'conflict',
          'Product "$productId" for "$name" was not found in the personal catalog. Pass product_id: null for a new product.',
        );
      }
      final grams = value['grams'] == null ? null : _grams(value);
      items.add({
        'name': product?.name ?? name,
        'product_id': product?.id,
        'grams': grams,
        if (estimate.brand != null) 'brand': estimate.brand,
        if (estimate.sourceNote != null) 'source_note': estimate.sourceNote,
        if (value['per_100g'] != null) 'per_100g': estimate.per100g,
      });
    }
    return {
      'status': 'awaiting_confirmation',
      '_kind': 'photo_food',
      'photo_food': {
        'date': date,
        'meal': meal.value,
        if (isWeb) 'source': 'web',
        'items': items,
      },
      'action_label': 'Review and save',
      'card': {
        'title': isWeb ? 'Food from search' : 'Food from photo',
        'rows': [
          for (final item in items)
            {
              'label': item['name'],
              'value': item['grams'] == null
                  ? 'Enter weight'
                  : '≈ ${_fmt(item['grams'] as num)} g',
            },
          {'label': 'Meal', 'value': assistantMealLabel(meal)},
        ],
      },
    };
  }

  /// UI-only edits, unavailable to the model. Revalidates the catalog.
  Future<AgentJson> updatePhoto(String id, AgentJson args) =>
      db.transaction(() async {
        final row = await _receipt(id);
        if (row == null ||
            row.accountId != accountId ||
            row.state != 'pending' ||
            row.tool != 'preview_photo_food') {
          throw const AgentFailure('conflict');
        }
        final result = await _previewPhotoFood(args);
        await (db.update(
          db.assistantOperations,
        )..where((r) => r.id.equals(id))).write(
          AssistantOperationsCompanion(resultJson: Value(jsonEncode(result))),
        );
        return result;
      });

  /// Atomically saves any pending [newProducts] and confirms the photo food
  /// preview in a single database transaction so partial failures or discards
  /// never leave orphan products in the catalog.
  Future<AgentJson> confirmPhotoWithNewProducts({
    required String operationId,
    required AgentJson draft,
    required List<FoodProduct> newProducts,
    required Map<int, String> itemProductIds,
    Uint8List? photoBytes,
  }) => db.transaction(() async {
    final row = await _receipt(operationId);
    if (row == null ||
        row.accountId != accountId ||
        row.state != 'pending' ||
        row.tool != 'preview_photo_food') {
      throw const AgentFailure('conflict');
    }
    for (final product in newProducts) {
      await foods.save(
        product,
        expectedRevision: 0,
        photoBytes: photoBytes,
        replacePhoto: photoBytes != null,
      );
    }
    final rawItems = draft['items'];
    if (rawItems is! List) {
      throw const AgentFailure('invalid_arguments');
    }
    final updatedItems = <AgentJson>[
      for (var i = 0; i < rawItems.length; i++)
        {
          ...Map<String, dynamic>.from(rawItems[i] as Map),
          if (itemProductIds.containsKey(i)) 'product_id': itemProductIds[i],
        },
    ];
    final updatedDraft = <String, dynamic>{...draft, 'items': updatedItems};
    final previewResult = await _previewPhotoFood(updatedDraft);
    final saved = await _savePhotoFood(previewResult);
    saved['status'] = 'confirmed';
    await (db.update(
      db.assistantOperations,
    )..where((r) => r.id.equals(operationId))).write(
      AssistantOperationsCompanion(
        state: const Value('confirmed'),
        resultJson: Value(jsonEncode(saved)),
      ),
    );
    return saved;
  });

  Future<AgentJson> _savePhotoFood(AgentJson prepared) async {
    final draft = prepared['photo_food'] as AgentJson;
    final checked = await _previewPhotoFood(draft);
    final items = (checked['photo_food'] as AgentJson)['items'] as List;
    if (items.any((i) => i['product_id'] == null || i['grams'] == null)) {
      throw const AgentFailure('invalid_arguments');
    }
    final entries = <AgentJson>[];
    for (final item in items) {
      final result = await _addFood({
        'product_id': item['product_id'],
        'grams': item['grams'],
        'date': draft['date'],
        'meal': draft['meal'],
      }, confirmedDuplicate: true);
      entries.add(result['entry'] as AgentJson);
    }
    return {
      'status': 'confirmed',
      'entries': entries,
      'nutrition': AssistantTools._summary(
        await nutrition.loadDay(draft['date'] as String),
      ),
      'card': {
        'title': 'Food saved',
        'rows': [
          for (final item in items)
            {'label': item['name'], 'value': '${_fmt(item['grams'] as num)} g'},
        ],
      },
    };
  }
}
