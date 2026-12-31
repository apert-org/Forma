import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/identity/id_generator.dart';
import '../../../core/time/clock.dart';
import '../domain/food_product.dart';

class FoodStore {
  FoodStore(this.db, this.clock, this.ids, [this.accountId = 'default']);
  final AppDatabase db;
  final Clock clock;
  final IdGenerator ids;
  final String accountId;

  static const _maxRecentCount = 50;

  static const _libraryQuery = '''
    SELECT p.payload, p.local_revision,
      CASE WHEN f.id IS NOT NULL AND f.deleted_at IS NULL THEN 1 ELSE 0 END AS favorite,
      r.position AS recent_position
    FROM nutrition_products p
    LEFT JOIN nutrition_favorites f ON f.id = p.id
    LEFT JOIN nutrition_recent r ON r.product_id = p.id
    WHERE p.deleted_at IS NULL
      AND json_extract(p.payload, '\$.account_id') = ?
    ORDER BY r.position DESC, p.id
  ''';

  FoodLibrary _mapLibrary(List<QueryRow> rows) {
    final products = <SavedFood>[], favorites = <String>{}, recent = <String>[];
    for (final row in rows) {
      final product = FoodProduct.fromJson(
        jsonDecode(row.read<String>('payload')) as Map<String, dynamic>,
      );
      if (product.accountId != accountId) continue;
      products.add(SavedFood(product, row.read<int>('local_revision')));
      if (row.read<int>('favorite') == 1) favorites.add(product.id);
      if (row.readNullable<int>('recent_position') != null) {
        recent.add(product.id);
      }
    }
    return FoodLibrary(
      products: products,
      favorites: favorites,
      recent: recent,
    );
  }

  Future<FoodLibrary> load() async {
    final rows = await db
        .customSelect(
          _libraryQuery,
          variables: [Variable.withString(accountId)],
        )
        .get();
    return _mapLibrary(rows);
  }

  Stream<FoodLibrary> watch() => db
      .customSelect(
        _libraryQuery,
        variables: [Variable.withString(accountId)],
        readsFrom: {
          db.nutritionProducts,
          db.nutritionFavorites,
          db.nutritionRecent,
        },
      )
      .watch()
      .map(_mapLibrary);

  Future<NutritionProduct?> _row(String id) => (db.select(
    db.nutritionProducts,
  )..where((r) => r.id.equals(id))).getSingleOrNull();

  Future<void> save(
    FoodProduct product, {
    required int expectedRevision,
    Uint8List? photoBytes,
    bool replacePhoto = false,
  }) async {
    if (photoBytes != null &&
        (photoBytes.isEmpty || photoBytes.length > 2 * 1024 * 1024)) {
      throw ArgumentError('Invalid product photo');
    }
    if (product.accountId != accountId) {
      throw StateError('Only own food can be saved');
    }
    if (product.name.length > 200 ||
        (product.brand?.length ?? 0) > 200 ||
        product.portions.length > 100 ||
        product.portions.any((p) => p.name.length > 100)) {
      throw ArgumentError('Food fields too long');
    }
    await db.transaction(() async {
      final old = await _row(product.id);
      if (old != null) {
        final existing = FoodProduct.fromJson(
          jsonDecode(old.payload) as Map<String, dynamic>,
        );
        if (existing.accountId != accountId) {
          throw StateError('Food belongs to another local profile');
        }
      }
      if (old?.deletedAt != null) throw StaleFoodEdit();
      final currentRev = old?.localRevision ?? 0;
      if (old != null && currentRev != expectedRevision) {
        throw StaleFoodEdit();
      }
      if (old == null && expectedRevision != 0) {
        throw StaleFoodEdit();
      }
      final payload = jsonEncode(product.toJson());
      if (old?.payload == payload && !replacePhoto) return;
      final now = clock.timestampUtc();
      final revision = currentRev + 1;
      await db
          .into(db.nutritionProducts)
          .insertOnConflictUpdate(
            NutritionProductsCompanion.insert(
              id: product.id,
              payload: payload,
              createdAt: old?.createdAt ?? now,
              updatedAt: now,
              localRevision: Value(revision),
            ),
          );
      if (replacePhoto) {
        await (db.delete(
          db.nutritionProductPhotos,
        )..where((r) => r.productId.equals(product.id))).go();
        if (photoBytes != null) {
          await db
              .into(db.nutritionProductPhotos)
              .insert(
                NutritionProductPhotosCompanion.insert(
                  productId: product.id,
                  bytes: photoBytes,
                ),
              );
        }
      }
    });
  }

  Future<Uint8List?> loadPhoto(String productId) async {
    final product = await _row(productId);
    if (product == null || product.deletedAt != null) return null;
    final owner = FoodProduct.fromJson(
      jsonDecode(product.payload) as Map<String, dynamic>,
    ).accountId;
    if (owner != accountId) return null;
    final row = await (db.select(
      db.nutritionProductPhotos,
    )..where((r) => r.productId.equals(productId))).getSingleOrNull();
    return row?.bytes;
  }

  Future<void> delete(SavedFood food) => db.transaction(() async {
    final old = await _row(food.product.id);
    if (old == null) throw StaleFoodEdit();
    final existing = FoodProduct.fromJson(
      jsonDecode(old.payload) as Map<String, dynamic>,
    );
    if (existing.accountId != accountId) {
      throw StateError('Food belongs to another local profile');
    }
    if (old.deletedAt != null) return;
    if (old.localRevision != food.revision) {
      throw StaleFoodEdit();
    }
    final now = clock.timestampUtc();
    await (db.update(
      db.nutritionProducts,
    )..where((r) => r.id.equals(food.product.id))).write(
      NutritionProductsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        localRevision: Value(old.localRevision + 1),
      ),
    );
    await (db.delete(
      db.nutritionProductPhotos,
    )..where((r) => r.productId.equals(food.product.id))).go();
    await (db.delete(
      db.nutritionRecent,
    )..where((r) => r.productId.equals(food.product.id))).go();
    await (db.update(
      db.nutritionFavorites,
    )..where((r) => r.id.equals(food.product.id))).write(
      NutritionFavoritesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  });

  Future<void> setFavorite(String productId, bool selected) => db.transaction(
    () async {
      final oldProduct = await _row(productId);
      if (oldProduct == null || oldProduct.deletedAt != null) {
        throw StaleFoodEdit();
      }
      final owner =
          (jsonDecode(oldProduct.payload) as Map<String, dynamic>)['account_id']
              as String?;
      if (owner == null || owner != accountId) {
        throw StateError('Food belongs to another local profile');
      }
      final now = clock.timestampUtc();
      final oldFav = await (db.select(
        db.nutritionFavorites,
      )..where((r) => r.id.equals(productId))).getSingleOrNull();

      if (selected) {
        await db
            .into(db.nutritionFavorites)
            .insertOnConflictUpdate(
              NutritionFavoritesCompanion.insert(
                id: productId,
                createdAt: oldFav?.createdAt ?? now,
                updatedAt: now,
                deletedAt: const Value(null),
              ),
            );
      } else {
        if (oldFav != null && oldFav.deletedAt == null) {
          await (db.update(
            db.nutritionFavorites,
          )..where((r) => r.id.equals(productId))).write(
            NutritionFavoritesCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
      }
    },
  );

  Future<void> remember(String productId) => db.transaction(() async {
    final productRow = await _row(productId);
    if (productRow == null || productRow.deletedAt != null) return;
    final owner =
        (jsonDecode(productRow.payload) as Map<String, dynamic>)['account_id']
            as String?;
    if (owner == null || owner != accountId) return;

    final maxRow = await db
        .customSelect(
          'SELECT COALESCE(MAX(position), 0) AS max_pos FROM nutrition_recent',
        )
        .getSingle();
    final nextPos = maxRow.read<int>('max_pos') + 1;

    await db
        .into(db.nutritionRecent)
        .insertOnConflictUpdate(
          NutritionRecentCompanion.insert(
            productId: productId,
            position: nextPos,
          ),
        );

    await db.customStatement(
      '''DELETE FROM nutrition_recent
         WHERE product_id NOT IN (
           SELECT product_id FROM nutrition_recent
           ORDER BY position DESC
           LIMIT ?
         )''',
      [_maxRecentCount],
    );
  });
}
