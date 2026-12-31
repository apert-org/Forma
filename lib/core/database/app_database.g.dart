// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class NutritionProducts extends Table
    with TableInfo<NutritionProducts, NutritionProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NutritionProducts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nutrition_products';
  @override
  VerificationContext validateIntegrity(
    Insertable<NutritionProduct> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NutritionProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NutritionProduct(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  NutritionProducts createAlias(String alias) {
    return NutritionProducts(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class NutritionProduct extends DataClass
    implements Insertable<NutritionProduct> {
  final String id;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const NutritionProduct({
    required this.id,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  NutritionProductsCompanion toCompanion(bool nullToAbsent) {
    return NutritionProductsCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory NutritionProduct.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NutritionProduct(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  NutritionProduct copyWith({
    String? id,
    String? payload,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => NutritionProduct(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  NutritionProduct copyWithCompanion(NutritionProductsCompanion data) {
    return NutritionProduct(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NutritionProduct(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, payload, createdAt, updatedAt, localRevision, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NutritionProduct &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class NutritionProductsCompanion extends UpdateCompanion<NutritionProduct> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const NutritionProductsCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NutritionProductsCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<NutritionProduct> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NutritionProductsCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return NutritionProductsCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NutritionProductsCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class NutritionFavorites extends Table
    with TableInfo<NutritionFavorites, NutritionFavorite> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NutritionFavorites(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nutrition_favorites';
  @override
  VerificationContext validateIntegrity(
    Insertable<NutritionFavorite> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NutritionFavorite map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NutritionFavorite(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  NutritionFavorites createAlias(String alias) {
    return NutritionFavorites(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(id)REFERENCES nutrition_products(id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class NutritionFavorite extends DataClass
    implements Insertable<NutritionFavorite> {
  final String id;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const NutritionFavorite({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  NutritionFavoritesCompanion toCompanion(bool nullToAbsent) {
    return NutritionFavoritesCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory NutritionFavorite.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NutritionFavorite(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  NutritionFavorite copyWith({
    String? id,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => NutritionFavorite(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  NutritionFavorite copyWithCompanion(NutritionFavoritesCompanion data) {
    return NutritionFavorite(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NutritionFavorite(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, createdAt, updatedAt, localRevision, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NutritionFavorite &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class NutritionFavoritesCompanion extends UpdateCompanion<NutritionFavorite> {
  final Value<String> id;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const NutritionFavoritesCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NutritionFavoritesCompanion.insert({
    required String id,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<NutritionFavorite> custom({
    Expression<String>? id,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NutritionFavoritesCompanion copyWith({
    Value<String>? id,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return NutritionFavoritesCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NutritionFavoritesCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class NutritionRecent extends Table
    with TableInfo<NutritionRecent, NutritionRecentData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NutritionRecent(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (position > 0)',
  );
  @override
  List<GeneratedColumn> get $columns => [productId, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nutrition_recent';
  @override
  VerificationContext validateIntegrity(
    Insertable<NutritionRecentData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {productId};
  @override
  NutritionRecentData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NutritionRecentData(
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  NutritionRecent createAlias(String alias) {
    return NutritionRecent(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(product_id)REFERENCES nutrition_products(id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class NutritionRecentData extends DataClass
    implements Insertable<NutritionRecentData> {
  final String productId;
  final int position;
  const NutritionRecentData({required this.productId, required this.position});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['product_id'] = Variable<String>(productId);
    map['position'] = Variable<int>(position);
    return map;
  }

  NutritionRecentCompanion toCompanion(bool nullToAbsent) {
    return NutritionRecentCompanion(
      productId: Value(productId),
      position: Value(position),
    );
  }

  factory NutritionRecentData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NutritionRecentData(
      productId: serializer.fromJson<String>(json['product_id']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'product_id': serializer.toJson<String>(productId),
      'position': serializer.toJson<int>(position),
    };
  }

  NutritionRecentData copyWith({String? productId, int? position}) =>
      NutritionRecentData(
        productId: productId ?? this.productId,
        position: position ?? this.position,
      );
  NutritionRecentData copyWithCompanion(NutritionRecentCompanion data) {
    return NutritionRecentData(
      productId: data.productId.present ? data.productId.value : this.productId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NutritionRecentData(')
          ..write('productId: $productId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(productId, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NutritionRecentData &&
          other.productId == this.productId &&
          other.position == this.position);
}

class NutritionRecentCompanion extends UpdateCompanion<NutritionRecentData> {
  final Value<String> productId;
  final Value<int> position;
  final Value<int> rowid;
  const NutritionRecentCompanion({
    this.productId = const Value.absent(),
    this.position = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NutritionRecentCompanion.insert({
    required String productId,
    required int position,
    this.rowid = const Value.absent(),
  }) : productId = Value(productId),
       position = Value(position);
  static Insertable<NutritionRecentData> custom({
    Expression<String>? productId,
    Expression<int>? position,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (productId != null) 'product_id': productId,
      if (position != null) 'position': position,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NutritionRecentCompanion copyWith({
    Value<String>? productId,
    Value<int>? position,
    Value<int>? rowid,
  }) {
    return NutritionRecentCompanion(
      productId: productId ?? this.productId,
      position: position ?? this.position,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NutritionRecentCompanion(')
          ..write('productId: $productId, ')
          ..write('position: $position, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class NutritionDiaryEntries extends Table
    with TableInfo<NutritionDiaryEntries, NutritionDiaryEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NutritionDiaryEntries(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _diaryDateMeta = const VerificationMeta(
    'diaryDate',
  );
  late final GeneratedColumn<String> diaryDate = GeneratedColumn<String>(
    'diary_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _zoneIdMeta = const VerificationMeta('zoneId');
  late final GeneratedColumn<String> zoneId = GeneratedColumn<String>(
    'zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _offsetMinutesMeta = const VerificationMeta(
    'offsetMinutes',
  );
  late final GeneratedColumn<int> offsetMinutes = GeneratedColumn<int>(
    'offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _mealMeta = const VerificationMeta('meal');
  late final GeneratedColumn<String> meal = GeneratedColumn<String>(
    'meal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _recipeIdMeta = const VerificationMeta(
    'recipeId',
  );
  late final GeneratedColumn<String> recipeId = GeneratedColumn<String>(
    'recipe_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _nameSnapshotMeta = const VerificationMeta(
    'nameSnapshot',
  );
  late final GeneratedColumn<String> nameSnapshot = GeneratedColumn<String>(
    'name_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _gramsMeta = const VerificationMeta('grams');
  late final GeneratedColumn<double> grams = GeneratedColumn<double>(
    'grams',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (grams > 0)',
  );
  static const VerificationMeta _portionNameMeta = const VerificationMeta(
    'portionName',
  );
  late final GeneratedColumn<String> portionName = GeneratedColumn<String>(
    'portion_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _energyKcalMeta = const VerificationMeta(
    'energyKcal',
  );
  late final GeneratedColumn<double> energyKcal = GeneratedColumn<double>(
    'energy_kcal',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _proteinGMeta = const VerificationMeta(
    'proteinG',
  );
  late final GeneratedColumn<double> proteinG = GeneratedColumn<double>(
    'protein_g',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _fatGMeta = const VerificationMeta('fatG');
  late final GeneratedColumn<double> fatG = GeneratedColumn<double>(
    'fat_g',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _carbsGMeta = const VerificationMeta('carbsG');
  late final GeneratedColumn<double> carbsG = GeneratedColumn<double>(
    'carbs_g',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _completenessMeta = const VerificationMeta(
    'completeness',
  );
  late final GeneratedColumn<int> completeness = GeneratedColumn<int>(
    'completeness',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    diaryDate,
    zoneId,
    offsetMinutes,
    meal,
    productId,
    recipeId,
    nameSnapshot,
    grams,
    portionName,
    energyKcal,
    proteinG,
    fatG,
    carbsG,
    completeness,
    note,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nutrition_diary_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<NutritionDiaryEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('diary_date')) {
      context.handle(
        _diaryDateMeta,
        diaryDate.isAcceptableOrUnknown(data['diary_date']!, _diaryDateMeta),
      );
    } else if (isInserting) {
      context.missing(_diaryDateMeta);
    }
    if (data.containsKey('zone_id')) {
      context.handle(
        _zoneIdMeta,
        zoneId.isAcceptableOrUnknown(data['zone_id']!, _zoneIdMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneIdMeta);
    }
    if (data.containsKey('offset_minutes')) {
      context.handle(
        _offsetMinutesMeta,
        offsetMinutes.isAcceptableOrUnknown(
          data['offset_minutes']!,
          _offsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_offsetMinutesMeta);
    }
    if (data.containsKey('meal')) {
      context.handle(
        _mealMeta,
        meal.isAcceptableOrUnknown(data['meal']!, _mealMeta),
      );
    } else if (isInserting) {
      context.missing(_mealMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    }
    if (data.containsKey('recipe_id')) {
      context.handle(
        _recipeIdMeta,
        recipeId.isAcceptableOrUnknown(data['recipe_id']!, _recipeIdMeta),
      );
    }
    if (data.containsKey('name_snapshot')) {
      context.handle(
        _nameSnapshotMeta,
        nameSnapshot.isAcceptableOrUnknown(
          data['name_snapshot']!,
          _nameSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nameSnapshotMeta);
    }
    if (data.containsKey('grams')) {
      context.handle(
        _gramsMeta,
        grams.isAcceptableOrUnknown(data['grams']!, _gramsMeta),
      );
    } else if (isInserting) {
      context.missing(_gramsMeta);
    }
    if (data.containsKey('portion_name')) {
      context.handle(
        _portionNameMeta,
        portionName.isAcceptableOrUnknown(
          data['portion_name']!,
          _portionNameMeta,
        ),
      );
    }
    if (data.containsKey('energy_kcal')) {
      context.handle(
        _energyKcalMeta,
        energyKcal.isAcceptableOrUnknown(data['energy_kcal']!, _energyKcalMeta),
      );
    }
    if (data.containsKey('protein_g')) {
      context.handle(
        _proteinGMeta,
        proteinG.isAcceptableOrUnknown(data['protein_g']!, _proteinGMeta),
      );
    }
    if (data.containsKey('fat_g')) {
      context.handle(
        _fatGMeta,
        fatG.isAcceptableOrUnknown(data['fat_g']!, _fatGMeta),
      );
    }
    if (data.containsKey('carbs_g')) {
      context.handle(
        _carbsGMeta,
        carbsG.isAcceptableOrUnknown(data['carbs_g']!, _carbsGMeta),
      );
    }
    if (data.containsKey('completeness')) {
      context.handle(
        _completenessMeta,
        completeness.isAcceptableOrUnknown(
          data['completeness']!,
          _completenessMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NutritionDiaryEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NutritionDiaryEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      diaryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}diary_date'],
      )!,
      zoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone_id'],
      )!,
      offsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_minutes'],
      )!,
      meal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meal'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      ),
      recipeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recipe_id'],
      ),
      nameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_snapshot'],
      )!,
      grams: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}grams'],
      )!,
      portionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}portion_name'],
      ),
      energyKcal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}energy_kcal'],
      ),
      proteinG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_g'],
      ),
      fatG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_g'],
      ),
      carbsG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carbs_g'],
      ),
      completeness: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completeness'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  NutritionDiaryEntries createAlias(String alias) {
    return NutritionDiaryEntries(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class NutritionDiaryEntry extends DataClass
    implements Insertable<NutritionDiaryEntry> {
  final String id;
  final String diaryDate;
  final String zoneId;
  final int offsetMinutes;
  final String meal;
  final String? productId;
  final String? recipeId;
  final String nameSnapshot;
  final double grams;
  final String? portionName;
  final double? energyKcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final int completeness;
  final String? note;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const NutritionDiaryEntry({
    required this.id,
    required this.diaryDate,
    required this.zoneId,
    required this.offsetMinutes,
    required this.meal,
    this.productId,
    this.recipeId,
    required this.nameSnapshot,
    required this.grams,
    this.portionName,
    this.energyKcal,
    this.proteinG,
    this.fatG,
    this.carbsG,
    required this.completeness,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['diary_date'] = Variable<String>(diaryDate);
    map['zone_id'] = Variable<String>(zoneId);
    map['offset_minutes'] = Variable<int>(offsetMinutes);
    map['meal'] = Variable<String>(meal);
    if (!nullToAbsent || productId != null) {
      map['product_id'] = Variable<String>(productId);
    }
    if (!nullToAbsent || recipeId != null) {
      map['recipe_id'] = Variable<String>(recipeId);
    }
    map['name_snapshot'] = Variable<String>(nameSnapshot);
    map['grams'] = Variable<double>(grams);
    if (!nullToAbsent || portionName != null) {
      map['portion_name'] = Variable<String>(portionName);
    }
    if (!nullToAbsent || energyKcal != null) {
      map['energy_kcal'] = Variable<double>(energyKcal);
    }
    if (!nullToAbsent || proteinG != null) {
      map['protein_g'] = Variable<double>(proteinG);
    }
    if (!nullToAbsent || fatG != null) {
      map['fat_g'] = Variable<double>(fatG);
    }
    if (!nullToAbsent || carbsG != null) {
      map['carbs_g'] = Variable<double>(carbsG);
    }
    map['completeness'] = Variable<int>(completeness);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  NutritionDiaryEntriesCompanion toCompanion(bool nullToAbsent) {
    return NutritionDiaryEntriesCompanion(
      id: Value(id),
      diaryDate: Value(diaryDate),
      zoneId: Value(zoneId),
      offsetMinutes: Value(offsetMinutes),
      meal: Value(meal),
      productId: productId == null && nullToAbsent
          ? const Value.absent()
          : Value(productId),
      recipeId: recipeId == null && nullToAbsent
          ? const Value.absent()
          : Value(recipeId),
      nameSnapshot: Value(nameSnapshot),
      grams: Value(grams),
      portionName: portionName == null && nullToAbsent
          ? const Value.absent()
          : Value(portionName),
      energyKcal: energyKcal == null && nullToAbsent
          ? const Value.absent()
          : Value(energyKcal),
      proteinG: proteinG == null && nullToAbsent
          ? const Value.absent()
          : Value(proteinG),
      fatG: fatG == null && nullToAbsent ? const Value.absent() : Value(fatG),
      carbsG: carbsG == null && nullToAbsent
          ? const Value.absent()
          : Value(carbsG),
      completeness: Value(completeness),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory NutritionDiaryEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NutritionDiaryEntry(
      id: serializer.fromJson<String>(json['id']),
      diaryDate: serializer.fromJson<String>(json['diary_date']),
      zoneId: serializer.fromJson<String>(json['zone_id']),
      offsetMinutes: serializer.fromJson<int>(json['offset_minutes']),
      meal: serializer.fromJson<String>(json['meal']),
      productId: serializer.fromJson<String?>(json['product_id']),
      recipeId: serializer.fromJson<String?>(json['recipe_id']),
      nameSnapshot: serializer.fromJson<String>(json['name_snapshot']),
      grams: serializer.fromJson<double>(json['grams']),
      portionName: serializer.fromJson<String?>(json['portion_name']),
      energyKcal: serializer.fromJson<double?>(json['energy_kcal']),
      proteinG: serializer.fromJson<double?>(json['protein_g']),
      fatG: serializer.fromJson<double?>(json['fat_g']),
      carbsG: serializer.fromJson<double?>(json['carbs_g']),
      completeness: serializer.fromJson<int>(json['completeness']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'diary_date': serializer.toJson<String>(diaryDate),
      'zone_id': serializer.toJson<String>(zoneId),
      'offset_minutes': serializer.toJson<int>(offsetMinutes),
      'meal': serializer.toJson<String>(meal),
      'product_id': serializer.toJson<String?>(productId),
      'recipe_id': serializer.toJson<String?>(recipeId),
      'name_snapshot': serializer.toJson<String>(nameSnapshot),
      'grams': serializer.toJson<double>(grams),
      'portion_name': serializer.toJson<String?>(portionName),
      'energy_kcal': serializer.toJson<double?>(energyKcal),
      'protein_g': serializer.toJson<double?>(proteinG),
      'fat_g': serializer.toJson<double?>(fatG),
      'carbs_g': serializer.toJson<double?>(carbsG),
      'completeness': serializer.toJson<int>(completeness),
      'note': serializer.toJson<String?>(note),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  NutritionDiaryEntry copyWith({
    String? id,
    String? diaryDate,
    String? zoneId,
    int? offsetMinutes,
    String? meal,
    Value<String?> productId = const Value.absent(),
    Value<String?> recipeId = const Value.absent(),
    String? nameSnapshot,
    double? grams,
    Value<String?> portionName = const Value.absent(),
    Value<double?> energyKcal = const Value.absent(),
    Value<double?> proteinG = const Value.absent(),
    Value<double?> fatG = const Value.absent(),
    Value<double?> carbsG = const Value.absent(),
    int? completeness,
    Value<String?> note = const Value.absent(),
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => NutritionDiaryEntry(
    id: id ?? this.id,
    diaryDate: diaryDate ?? this.diaryDate,
    zoneId: zoneId ?? this.zoneId,
    offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    meal: meal ?? this.meal,
    productId: productId.present ? productId.value : this.productId,
    recipeId: recipeId.present ? recipeId.value : this.recipeId,
    nameSnapshot: nameSnapshot ?? this.nameSnapshot,
    grams: grams ?? this.grams,
    portionName: portionName.present ? portionName.value : this.portionName,
    energyKcal: energyKcal.present ? energyKcal.value : this.energyKcal,
    proteinG: proteinG.present ? proteinG.value : this.proteinG,
    fatG: fatG.present ? fatG.value : this.fatG,
    carbsG: carbsG.present ? carbsG.value : this.carbsG,
    completeness: completeness ?? this.completeness,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  NutritionDiaryEntry copyWithCompanion(NutritionDiaryEntriesCompanion data) {
    return NutritionDiaryEntry(
      id: data.id.present ? data.id.value : this.id,
      diaryDate: data.diaryDate.present ? data.diaryDate.value : this.diaryDate,
      zoneId: data.zoneId.present ? data.zoneId.value : this.zoneId,
      offsetMinutes: data.offsetMinutes.present
          ? data.offsetMinutes.value
          : this.offsetMinutes,
      meal: data.meal.present ? data.meal.value : this.meal,
      productId: data.productId.present ? data.productId.value : this.productId,
      recipeId: data.recipeId.present ? data.recipeId.value : this.recipeId,
      nameSnapshot: data.nameSnapshot.present
          ? data.nameSnapshot.value
          : this.nameSnapshot,
      grams: data.grams.present ? data.grams.value : this.grams,
      portionName: data.portionName.present
          ? data.portionName.value
          : this.portionName,
      energyKcal: data.energyKcal.present
          ? data.energyKcal.value
          : this.energyKcal,
      proteinG: data.proteinG.present ? data.proteinG.value : this.proteinG,
      fatG: data.fatG.present ? data.fatG.value : this.fatG,
      carbsG: data.carbsG.present ? data.carbsG.value : this.carbsG,
      completeness: data.completeness.present
          ? data.completeness.value
          : this.completeness,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NutritionDiaryEntry(')
          ..write('id: $id, ')
          ..write('diaryDate: $diaryDate, ')
          ..write('zoneId: $zoneId, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('meal: $meal, ')
          ..write('productId: $productId, ')
          ..write('recipeId: $recipeId, ')
          ..write('nameSnapshot: $nameSnapshot, ')
          ..write('grams: $grams, ')
          ..write('portionName: $portionName, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('fatG: $fatG, ')
          ..write('carbsG: $carbsG, ')
          ..write('completeness: $completeness, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    diaryDate,
    zoneId,
    offsetMinutes,
    meal,
    productId,
    recipeId,
    nameSnapshot,
    grams,
    portionName,
    energyKcal,
    proteinG,
    fatG,
    carbsG,
    completeness,
    note,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NutritionDiaryEntry &&
          other.id == this.id &&
          other.diaryDate == this.diaryDate &&
          other.zoneId == this.zoneId &&
          other.offsetMinutes == this.offsetMinutes &&
          other.meal == this.meal &&
          other.productId == this.productId &&
          other.recipeId == this.recipeId &&
          other.nameSnapshot == this.nameSnapshot &&
          other.grams == this.grams &&
          other.portionName == this.portionName &&
          other.energyKcal == this.energyKcal &&
          other.proteinG == this.proteinG &&
          other.fatG == this.fatG &&
          other.carbsG == this.carbsG &&
          other.completeness == this.completeness &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class NutritionDiaryEntriesCompanion
    extends UpdateCompanion<NutritionDiaryEntry> {
  final Value<String> id;
  final Value<String> diaryDate;
  final Value<String> zoneId;
  final Value<int> offsetMinutes;
  final Value<String> meal;
  final Value<String?> productId;
  final Value<String?> recipeId;
  final Value<String> nameSnapshot;
  final Value<double> grams;
  final Value<String?> portionName;
  final Value<double?> energyKcal;
  final Value<double?> proteinG;
  final Value<double?> fatG;
  final Value<double?> carbsG;
  final Value<int> completeness;
  final Value<String?> note;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const NutritionDiaryEntriesCompanion({
    this.id = const Value.absent(),
    this.diaryDate = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.offsetMinutes = const Value.absent(),
    this.meal = const Value.absent(),
    this.productId = const Value.absent(),
    this.recipeId = const Value.absent(),
    this.nameSnapshot = const Value.absent(),
    this.grams = const Value.absent(),
    this.portionName = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.proteinG = const Value.absent(),
    this.fatG = const Value.absent(),
    this.carbsG = const Value.absent(),
    this.completeness = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NutritionDiaryEntriesCompanion.insert({
    required String id,
    required String diaryDate,
    required String zoneId,
    required int offsetMinutes,
    required String meal,
    this.productId = const Value.absent(),
    this.recipeId = const Value.absent(),
    required String nameSnapshot,
    required double grams,
    this.portionName = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.proteinG = const Value.absent(),
    this.fatG = const Value.absent(),
    this.carbsG = const Value.absent(),
    this.completeness = const Value.absent(),
    this.note = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       diaryDate = Value(diaryDate),
       zoneId = Value(zoneId),
       offsetMinutes = Value(offsetMinutes),
       meal = Value(meal),
       nameSnapshot = Value(nameSnapshot),
       grams = Value(grams),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<NutritionDiaryEntry> custom({
    Expression<String>? id,
    Expression<String>? diaryDate,
    Expression<String>? zoneId,
    Expression<int>? offsetMinutes,
    Expression<String>? meal,
    Expression<String>? productId,
    Expression<String>? recipeId,
    Expression<String>? nameSnapshot,
    Expression<double>? grams,
    Expression<String>? portionName,
    Expression<double>? energyKcal,
    Expression<double>? proteinG,
    Expression<double>? fatG,
    Expression<double>? carbsG,
    Expression<int>? completeness,
    Expression<String>? note,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (diaryDate != null) 'diary_date': diaryDate,
      if (zoneId != null) 'zone_id': zoneId,
      if (offsetMinutes != null) 'offset_minutes': offsetMinutes,
      if (meal != null) 'meal': meal,
      if (productId != null) 'product_id': productId,
      if (recipeId != null) 'recipe_id': recipeId,
      if (nameSnapshot != null) 'name_snapshot': nameSnapshot,
      if (grams != null) 'grams': grams,
      if (portionName != null) 'portion_name': portionName,
      if (energyKcal != null) 'energy_kcal': energyKcal,
      if (proteinG != null) 'protein_g': proteinG,
      if (fatG != null) 'fat_g': fatG,
      if (carbsG != null) 'carbs_g': carbsG,
      if (completeness != null) 'completeness': completeness,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NutritionDiaryEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? diaryDate,
    Value<String>? zoneId,
    Value<int>? offsetMinutes,
    Value<String>? meal,
    Value<String?>? productId,
    Value<String?>? recipeId,
    Value<String>? nameSnapshot,
    Value<double>? grams,
    Value<String?>? portionName,
    Value<double?>? energyKcal,
    Value<double?>? proteinG,
    Value<double?>? fatG,
    Value<double?>? carbsG,
    Value<int>? completeness,
    Value<String?>? note,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return NutritionDiaryEntriesCompanion(
      id: id ?? this.id,
      diaryDate: diaryDate ?? this.diaryDate,
      zoneId: zoneId ?? this.zoneId,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      meal: meal ?? this.meal,
      productId: productId ?? this.productId,
      recipeId: recipeId ?? this.recipeId,
      nameSnapshot: nameSnapshot ?? this.nameSnapshot,
      grams: grams ?? this.grams,
      portionName: portionName ?? this.portionName,
      energyKcal: energyKcal ?? this.energyKcal,
      proteinG: proteinG ?? this.proteinG,
      fatG: fatG ?? this.fatG,
      carbsG: carbsG ?? this.carbsG,
      completeness: completeness ?? this.completeness,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (diaryDate.present) {
      map['diary_date'] = Variable<String>(diaryDate.value);
    }
    if (zoneId.present) {
      map['zone_id'] = Variable<String>(zoneId.value);
    }
    if (offsetMinutes.present) {
      map['offset_minutes'] = Variable<int>(offsetMinutes.value);
    }
    if (meal.present) {
      map['meal'] = Variable<String>(meal.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (recipeId.present) {
      map['recipe_id'] = Variable<String>(recipeId.value);
    }
    if (nameSnapshot.present) {
      map['name_snapshot'] = Variable<String>(nameSnapshot.value);
    }
    if (grams.present) {
      map['grams'] = Variable<double>(grams.value);
    }
    if (portionName.present) {
      map['portion_name'] = Variable<String>(portionName.value);
    }
    if (energyKcal.present) {
      map['energy_kcal'] = Variable<double>(energyKcal.value);
    }
    if (proteinG.present) {
      map['protein_g'] = Variable<double>(proteinG.value);
    }
    if (fatG.present) {
      map['fat_g'] = Variable<double>(fatG.value);
    }
    if (carbsG.present) {
      map['carbs_g'] = Variable<double>(carbsG.value);
    }
    if (completeness.present) {
      map['completeness'] = Variable<int>(completeness.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NutritionDiaryEntriesCompanion(')
          ..write('id: $id, ')
          ..write('diaryDate: $diaryDate, ')
          ..write('zoneId: $zoneId, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('meal: $meal, ')
          ..write('productId: $productId, ')
          ..write('recipeId: $recipeId, ')
          ..write('nameSnapshot: $nameSnapshot, ')
          ..write('grams: $grams, ')
          ..write('portionName: $portionName, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('fatG: $fatG, ')
          ..write('carbsG: $carbsG, ')
          ..write('completeness: $completeness, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class NutritionWaterEntries extends Table
    with TableInfo<NutritionWaterEntries, NutritionWaterEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NutritionWaterEntries(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _diaryDateMeta = const VerificationMeta(
    'diaryDate',
  );
  late final GeneratedColumn<String> diaryDate = GeneratedColumn<String>(
    'diary_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _zoneIdMeta = const VerificationMeta('zoneId');
  late final GeneratedColumn<String> zoneId = GeneratedColumn<String>(
    'zone_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _offsetMinutesMeta = const VerificationMeta(
    'offsetMinutes',
  );
  late final GeneratedColumn<int> offsetMinutes = GeneratedColumn<int>(
    'offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _volumeMlMeta = const VerificationMeta(
    'volumeMl',
  );
  late final GeneratedColumn<int> volumeMl = GeneratedColumn<int>(
    'volume_ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (volume_ml > 0)',
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  late final GeneratedColumn<String> recordedAt = GeneratedColumn<String>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    diaryDate,
    zoneId,
    offsetMinutes,
    volumeMl,
    recordedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nutrition_water_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<NutritionWaterEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('diary_date')) {
      context.handle(
        _diaryDateMeta,
        diaryDate.isAcceptableOrUnknown(data['diary_date']!, _diaryDateMeta),
      );
    } else if (isInserting) {
      context.missing(_diaryDateMeta);
    }
    if (data.containsKey('zone_id')) {
      context.handle(
        _zoneIdMeta,
        zoneId.isAcceptableOrUnknown(data['zone_id']!, _zoneIdMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneIdMeta);
    }
    if (data.containsKey('offset_minutes')) {
      context.handle(
        _offsetMinutesMeta,
        offsetMinutes.isAcceptableOrUnknown(
          data['offset_minutes']!,
          _offsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_offsetMinutesMeta);
    }
    if (data.containsKey('volume_ml')) {
      context.handle(
        _volumeMlMeta,
        volumeMl.isAcceptableOrUnknown(data['volume_ml']!, _volumeMlMeta),
      );
    } else if (isInserting) {
      context.missing(_volumeMlMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NutritionWaterEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NutritionWaterEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      diaryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}diary_date'],
      )!,
      zoneId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone_id'],
      )!,
      offsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}offset_minutes'],
      )!,
      volumeMl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}volume_ml'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recorded_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  NutritionWaterEntries createAlias(String alias) {
    return NutritionWaterEntries(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class NutritionWaterEntry extends DataClass
    implements Insertable<NutritionWaterEntry> {
  final String id;
  final String diaryDate;
  final String zoneId;
  final int offsetMinutes;
  final int volumeMl;
  final String recordedAt;
  final int localRevision;
  final String? deletedAt;
  const NutritionWaterEntry({
    required this.id,
    required this.diaryDate,
    required this.zoneId,
    required this.offsetMinutes,
    required this.volumeMl,
    required this.recordedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['diary_date'] = Variable<String>(diaryDate);
    map['zone_id'] = Variable<String>(zoneId);
    map['offset_minutes'] = Variable<int>(offsetMinutes);
    map['volume_ml'] = Variable<int>(volumeMl);
    map['recorded_at'] = Variable<String>(recordedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  NutritionWaterEntriesCompanion toCompanion(bool nullToAbsent) {
    return NutritionWaterEntriesCompanion(
      id: Value(id),
      diaryDate: Value(diaryDate),
      zoneId: Value(zoneId),
      offsetMinutes: Value(offsetMinutes),
      volumeMl: Value(volumeMl),
      recordedAt: Value(recordedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory NutritionWaterEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NutritionWaterEntry(
      id: serializer.fromJson<String>(json['id']),
      diaryDate: serializer.fromJson<String>(json['diary_date']),
      zoneId: serializer.fromJson<String>(json['zone_id']),
      offsetMinutes: serializer.fromJson<int>(json['offset_minutes']),
      volumeMl: serializer.fromJson<int>(json['volume_ml']),
      recordedAt: serializer.fromJson<String>(json['recorded_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'diary_date': serializer.toJson<String>(diaryDate),
      'zone_id': serializer.toJson<String>(zoneId),
      'offset_minutes': serializer.toJson<int>(offsetMinutes),
      'volume_ml': serializer.toJson<int>(volumeMl),
      'recorded_at': serializer.toJson<String>(recordedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  NutritionWaterEntry copyWith({
    String? id,
    String? diaryDate,
    String? zoneId,
    int? offsetMinutes,
    int? volumeMl,
    String? recordedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => NutritionWaterEntry(
    id: id ?? this.id,
    diaryDate: diaryDate ?? this.diaryDate,
    zoneId: zoneId ?? this.zoneId,
    offsetMinutes: offsetMinutes ?? this.offsetMinutes,
    volumeMl: volumeMl ?? this.volumeMl,
    recordedAt: recordedAt ?? this.recordedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  NutritionWaterEntry copyWithCompanion(NutritionWaterEntriesCompanion data) {
    return NutritionWaterEntry(
      id: data.id.present ? data.id.value : this.id,
      diaryDate: data.diaryDate.present ? data.diaryDate.value : this.diaryDate,
      zoneId: data.zoneId.present ? data.zoneId.value : this.zoneId,
      offsetMinutes: data.offsetMinutes.present
          ? data.offsetMinutes.value
          : this.offsetMinutes,
      volumeMl: data.volumeMl.present ? data.volumeMl.value : this.volumeMl,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NutritionWaterEntry(')
          ..write('id: $id, ')
          ..write('diaryDate: $diaryDate, ')
          ..write('zoneId: $zoneId, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('volumeMl: $volumeMl, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    diaryDate,
    zoneId,
    offsetMinutes,
    volumeMl,
    recordedAt,
    localRevision,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NutritionWaterEntry &&
          other.id == this.id &&
          other.diaryDate == this.diaryDate &&
          other.zoneId == this.zoneId &&
          other.offsetMinutes == this.offsetMinutes &&
          other.volumeMl == this.volumeMl &&
          other.recordedAt == this.recordedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class NutritionWaterEntriesCompanion
    extends UpdateCompanion<NutritionWaterEntry> {
  final Value<String> id;
  final Value<String> diaryDate;
  final Value<String> zoneId;
  final Value<int> offsetMinutes;
  final Value<int> volumeMl;
  final Value<String> recordedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const NutritionWaterEntriesCompanion({
    this.id = const Value.absent(),
    this.diaryDate = const Value.absent(),
    this.zoneId = const Value.absent(),
    this.offsetMinutes = const Value.absent(),
    this.volumeMl = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NutritionWaterEntriesCompanion.insert({
    required String id,
    required String diaryDate,
    required String zoneId,
    required int offsetMinutes,
    required int volumeMl,
    required String recordedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       diaryDate = Value(diaryDate),
       zoneId = Value(zoneId),
       offsetMinutes = Value(offsetMinutes),
       volumeMl = Value(volumeMl),
       recordedAt = Value(recordedAt);
  static Insertable<NutritionWaterEntry> custom({
    Expression<String>? id,
    Expression<String>? diaryDate,
    Expression<String>? zoneId,
    Expression<int>? offsetMinutes,
    Expression<int>? volumeMl,
    Expression<String>? recordedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (diaryDate != null) 'diary_date': diaryDate,
      if (zoneId != null) 'zone_id': zoneId,
      if (offsetMinutes != null) 'offset_minutes': offsetMinutes,
      if (volumeMl != null) 'volume_ml': volumeMl,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NutritionWaterEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? diaryDate,
    Value<String>? zoneId,
    Value<int>? offsetMinutes,
    Value<int>? volumeMl,
    Value<String>? recordedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return NutritionWaterEntriesCompanion(
      id: id ?? this.id,
      diaryDate: diaryDate ?? this.diaryDate,
      zoneId: zoneId ?? this.zoneId,
      offsetMinutes: offsetMinutes ?? this.offsetMinutes,
      volumeMl: volumeMl ?? this.volumeMl,
      recordedAt: recordedAt ?? this.recordedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (diaryDate.present) {
      map['diary_date'] = Variable<String>(diaryDate.value);
    }
    if (zoneId.present) {
      map['zone_id'] = Variable<String>(zoneId.value);
    }
    if (offsetMinutes.present) {
      map['offset_minutes'] = Variable<int>(offsetMinutes.value);
    }
    if (volumeMl.present) {
      map['volume_ml'] = Variable<int>(volumeMl.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<String>(recordedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NutritionWaterEntriesCompanion(')
          ..write('id: $id, ')
          ..write('diaryDate: $diaryDate, ')
          ..write('zoneId: $zoneId, ')
          ..write('offsetMinutes: $offsetMinutes, ')
          ..write('volumeMl: $volumeMl, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class NutritionTargets extends Table
    with TableInfo<NutritionTargets, NutritionTarget> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NutritionTargets(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _effectiveFromMeta = const VerificationMeta(
    'effectiveFrom',
  );
  late final GeneratedColumn<String> effectiveFrom = GeneratedColumn<String>(
    'effective_from',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _effectiveToMeta = const VerificationMeta(
    'effectiveTo',
  );
  late final GeneratedColumn<String> effectiveTo = GeneratedColumn<String>(
    'effective_to',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _energyKcalMeta = const VerificationMeta(
    'energyKcal',
  );
  late final GeneratedColumn<double> energyKcal = GeneratedColumn<double>(
    'energy_kcal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _proteinGMeta = const VerificationMeta(
    'proteinG',
  );
  late final GeneratedColumn<double> proteinG = GeneratedColumn<double>(
    'protein_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fatGMeta = const VerificationMeta('fatG');
  late final GeneratedColumn<double> fatG = GeneratedColumn<double>(
    'fat_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _carbsGMeta = const VerificationMeta('carbsG');
  late final GeneratedColumn<double> carbsG = GeneratedColumn<double>(
    'carbs_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _waterMlMeta = const VerificationMeta(
    'waterMl',
  );
  late final GeneratedColumn<int> waterMl = GeneratedColumn<int>(
    'water_ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    effectiveFrom,
    effectiveTo,
    energyKcal,
    proteinG,
    fatG,
    carbsG,
    waterMl,
    source,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nutrition_targets';
  @override
  VerificationContext validateIntegrity(
    Insertable<NutritionTarget> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('effective_from')) {
      context.handle(
        _effectiveFromMeta,
        effectiveFrom.isAcceptableOrUnknown(
          data['effective_from']!,
          _effectiveFromMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveFromMeta);
    }
    if (data.containsKey('effective_to')) {
      context.handle(
        _effectiveToMeta,
        effectiveTo.isAcceptableOrUnknown(
          data['effective_to']!,
          _effectiveToMeta,
        ),
      );
    }
    if (data.containsKey('energy_kcal')) {
      context.handle(
        _energyKcalMeta,
        energyKcal.isAcceptableOrUnknown(data['energy_kcal']!, _energyKcalMeta),
      );
    } else if (isInserting) {
      context.missing(_energyKcalMeta);
    }
    if (data.containsKey('protein_g')) {
      context.handle(
        _proteinGMeta,
        proteinG.isAcceptableOrUnknown(data['protein_g']!, _proteinGMeta),
      );
    } else if (isInserting) {
      context.missing(_proteinGMeta);
    }
    if (data.containsKey('fat_g')) {
      context.handle(
        _fatGMeta,
        fatG.isAcceptableOrUnknown(data['fat_g']!, _fatGMeta),
      );
    } else if (isInserting) {
      context.missing(_fatGMeta);
    }
    if (data.containsKey('carbs_g')) {
      context.handle(
        _carbsGMeta,
        carbsG.isAcceptableOrUnknown(data['carbs_g']!, _carbsGMeta),
      );
    } else if (isInserting) {
      context.missing(_carbsGMeta);
    }
    if (data.containsKey('water_ml')) {
      context.handle(
        _waterMlMeta,
        waterMl.isAcceptableOrUnknown(data['water_ml']!, _waterMlMeta),
      );
    } else if (isInserting) {
      context.missing(_waterMlMeta);
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NutritionTarget map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NutritionTarget(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      effectiveFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_from'],
      )!,
      effectiveTo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}effective_to'],
      ),
      energyKcal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}energy_kcal'],
      )!,
      proteinG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_g'],
      )!,
      fatG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_g'],
      )!,
      carbsG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carbs_g'],
      )!,
      waterMl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}water_ml'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  NutritionTargets createAlias(String alias) {
    return NutritionTargets(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class NutritionTarget extends DataClass implements Insertable<NutritionTarget> {
  final String id;
  final String effectiveFrom;
  final String? effectiveTo;
  final double energyKcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final int waterMl;
  final String source;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const NutritionTarget({
    required this.id,
    required this.effectiveFrom,
    this.effectiveTo,
    required this.energyKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.waterMl,
    required this.source,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['effective_from'] = Variable<String>(effectiveFrom);
    if (!nullToAbsent || effectiveTo != null) {
      map['effective_to'] = Variable<String>(effectiveTo);
    }
    map['energy_kcal'] = Variable<double>(energyKcal);
    map['protein_g'] = Variable<double>(proteinG);
    map['fat_g'] = Variable<double>(fatG);
    map['carbs_g'] = Variable<double>(carbsG);
    map['water_ml'] = Variable<int>(waterMl);
    map['source'] = Variable<String>(source);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  NutritionTargetsCompanion toCompanion(bool nullToAbsent) {
    return NutritionTargetsCompanion(
      id: Value(id),
      effectiveFrom: Value(effectiveFrom),
      effectiveTo: effectiveTo == null && nullToAbsent
          ? const Value.absent()
          : Value(effectiveTo),
      energyKcal: Value(energyKcal),
      proteinG: Value(proteinG),
      fatG: Value(fatG),
      carbsG: Value(carbsG),
      waterMl: Value(waterMl),
      source: Value(source),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory NutritionTarget.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NutritionTarget(
      id: serializer.fromJson<String>(json['id']),
      effectiveFrom: serializer.fromJson<String>(json['effective_from']),
      effectiveTo: serializer.fromJson<String?>(json['effective_to']),
      energyKcal: serializer.fromJson<double>(json['energy_kcal']),
      proteinG: serializer.fromJson<double>(json['protein_g']),
      fatG: serializer.fromJson<double>(json['fat_g']),
      carbsG: serializer.fromJson<double>(json['carbs_g']),
      waterMl: serializer.fromJson<int>(json['water_ml']),
      source: serializer.fromJson<String>(json['source']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'effective_from': serializer.toJson<String>(effectiveFrom),
      'effective_to': serializer.toJson<String?>(effectiveTo),
      'energy_kcal': serializer.toJson<double>(energyKcal),
      'protein_g': serializer.toJson<double>(proteinG),
      'fat_g': serializer.toJson<double>(fatG),
      'carbs_g': serializer.toJson<double>(carbsG),
      'water_ml': serializer.toJson<int>(waterMl),
      'source': serializer.toJson<String>(source),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  NutritionTarget copyWith({
    String? id,
    String? effectiveFrom,
    Value<String?> effectiveTo = const Value.absent(),
    double? energyKcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
    int? waterMl,
    String? source,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => NutritionTarget(
    id: id ?? this.id,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    effectiveTo: effectiveTo.present ? effectiveTo.value : this.effectiveTo,
    energyKcal: energyKcal ?? this.energyKcal,
    proteinG: proteinG ?? this.proteinG,
    fatG: fatG ?? this.fatG,
    carbsG: carbsG ?? this.carbsG,
    waterMl: waterMl ?? this.waterMl,
    source: source ?? this.source,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  NutritionTarget copyWithCompanion(NutritionTargetsCompanion data) {
    return NutritionTarget(
      id: data.id.present ? data.id.value : this.id,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      effectiveTo: data.effectiveTo.present
          ? data.effectiveTo.value
          : this.effectiveTo,
      energyKcal: data.energyKcal.present
          ? data.energyKcal.value
          : this.energyKcal,
      proteinG: data.proteinG.present ? data.proteinG.value : this.proteinG,
      fatG: data.fatG.present ? data.fatG.value : this.fatG,
      carbsG: data.carbsG.present ? data.carbsG.value : this.carbsG,
      waterMl: data.waterMl.present ? data.waterMl.value : this.waterMl,
      source: data.source.present ? data.source.value : this.source,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NutritionTarget(')
          ..write('id: $id, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('effectiveTo: $effectiveTo, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('fatG: $fatG, ')
          ..write('carbsG: $carbsG, ')
          ..write('waterMl: $waterMl, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    effectiveFrom,
    effectiveTo,
    energyKcal,
    proteinG,
    fatG,
    carbsG,
    waterMl,
    source,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NutritionTarget &&
          other.id == this.id &&
          other.effectiveFrom == this.effectiveFrom &&
          other.effectiveTo == this.effectiveTo &&
          other.energyKcal == this.energyKcal &&
          other.proteinG == this.proteinG &&
          other.fatG == this.fatG &&
          other.carbsG == this.carbsG &&
          other.waterMl == this.waterMl &&
          other.source == this.source &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class NutritionTargetsCompanion extends UpdateCompanion<NutritionTarget> {
  final Value<String> id;
  final Value<String> effectiveFrom;
  final Value<String?> effectiveTo;
  final Value<double> energyKcal;
  final Value<double> proteinG;
  final Value<double> fatG;
  final Value<double> carbsG;
  final Value<int> waterMl;
  final Value<String> source;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const NutritionTargetsCompanion({
    this.id = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.effectiveTo = const Value.absent(),
    this.energyKcal = const Value.absent(),
    this.proteinG = const Value.absent(),
    this.fatG = const Value.absent(),
    this.carbsG = const Value.absent(),
    this.waterMl = const Value.absent(),
    this.source = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NutritionTargetsCompanion.insert({
    required String id,
    required String effectiveFrom,
    this.effectiveTo = const Value.absent(),
    required double energyKcal,
    required double proteinG,
    required double fatG,
    required double carbsG,
    required int waterMl,
    required String source,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       effectiveFrom = Value(effectiveFrom),
       energyKcal = Value(energyKcal),
       proteinG = Value(proteinG),
       fatG = Value(fatG),
       carbsG = Value(carbsG),
       waterMl = Value(waterMl),
       source = Value(source),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<NutritionTarget> custom({
    Expression<String>? id,
    Expression<String>? effectiveFrom,
    Expression<String>? effectiveTo,
    Expression<double>? energyKcal,
    Expression<double>? proteinG,
    Expression<double>? fatG,
    Expression<double>? carbsG,
    Expression<int>? waterMl,
    Expression<String>? source,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (effectiveTo != null) 'effective_to': effectiveTo,
      if (energyKcal != null) 'energy_kcal': energyKcal,
      if (proteinG != null) 'protein_g': proteinG,
      if (fatG != null) 'fat_g': fatG,
      if (carbsG != null) 'carbs_g': carbsG,
      if (waterMl != null) 'water_ml': waterMl,
      if (source != null) 'source': source,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NutritionTargetsCompanion copyWith({
    Value<String>? id,
    Value<String>? effectiveFrom,
    Value<String?>? effectiveTo,
    Value<double>? energyKcal,
    Value<double>? proteinG,
    Value<double>? fatG,
    Value<double>? carbsG,
    Value<int>? waterMl,
    Value<String>? source,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return NutritionTargetsCompanion(
      id: id ?? this.id,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      effectiveTo: effectiveTo ?? this.effectiveTo,
      energyKcal: energyKcal ?? this.energyKcal,
      proteinG: proteinG ?? this.proteinG,
      fatG: fatG ?? this.fatG,
      carbsG: carbsG ?? this.carbsG,
      waterMl: waterMl ?? this.waterMl,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(effectiveFrom.value);
    }
    if (effectiveTo.present) {
      map['effective_to'] = Variable<String>(effectiveTo.value);
    }
    if (energyKcal.present) {
      map['energy_kcal'] = Variable<double>(energyKcal.value);
    }
    if (proteinG.present) {
      map['protein_g'] = Variable<double>(proteinG.value);
    }
    if (fatG.present) {
      map['fat_g'] = Variable<double>(fatG.value);
    }
    if (carbsG.present) {
      map['carbs_g'] = Variable<double>(carbsG.value);
    }
    if (waterMl.present) {
      map['water_ml'] = Variable<int>(waterMl.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NutritionTargetsCompanion(')
          ..write('id: $id, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('effectiveTo: $effectiveTo, ')
          ..write('energyKcal: $energyKcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('fatG: $fatG, ')
          ..write('carbsG: $carbsG, ')
          ..write('waterMl: $waterMl, ')
          ..write('source: $source, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class NutritionRecipes extends Table
    with TableInfo<NutritionRecipes, NutritionRecipe> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NutritionRecipes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ingredientsPayloadMeta =
      const VerificationMeta('ingredientsPayload');
  late final GeneratedColumn<String> ingredientsPayload =
      GeneratedColumn<String>(
        'ingredients_payload',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      );
  static const VerificationMeta _yieldGramsMeta = const VerificationMeta(
    'yieldGrams',
  );
  late final GeneratedColumn<double> yieldGrams = GeneratedColumn<double>(
    'yield_grams',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _yieldPortionsMeta = const VerificationMeta(
    'yieldPortions',
  );
  late final GeneratedColumn<int> yieldPortions = GeneratedColumn<int>(
    'yield_portions',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _energyKcalPer100gMeta = const VerificationMeta(
    'energyKcalPer100g',
  );
  late final GeneratedColumn<double> energyKcalPer100g =
      GeneratedColumn<double>(
        'energy_kcal_per_100g',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _proteinGPer100gMeta = const VerificationMeta(
    'proteinGPer100g',
  );
  late final GeneratedColumn<double> proteinGPer100g = GeneratedColumn<double>(
    'protein_g_per_100g',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _fatGPer100gMeta = const VerificationMeta(
    'fatGPer100g',
  );
  late final GeneratedColumn<double> fatGPer100g = GeneratedColumn<double>(
    'fat_g_per_100g',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _carbsGPer100gMeta = const VerificationMeta(
    'carbsGPer100g',
  );
  late final GeneratedColumn<double> carbsGPer100g = GeneratedColumn<double>(
    'carbs_g_per_100g',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    ingredientsPayload,
    yieldGrams,
    yieldPortions,
    energyKcalPer100g,
    proteinGPer100g,
    fatGPer100g,
    carbsGPer100g,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nutrition_recipes';
  @override
  VerificationContext validateIntegrity(
    Insertable<NutritionRecipe> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('ingredients_payload')) {
      context.handle(
        _ingredientsPayloadMeta,
        ingredientsPayload.isAcceptableOrUnknown(
          data['ingredients_payload']!,
          _ingredientsPayloadMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_ingredientsPayloadMeta);
    }
    if (data.containsKey('yield_grams')) {
      context.handle(
        _yieldGramsMeta,
        yieldGrams.isAcceptableOrUnknown(data['yield_grams']!, _yieldGramsMeta),
      );
    }
    if (data.containsKey('yield_portions')) {
      context.handle(
        _yieldPortionsMeta,
        yieldPortions.isAcceptableOrUnknown(
          data['yield_portions']!,
          _yieldPortionsMeta,
        ),
      );
    }
    if (data.containsKey('energy_kcal_per_100g')) {
      context.handle(
        _energyKcalPer100gMeta,
        energyKcalPer100g.isAcceptableOrUnknown(
          data['energy_kcal_per_100g']!,
          _energyKcalPer100gMeta,
        ),
      );
    }
    if (data.containsKey('protein_g_per_100g')) {
      context.handle(
        _proteinGPer100gMeta,
        proteinGPer100g.isAcceptableOrUnknown(
          data['protein_g_per_100g']!,
          _proteinGPer100gMeta,
        ),
      );
    }
    if (data.containsKey('fat_g_per_100g')) {
      context.handle(
        _fatGPer100gMeta,
        fatGPer100g.isAcceptableOrUnknown(
          data['fat_g_per_100g']!,
          _fatGPer100gMeta,
        ),
      );
    }
    if (data.containsKey('carbs_g_per_100g')) {
      context.handle(
        _carbsGPer100gMeta,
        carbsGPer100g.isAcceptableOrUnknown(
          data['carbs_g_per_100g']!,
          _carbsGPer100gMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NutritionRecipe map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NutritionRecipe(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      ingredientsPayload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ingredients_payload'],
      )!,
      yieldGrams: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}yield_grams'],
      ),
      yieldPortions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yield_portions'],
      ),
      energyKcalPer100g: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}energy_kcal_per_100g'],
      ),
      proteinGPer100g: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_g_per_100g'],
      ),
      fatGPer100g: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_g_per_100g'],
      ),
      carbsGPer100g: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carbs_g_per_100g'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  NutritionRecipes createAlias(String alias) {
    return NutritionRecipes(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class NutritionRecipe extends DataClass implements Insertable<NutritionRecipe> {
  final String id;
  final String title;
  final String ingredientsPayload;
  final double? yieldGrams;
  final int? yieldPortions;
  final double? energyKcalPer100g;
  final double? proteinGPer100g;
  final double? fatGPer100g;
  final double? carbsGPer100g;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const NutritionRecipe({
    required this.id,
    required this.title,
    required this.ingredientsPayload,
    this.yieldGrams,
    this.yieldPortions,
    this.energyKcalPer100g,
    this.proteinGPer100g,
    this.fatGPer100g,
    this.carbsGPer100g,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['ingredients_payload'] = Variable<String>(ingredientsPayload);
    if (!nullToAbsent || yieldGrams != null) {
      map['yield_grams'] = Variable<double>(yieldGrams);
    }
    if (!nullToAbsent || yieldPortions != null) {
      map['yield_portions'] = Variable<int>(yieldPortions);
    }
    if (!nullToAbsent || energyKcalPer100g != null) {
      map['energy_kcal_per_100g'] = Variable<double>(energyKcalPer100g);
    }
    if (!nullToAbsent || proteinGPer100g != null) {
      map['protein_g_per_100g'] = Variable<double>(proteinGPer100g);
    }
    if (!nullToAbsent || fatGPer100g != null) {
      map['fat_g_per_100g'] = Variable<double>(fatGPer100g);
    }
    if (!nullToAbsent || carbsGPer100g != null) {
      map['carbs_g_per_100g'] = Variable<double>(carbsGPer100g);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  NutritionRecipesCompanion toCompanion(bool nullToAbsent) {
    return NutritionRecipesCompanion(
      id: Value(id),
      title: Value(title),
      ingredientsPayload: Value(ingredientsPayload),
      yieldGrams: yieldGrams == null && nullToAbsent
          ? const Value.absent()
          : Value(yieldGrams),
      yieldPortions: yieldPortions == null && nullToAbsent
          ? const Value.absent()
          : Value(yieldPortions),
      energyKcalPer100g: energyKcalPer100g == null && nullToAbsent
          ? const Value.absent()
          : Value(energyKcalPer100g),
      proteinGPer100g: proteinGPer100g == null && nullToAbsent
          ? const Value.absent()
          : Value(proteinGPer100g),
      fatGPer100g: fatGPer100g == null && nullToAbsent
          ? const Value.absent()
          : Value(fatGPer100g),
      carbsGPer100g: carbsGPer100g == null && nullToAbsent
          ? const Value.absent()
          : Value(carbsGPer100g),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory NutritionRecipe.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NutritionRecipe(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      ingredientsPayload: serializer.fromJson<String>(
        json['ingredients_payload'],
      ),
      yieldGrams: serializer.fromJson<double?>(json['yield_grams']),
      yieldPortions: serializer.fromJson<int?>(json['yield_portions']),
      energyKcalPer100g: serializer.fromJson<double?>(
        json['energy_kcal_per_100g'],
      ),
      proteinGPer100g: serializer.fromJson<double?>(json['protein_g_per_100g']),
      fatGPer100g: serializer.fromJson<double?>(json['fat_g_per_100g']),
      carbsGPer100g: serializer.fromJson<double?>(json['carbs_g_per_100g']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'ingredients_payload': serializer.toJson<String>(ingredientsPayload),
      'yield_grams': serializer.toJson<double?>(yieldGrams),
      'yield_portions': serializer.toJson<int?>(yieldPortions),
      'energy_kcal_per_100g': serializer.toJson<double?>(energyKcalPer100g),
      'protein_g_per_100g': serializer.toJson<double?>(proteinGPer100g),
      'fat_g_per_100g': serializer.toJson<double?>(fatGPer100g),
      'carbs_g_per_100g': serializer.toJson<double?>(carbsGPer100g),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  NutritionRecipe copyWith({
    String? id,
    String? title,
    String? ingredientsPayload,
    Value<double?> yieldGrams = const Value.absent(),
    Value<int?> yieldPortions = const Value.absent(),
    Value<double?> energyKcalPer100g = const Value.absent(),
    Value<double?> proteinGPer100g = const Value.absent(),
    Value<double?> fatGPer100g = const Value.absent(),
    Value<double?> carbsGPer100g = const Value.absent(),
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => NutritionRecipe(
    id: id ?? this.id,
    title: title ?? this.title,
    ingredientsPayload: ingredientsPayload ?? this.ingredientsPayload,
    yieldGrams: yieldGrams.present ? yieldGrams.value : this.yieldGrams,
    yieldPortions: yieldPortions.present
        ? yieldPortions.value
        : this.yieldPortions,
    energyKcalPer100g: energyKcalPer100g.present
        ? energyKcalPer100g.value
        : this.energyKcalPer100g,
    proteinGPer100g: proteinGPer100g.present
        ? proteinGPer100g.value
        : this.proteinGPer100g,
    fatGPer100g: fatGPer100g.present ? fatGPer100g.value : this.fatGPer100g,
    carbsGPer100g: carbsGPer100g.present
        ? carbsGPer100g.value
        : this.carbsGPer100g,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  NutritionRecipe copyWithCompanion(NutritionRecipesCompanion data) {
    return NutritionRecipe(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      ingredientsPayload: data.ingredientsPayload.present
          ? data.ingredientsPayload.value
          : this.ingredientsPayload,
      yieldGrams: data.yieldGrams.present
          ? data.yieldGrams.value
          : this.yieldGrams,
      yieldPortions: data.yieldPortions.present
          ? data.yieldPortions.value
          : this.yieldPortions,
      energyKcalPer100g: data.energyKcalPer100g.present
          ? data.energyKcalPer100g.value
          : this.energyKcalPer100g,
      proteinGPer100g: data.proteinGPer100g.present
          ? data.proteinGPer100g.value
          : this.proteinGPer100g,
      fatGPer100g: data.fatGPer100g.present
          ? data.fatGPer100g.value
          : this.fatGPer100g,
      carbsGPer100g: data.carbsGPer100g.present
          ? data.carbsGPer100g.value
          : this.carbsGPer100g,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NutritionRecipe(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('ingredientsPayload: $ingredientsPayload, ')
          ..write('yieldGrams: $yieldGrams, ')
          ..write('yieldPortions: $yieldPortions, ')
          ..write('energyKcalPer100g: $energyKcalPer100g, ')
          ..write('proteinGPer100g: $proteinGPer100g, ')
          ..write('fatGPer100g: $fatGPer100g, ')
          ..write('carbsGPer100g: $carbsGPer100g, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    ingredientsPayload,
    yieldGrams,
    yieldPortions,
    energyKcalPer100g,
    proteinGPer100g,
    fatGPer100g,
    carbsGPer100g,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NutritionRecipe &&
          other.id == this.id &&
          other.title == this.title &&
          other.ingredientsPayload == this.ingredientsPayload &&
          other.yieldGrams == this.yieldGrams &&
          other.yieldPortions == this.yieldPortions &&
          other.energyKcalPer100g == this.energyKcalPer100g &&
          other.proteinGPer100g == this.proteinGPer100g &&
          other.fatGPer100g == this.fatGPer100g &&
          other.carbsGPer100g == this.carbsGPer100g &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class NutritionRecipesCompanion extends UpdateCompanion<NutritionRecipe> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> ingredientsPayload;
  final Value<double?> yieldGrams;
  final Value<int?> yieldPortions;
  final Value<double?> energyKcalPer100g;
  final Value<double?> proteinGPer100g;
  final Value<double?> fatGPer100g;
  final Value<double?> carbsGPer100g;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const NutritionRecipesCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.ingredientsPayload = const Value.absent(),
    this.yieldGrams = const Value.absent(),
    this.yieldPortions = const Value.absent(),
    this.energyKcalPer100g = const Value.absent(),
    this.proteinGPer100g = const Value.absent(),
    this.fatGPer100g = const Value.absent(),
    this.carbsGPer100g = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NutritionRecipesCompanion.insert({
    required String id,
    required String title,
    required String ingredientsPayload,
    this.yieldGrams = const Value.absent(),
    this.yieldPortions = const Value.absent(),
    this.energyKcalPer100g = const Value.absent(),
    this.proteinGPer100g = const Value.absent(),
    this.fatGPer100g = const Value.absent(),
    this.carbsGPer100g = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       ingredientsPayload = Value(ingredientsPayload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<NutritionRecipe> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? ingredientsPayload,
    Expression<double>? yieldGrams,
    Expression<int>? yieldPortions,
    Expression<double>? energyKcalPer100g,
    Expression<double>? proteinGPer100g,
    Expression<double>? fatGPer100g,
    Expression<double>? carbsGPer100g,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (ingredientsPayload != null) 'ingredients_payload': ingredientsPayload,
      if (yieldGrams != null) 'yield_grams': yieldGrams,
      if (yieldPortions != null) 'yield_portions': yieldPortions,
      if (energyKcalPer100g != null) 'energy_kcal_per_100g': energyKcalPer100g,
      if (proteinGPer100g != null) 'protein_g_per_100g': proteinGPer100g,
      if (fatGPer100g != null) 'fat_g_per_100g': fatGPer100g,
      if (carbsGPer100g != null) 'carbs_g_per_100g': carbsGPer100g,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NutritionRecipesCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? ingredientsPayload,
    Value<double?>? yieldGrams,
    Value<int?>? yieldPortions,
    Value<double?>? energyKcalPer100g,
    Value<double?>? proteinGPer100g,
    Value<double?>? fatGPer100g,
    Value<double?>? carbsGPer100g,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return NutritionRecipesCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      ingredientsPayload: ingredientsPayload ?? this.ingredientsPayload,
      yieldGrams: yieldGrams ?? this.yieldGrams,
      yieldPortions: yieldPortions ?? this.yieldPortions,
      energyKcalPer100g: energyKcalPer100g ?? this.energyKcalPer100g,
      proteinGPer100g: proteinGPer100g ?? this.proteinGPer100g,
      fatGPer100g: fatGPer100g ?? this.fatGPer100g,
      carbsGPer100g: carbsGPer100g ?? this.carbsGPer100g,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (ingredientsPayload.present) {
      map['ingredients_payload'] = Variable<String>(ingredientsPayload.value);
    }
    if (yieldGrams.present) {
      map['yield_grams'] = Variable<double>(yieldGrams.value);
    }
    if (yieldPortions.present) {
      map['yield_portions'] = Variable<int>(yieldPortions.value);
    }
    if (energyKcalPer100g.present) {
      map['energy_kcal_per_100g'] = Variable<double>(energyKcalPer100g.value);
    }
    if (proteinGPer100g.present) {
      map['protein_g_per_100g'] = Variable<double>(proteinGPer100g.value);
    }
    if (fatGPer100g.present) {
      map['fat_g_per_100g'] = Variable<double>(fatGPer100g.value);
    }
    if (carbsGPer100g.present) {
      map['carbs_g_per_100g'] = Variable<double>(carbsGPer100g.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NutritionRecipesCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('ingredientsPayload: $ingredientsPayload, ')
          ..write('yieldGrams: $yieldGrams, ')
          ..write('yieldPortions: $yieldPortions, ')
          ..write('energyKcalPer100g: $energyKcalPer100g, ')
          ..write('proteinGPer100g: $proteinGPer100g, ')
          ..write('fatGPer100g: $fatGPer100g, ')
          ..write('carbsGPer100g: $carbsGPer100g, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class NutritionProductPhotos extends Table
    with TableInfo<NutritionProductPhotos, NutritionProductPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  NutritionProductPhotos(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(bytes) <= 2097152)',
  );
  @override
  List<GeneratedColumn> get $columns => [productId, bytes];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'nutrition_product_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<NutritionProductPhoto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {productId};
  @override
  NutritionProductPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NutritionProductPhoto(
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}bytes'],
      )!,
    );
  }

  @override
  NutritionProductPhotos createAlias(String alias) {
    return NutritionProductPhotos(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(product_id)REFERENCES nutrition_products(id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class NutritionProductPhoto extends DataClass
    implements Insertable<NutritionProductPhoto> {
  final String productId;
  final Uint8List bytes;
  const NutritionProductPhoto({required this.productId, required this.bytes});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['product_id'] = Variable<String>(productId);
    map['bytes'] = Variable<Uint8List>(bytes);
    return map;
  }

  NutritionProductPhotosCompanion toCompanion(bool nullToAbsent) {
    return NutritionProductPhotosCompanion(
      productId: Value(productId),
      bytes: Value(bytes),
    );
  }

  factory NutritionProductPhoto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NutritionProductPhoto(
      productId: serializer.fromJson<String>(json['product_id']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'product_id': serializer.toJson<String>(productId),
      'bytes': serializer.toJson<Uint8List>(bytes),
    };
  }

  NutritionProductPhoto copyWith({String? productId, Uint8List? bytes}) =>
      NutritionProductPhoto(
        productId: productId ?? this.productId,
        bytes: bytes ?? this.bytes,
      );
  NutritionProductPhoto copyWithCompanion(
    NutritionProductPhotosCompanion data,
  ) {
    return NutritionProductPhoto(
      productId: data.productId.present ? data.productId.value : this.productId,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NutritionProductPhoto(')
          ..write('productId: $productId, ')
          ..write('bytes: $bytes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(productId, $driftBlobEquality.hash(bytes));
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NutritionProductPhoto &&
          other.productId == this.productId &&
          $driftBlobEquality.equals(other.bytes, this.bytes));
}

class NutritionProductPhotosCompanion
    extends UpdateCompanion<NutritionProductPhoto> {
  final Value<String> productId;
  final Value<Uint8List> bytes;
  final Value<int> rowid;
  const NutritionProductPhotosCompanion({
    this.productId = const Value.absent(),
    this.bytes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  NutritionProductPhotosCompanion.insert({
    required String productId,
    required Uint8List bytes,
    this.rowid = const Value.absent(),
  }) : productId = Value(productId),
       bytes = Value(bytes);
  static Insertable<NutritionProductPhoto> custom({
    Expression<String>? productId,
    Expression<Uint8List>? bytes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (productId != null) 'product_id': productId,
      if (bytes != null) 'bytes': bytes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  NutritionProductPhotosCompanion copyWith({
    Value<String>? productId,
    Value<Uint8List>? bytes,
    Value<int>? rowid,
  }) {
    return NutritionProductPhotosCompanion(
      productId: productId ?? this.productId,
      bytes: bytes ?? this.bytes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NutritionProductPhotosCompanion(')
          ..write('productId: $productId, ')
          ..write('bytes: $bytes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalProfiles extends Table with TableInfo<LocalProfiles, LocalProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalProfiles(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, displayName, createdAt, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  LocalProfiles createAlias(String alias) {
    return LocalProfiles(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'CHECK(display_name IS NULL OR length(trim(display_name)) > 0)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class LocalProfile extends DataClass implements Insertable<LocalProfile> {
  final String id;
  final String? displayName;
  final String createdAt;
  final String updatedAt;
  const LocalProfile({
    required this.id,
    this.displayName,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  LocalProfilesCompanion toCompanion(bool nullToAbsent) {
    return LocalProfilesCompanion(
      id: Value(id),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProfile(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String?>(json['display_name']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'display_name': serializer.toJson<String?>(displayName),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  LocalProfile copyWith({
    String? id,
    Value<String?> displayName = const Value.absent(),
    String? createdAt,
    String? updatedAt,
  }) => LocalProfile(
    id: id ?? this.id,
    displayName: displayName.present ? displayName.value : this.displayName,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalProfile copyWithCompanion(LocalProfilesCompanion data) {
    return LocalProfile(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProfile(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, displayName, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProfile &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class LocalProfilesCompanion extends UpdateCompanion<LocalProfile> {
  final Value<String> id;
  final Value<String?> displayName;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const LocalProfilesCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalProfilesCompanion.insert({
    required String id,
    this.displayName = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<LocalProfile> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalProfilesCompanion copyWith({
    Value<String>? id,
    Value<String?>? displayName,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return LocalProfilesCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProfilesCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class DiaryPreferences extends Table
    with TableInfo<DiaryPreferences, DiaryPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  DiaryPreferences(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _foodEnabledMeta = const VerificationMeta(
    'foodEnabled',
  );
  late final GeneratedColumn<int> foodEnabled = GeneratedColumn<int>(
    'food_enabled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1 CHECK (food_enabled IN (0, 1))',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _waterEnabledMeta = const VerificationMeta(
    'waterEnabled',
  );
  late final GeneratedColumn<int> waterEnabled = GeneratedColumn<int>(
    'water_enabled',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1 CHECK (water_enabled IN (0, 1))',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _quickWaterMlMeta = const VerificationMeta(
    'quickWaterMl',
  );
  late final GeneratedColumn<int> quickWaterMl = GeneratedColumn<int>(
    'quick_water_ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 250 CHECK (quick_water_ml > 0)',
    defaultValue: const CustomExpression('250'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    foodEnabled,
    waterEnabled,
    quickWaterMl,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'diary_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<DiaryPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('food_enabled')) {
      context.handle(
        _foodEnabledMeta,
        foodEnabled.isAcceptableOrUnknown(
          data['food_enabled']!,
          _foodEnabledMeta,
        ),
      );
    }
    if (data.containsKey('water_enabled')) {
      context.handle(
        _waterEnabledMeta,
        waterEnabled.isAcceptableOrUnknown(
          data['water_enabled']!,
          _waterEnabledMeta,
        ),
      );
    }
    if (data.containsKey('quick_water_ml')) {
      context.handle(
        _quickWaterMlMeta,
        quickWaterMl.isAcceptableOrUnknown(
          data['quick_water_ml']!,
          _quickWaterMlMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DiaryPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DiaryPreference(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      foodEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}food_enabled'],
      )!,
      waterEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}water_enabled'],
      )!,
      quickWaterMl: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}quick_water_ml'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  DiaryPreferences createAlias(String alias) {
    return DiaryPreferences(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class DiaryPreference extends DataClass implements Insertable<DiaryPreference> {
  final String id;
  final int foodEnabled;
  final int waterEnabled;
  final int quickWaterMl;
  final String createdAt;
  final String updatedAt;
  const DiaryPreference({
    required this.id,
    required this.foodEnabled,
    required this.waterEnabled,
    required this.quickWaterMl,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['food_enabled'] = Variable<int>(foodEnabled);
    map['water_enabled'] = Variable<int>(waterEnabled);
    map['quick_water_ml'] = Variable<int>(quickWaterMl);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  DiaryPreferencesCompanion toCompanion(bool nullToAbsent) {
    return DiaryPreferencesCompanion(
      id: Value(id),
      foodEnabled: Value(foodEnabled),
      waterEnabled: Value(waterEnabled),
      quickWaterMl: Value(quickWaterMl),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory DiaryPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DiaryPreference(
      id: serializer.fromJson<String>(json['id']),
      foodEnabled: serializer.fromJson<int>(json['food_enabled']),
      waterEnabled: serializer.fromJson<int>(json['water_enabled']),
      quickWaterMl: serializer.fromJson<int>(json['quick_water_ml']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'food_enabled': serializer.toJson<int>(foodEnabled),
      'water_enabled': serializer.toJson<int>(waterEnabled),
      'quick_water_ml': serializer.toJson<int>(quickWaterMl),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  DiaryPreference copyWith({
    String? id,
    int? foodEnabled,
    int? waterEnabled,
    int? quickWaterMl,
    String? createdAt,
    String? updatedAt,
  }) => DiaryPreference(
    id: id ?? this.id,
    foodEnabled: foodEnabled ?? this.foodEnabled,
    waterEnabled: waterEnabled ?? this.waterEnabled,
    quickWaterMl: quickWaterMl ?? this.quickWaterMl,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DiaryPreference copyWithCompanion(DiaryPreferencesCompanion data) {
    return DiaryPreference(
      id: data.id.present ? data.id.value : this.id,
      foodEnabled: data.foodEnabled.present
          ? data.foodEnabled.value
          : this.foodEnabled,
      waterEnabled: data.waterEnabled.present
          ? data.waterEnabled.value
          : this.waterEnabled,
      quickWaterMl: data.quickWaterMl.present
          ? data.quickWaterMl.value
          : this.quickWaterMl,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DiaryPreference(')
          ..write('id: $id, ')
          ..write('foodEnabled: $foodEnabled, ')
          ..write('waterEnabled: $waterEnabled, ')
          ..write('quickWaterMl: $quickWaterMl, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    foodEnabled,
    waterEnabled,
    quickWaterMl,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DiaryPreference &&
          other.id == this.id &&
          other.foodEnabled == this.foodEnabled &&
          other.waterEnabled == this.waterEnabled &&
          other.quickWaterMl == this.quickWaterMl &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class DiaryPreferencesCompanion extends UpdateCompanion<DiaryPreference> {
  final Value<String> id;
  final Value<int> foodEnabled;
  final Value<int> waterEnabled;
  final Value<int> quickWaterMl;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const DiaryPreferencesCompanion({
    this.id = const Value.absent(),
    this.foodEnabled = const Value.absent(),
    this.waterEnabled = const Value.absent(),
    this.quickWaterMl = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DiaryPreferencesCompanion.insert({
    required String id,
    this.foodEnabled = const Value.absent(),
    this.waterEnabled = const Value.absent(),
    this.quickWaterMl = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DiaryPreference> custom({
    Expression<String>? id,
    Expression<int>? foodEnabled,
    Expression<int>? waterEnabled,
    Expression<int>? quickWaterMl,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (foodEnabled != null) 'food_enabled': foodEnabled,
      if (waterEnabled != null) 'water_enabled': waterEnabled,
      if (quickWaterMl != null) 'quick_water_ml': quickWaterMl,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DiaryPreferencesCompanion copyWith({
    Value<String>? id,
    Value<int>? foodEnabled,
    Value<int>? waterEnabled,
    Value<int>? quickWaterMl,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return DiaryPreferencesCompanion(
      id: id ?? this.id,
      foodEnabled: foodEnabled ?? this.foodEnabled,
      waterEnabled: waterEnabled ?? this.waterEnabled,
      quickWaterMl: quickWaterMl ?? this.quickWaterMl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (foodEnabled.present) {
      map['food_enabled'] = Variable<int>(foodEnabled.value);
    }
    if (waterEnabled.present) {
      map['water_enabled'] = Variable<int>(waterEnabled.value);
    }
    if (quickWaterMl.present) {
      map['quick_water_ml'] = Variable<int>(quickWaterMl.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DiaryPreferencesCompanion(')
          ..write('id: $id, ')
          ..write('foodEnabled: $foodEnabled, ')
          ..write('waterEnabled: $waterEnabled, ')
          ..write('quickWaterMl: $quickWaterMl, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutPrograms extends Table
    with TableInfo<WorkoutPrograms, WorkoutProgram> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutPrograms(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_programs';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutProgram> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutProgram map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutProgram(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  WorkoutPrograms createAlias(String alias) {
    return WorkoutPrograms(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutProgram extends DataClass implements Insertable<WorkoutProgram> {
  final String id;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const WorkoutProgram({
    required this.id,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  WorkoutProgramsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutProgramsCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory WorkoutProgram.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutProgram(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  WorkoutProgram copyWith({
    String? id,
    String? payload,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => WorkoutProgram(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  WorkoutProgram copyWithCompanion(WorkoutProgramsCompanion data) {
    return WorkoutProgram(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutProgram(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, payload, createdAt, updatedAt, localRevision, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutProgram &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class WorkoutProgramsCompanion extends UpdateCompanion<WorkoutProgram> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const WorkoutProgramsCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutProgramsCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WorkoutProgram> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutProgramsCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return WorkoutProgramsCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutProgramsCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutCustomExercises extends Table
    with TableInfo<WorkoutCustomExercises, WorkoutCustomExercise> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutCustomExercises(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_custom_exercises';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutCustomExercise> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutCustomExercise map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutCustomExercise(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  WorkoutCustomExercises createAlias(String alias) {
    return WorkoutCustomExercises(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutCustomExercise extends DataClass
    implements Insertable<WorkoutCustomExercise> {
  final String id;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const WorkoutCustomExercise({
    required this.id,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  WorkoutCustomExercisesCompanion toCompanion(bool nullToAbsent) {
    return WorkoutCustomExercisesCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory WorkoutCustomExercise.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutCustomExercise(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  WorkoutCustomExercise copyWith({
    String? id,
    String? payload,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => WorkoutCustomExercise(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  WorkoutCustomExercise copyWithCompanion(
    WorkoutCustomExercisesCompanion data,
  ) {
    return WorkoutCustomExercise(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutCustomExercise(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, payload, createdAt, updatedAt, localRevision, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutCustomExercise &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class WorkoutCustomExercisesCompanion
    extends UpdateCompanion<WorkoutCustomExercise> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const WorkoutCustomExercisesCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutCustomExercisesCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WorkoutCustomExercise> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutCustomExercisesCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return WorkoutCustomExercisesCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutCustomExercisesCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutOccurrences extends Table
    with TableInfo<WorkoutOccurrences, WorkoutOccurrence> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutOccurrences(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_occurrences';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutOccurrence> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutOccurrence map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutOccurrence(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  WorkoutOccurrences createAlias(String alias) {
    return WorkoutOccurrences(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutOccurrence extends DataClass
    implements Insertable<WorkoutOccurrence> {
  final String id;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const WorkoutOccurrence({
    required this.id,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  WorkoutOccurrencesCompanion toCompanion(bool nullToAbsent) {
    return WorkoutOccurrencesCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory WorkoutOccurrence.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutOccurrence(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  WorkoutOccurrence copyWith({
    String? id,
    String? payload,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => WorkoutOccurrence(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  WorkoutOccurrence copyWithCompanion(WorkoutOccurrencesCompanion data) {
    return WorkoutOccurrence(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutOccurrence(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, payload, createdAt, updatedAt, localRevision, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutOccurrence &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class WorkoutOccurrencesCompanion extends UpdateCompanion<WorkoutOccurrence> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const WorkoutOccurrencesCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutOccurrencesCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WorkoutOccurrence> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutOccurrencesCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return WorkoutOccurrencesCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutOccurrencesCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutSessions extends Table
    with TableInfo<WorkoutSessions, WorkoutSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutSessions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  WorkoutSessions createAlias(String alias) {
    return WorkoutSessions(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutSession extends DataClass implements Insertable<WorkoutSession> {
  final String id;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const WorkoutSession({
    required this.id,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  WorkoutSessionsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutSessionsCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory WorkoutSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutSession(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  WorkoutSession copyWith({
    String? id,
    String? payload,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => WorkoutSession(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  WorkoutSession copyWithCompanion(WorkoutSessionsCompanion data) {
    return WorkoutSession(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSession(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, payload, createdAt, updatedAt, localRevision, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutSession &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class WorkoutSessionsCompanion extends UpdateCompanion<WorkoutSession> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const WorkoutSessionsCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutSessionsCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WorkoutSession> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return WorkoutSessionsCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSessionsCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutSelection extends Table
    with TableInfo<WorkoutSelection, WorkoutSelectionData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutSelection(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_selection';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutSelectionData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutSelectionData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutSelectionData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  WorkoutSelection createAlias(String alias) {
    return WorkoutSelection(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutSelectionData extends DataClass
    implements Insertable<WorkoutSelectionData> {
  final String id;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const WorkoutSelectionData({
    required this.id,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  WorkoutSelectionCompanion toCompanion(bool nullToAbsent) {
    return WorkoutSelectionCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory WorkoutSelectionData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutSelectionData(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  WorkoutSelectionData copyWith({
    String? id,
    String? payload,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => WorkoutSelectionData(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  WorkoutSelectionData copyWithCompanion(WorkoutSelectionCompanion data) {
    return WorkoutSelectionData(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSelectionData(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, payload, createdAt, updatedAt, localRevision, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutSelectionData &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class WorkoutSelectionCompanion extends UpdateCompanion<WorkoutSelectionData> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const WorkoutSelectionCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutSelectionCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WorkoutSelectionData> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutSelectionCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return WorkoutSelectionCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSelectionCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutFavorites extends Table
    with TableInfo<WorkoutFavorites, WorkoutFavorite> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutFavorites(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_favorites';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutFavorite> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutFavorite map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutFavorite(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  WorkoutFavorites createAlias(String alias) {
    return WorkoutFavorites(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutFavorite extends DataClass implements Insertable<WorkoutFavorite> {
  final String id;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const WorkoutFavorite({
    required this.id,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  WorkoutFavoritesCompanion toCompanion(bool nullToAbsent) {
    return WorkoutFavoritesCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory WorkoutFavorite.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutFavorite(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  WorkoutFavorite copyWith({
    String? id,
    String? payload,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => WorkoutFavorite(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  WorkoutFavorite copyWithCompanion(WorkoutFavoritesCompanion data) {
    return WorkoutFavorite(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutFavorite(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, payload, createdAt, updatedAt, localRevision, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutFavorite &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class WorkoutFavoritesCompanion extends UpdateCompanion<WorkoutFavorite> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const WorkoutFavoritesCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutFavoritesCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WorkoutFavorite> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutFavoritesCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return WorkoutFavoritesCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutFavoritesCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutSets extends Table with TableInfo<WorkoutSets, WorkoutSet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutSets(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta(
    'exerciseId',
  );
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (position >= 0)',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localRevisionMeta = const VerificationMeta(
    'localRevision',
  );
  late final GeneratedColumn<int> localRevision = GeneratedColumn<int>(
    'local_revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    exerciseId,
    position,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_sets';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutSet> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('exercise_id')) {
      context.handle(
        _exerciseIdMeta,
        exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_exerciseIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('local_revision')) {
      context.handle(
        _localRevisionMeta,
        localRevision.isAcceptableOrUnknown(
          data['local_revision']!,
          _localRevisionMeta,
        ),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutSet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutSet(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      exerciseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      localRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_revision'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  WorkoutSets createAlias(String alias) {
    return WorkoutSets(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'FOREIGN KEY(session_id)REFERENCES workout_sessions(id)ON DELETE CASCADE',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class WorkoutSet extends DataClass implements Insertable<WorkoutSet> {
  final String id;
  final String sessionId;
  final String exerciseId;
  final int position;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final int localRevision;
  final String? deletedAt;
  const WorkoutSet({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.position,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.localRevision,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['exercise_id'] = Variable<String>(exerciseId);
    map['position'] = Variable<int>(position);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    map['local_revision'] = Variable<int>(localRevision);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  WorkoutSetsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutSetsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      exerciseId: Value(exerciseId),
      position: Value(position),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      localRevision: Value(localRevision),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory WorkoutSet.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutSet(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['session_id']),
      exerciseId: serializer.fromJson<String>(json['exercise_id']),
      position: serializer.fromJson<int>(json['position']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      localRevision: serializer.fromJson<int>(json['local_revision']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'session_id': serializer.toJson<String>(sessionId),
      'exercise_id': serializer.toJson<String>(exerciseId),
      'position': serializer.toJson<int>(position),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'local_revision': serializer.toJson<int>(localRevision),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  WorkoutSet copyWith({
    String? id,
    String? sessionId,
    String? exerciseId,
    int? position,
    String? payload,
    String? createdAt,
    String? updatedAt,
    int? localRevision,
    Value<String?> deletedAt = const Value.absent(),
  }) => WorkoutSet(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    exerciseId: exerciseId ?? this.exerciseId,
    position: position ?? this.position,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  WorkoutSet copyWithCompanion(WorkoutSetsCompanion data) {
    return WorkoutSet(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      exerciseId: data.exerciseId.present
          ? data.exerciseId.value
          : this.exerciseId,
      position: data.position.present ? data.position.value : this.position,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      localRevision: data.localRevision.present
          ? data.localRevision.value
          : this.localRevision,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSet(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('position: $position, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    exerciseId,
    position,
    payload,
    createdAt,
    updatedAt,
    localRevision,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutSet &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.exerciseId == this.exerciseId &&
          other.position == this.position &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.localRevision == this.localRevision &&
          other.deletedAt == this.deletedAt);
}

class WorkoutSetsCompanion extends UpdateCompanion<WorkoutSet> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> exerciseId;
  final Value<int> position;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> localRevision;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const WorkoutSetsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.position = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutSetsCompanion.insert({
    required String id,
    required String sessionId,
    required String exerciseId,
    required int position,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.localRevision = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       exerciseId = Value(exerciseId),
       position = Value(position),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<WorkoutSet> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? exerciseId,
    Expression<int>? position,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? localRevision,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (position != null) 'position': position,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (localRevision != null) 'local_revision': localRevision,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutSetsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? exerciseId,
    Value<int>? position,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? localRevision,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return WorkoutSetsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      exerciseId: exerciseId ?? this.exerciseId,
      position: position ?? this.position,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      localRevision: localRevision ?? this.localRevision,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (localRevision.present) {
      map['local_revision'] = Variable<int>(localRevision.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSetsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('position: $position, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('localRevision: $localRevision, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutDeviceState extends Table
    with TableInfo<WorkoutDeviceState, WorkoutDeviceStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutDeviceState(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL PRIMARY KEY REFERENCES workout_sessions(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_device_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutDeviceStateData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  WorkoutDeviceStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutDeviceStateData(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  WorkoutDeviceState createAlias(String alias) {
    return WorkoutDeviceState(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutDeviceStateData extends DataClass
    implements Insertable<WorkoutDeviceStateData> {
  final String sessionId;
  final String payload;
  const WorkoutDeviceStateData({
    required this.sessionId,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  WorkoutDeviceStateCompanion toCompanion(bool nullToAbsent) {
    return WorkoutDeviceStateCompanion(
      sessionId: Value(sessionId),
      payload: Value(payload),
    );
  }

  factory WorkoutDeviceStateData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutDeviceStateData(
      sessionId: serializer.fromJson<String>(json['session_id']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'session_id': serializer.toJson<String>(sessionId),
      'payload': serializer.toJson<String>(payload),
    };
  }

  WorkoutDeviceStateData copyWith({String? sessionId, String? payload}) =>
      WorkoutDeviceStateData(
        sessionId: sessionId ?? this.sessionId,
        payload: payload ?? this.payload,
      );
  WorkoutDeviceStateData copyWithCompanion(WorkoutDeviceStateCompanion data) {
    return WorkoutDeviceStateData(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutDeviceStateData(')
          ..write('sessionId: $sessionId, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutDeviceStateData &&
          other.sessionId == this.sessionId &&
          other.payload == this.payload);
}

class WorkoutDeviceStateCompanion
    extends UpdateCompanion<WorkoutDeviceStateData> {
  final Value<String> sessionId;
  final Value<String> payload;
  final Value<int> rowid;
  const WorkoutDeviceStateCompanion({
    this.sessionId = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutDeviceStateCompanion.insert({
    required String sessionId,
    required String payload,
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       payload = Value(payload);
  static Insertable<WorkoutDeviceStateData> custom({
    Expression<String>? sessionId,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutDeviceStateCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return WorkoutDeviceStateCompanion(
      sessionId: sessionId ?? this.sessionId,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutDeviceStateCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutSetup extends Table
    with TableInfo<WorkoutSetup, WorkoutSetupData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutSetup(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_setup';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutSetupData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutSetupData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutSetupData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  WorkoutSetup createAlias(String alias) {
    return WorkoutSetup(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutSetupData extends DataClass
    implements Insertable<WorkoutSetupData> {
  final String id;
  final String payload;
  const WorkoutSetupData({required this.id, required this.payload});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  WorkoutSetupCompanion toCompanion(bool nullToAbsent) {
    return WorkoutSetupCompanion(id: Value(id), payload: Value(payload));
  }

  factory WorkoutSetupData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutSetupData(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
    };
  }

  WorkoutSetupData copyWith({String? id, String? payload}) =>
      WorkoutSetupData(id: id ?? this.id, payload: payload ?? this.payload);
  WorkoutSetupData copyWithCompanion(WorkoutSetupCompanion data) {
    return WorkoutSetupData(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSetupData(')
          ..write('id: $id, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutSetupData &&
          other.id == this.id &&
          other.payload == this.payload);
}

class WorkoutSetupCompanion extends UpdateCompanion<WorkoutSetupData> {
  final Value<String> id;
  final Value<String> payload;
  final Value<int> rowid;
  const WorkoutSetupCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutSetupCompanion.insert({
    required String id,
    required String payload,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload);
  static Insertable<WorkoutSetupData> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutSetupCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return WorkoutSetupCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSetupCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class WorkoutRestPreferences extends Table
    with TableInfo<WorkoutRestPreferences, WorkoutRestPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  WorkoutRestPreferences(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_rest_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutRestPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutRestPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutRestPreference(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  WorkoutRestPreferences createAlias(String alias) {
    return WorkoutRestPreferences(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class WorkoutRestPreference extends DataClass
    implements Insertable<WorkoutRestPreference> {
  final String id;
  final String payload;
  const WorkoutRestPreference({required this.id, required this.payload});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  WorkoutRestPreferencesCompanion toCompanion(bool nullToAbsent) {
    return WorkoutRestPreferencesCompanion(
      id: Value(id),
      payload: Value(payload),
    );
  }

  factory WorkoutRestPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutRestPreference(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
    };
  }

  WorkoutRestPreference copyWith({String? id, String? payload}) =>
      WorkoutRestPreference(
        id: id ?? this.id,
        payload: payload ?? this.payload,
      );
  WorkoutRestPreference copyWithCompanion(
    WorkoutRestPreferencesCompanion data,
  ) {
    return WorkoutRestPreference(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutRestPreference(')
          ..write('id: $id, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutRestPreference &&
          other.id == this.id &&
          other.payload == this.payload);
}

class WorkoutRestPreferencesCompanion
    extends UpdateCompanion<WorkoutRestPreference> {
  final Value<String> id;
  final Value<String> payload;
  final Value<int> rowid;
  const WorkoutRestPreferencesCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorkoutRestPreferencesCompanion.insert({
    required String id,
    required String payload,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload);
  static Insertable<WorkoutRestPreference> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorkoutRestPreferencesCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return WorkoutRestPreferencesCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutRestPreferencesCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ProgressEntries extends Table
    with TableInfo<ProgressEntries, ProgressEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ProgressEntries(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  late final GeneratedColumn<String> deletedAt = GeneratedColumn<String>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    payload,
    createdAt,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'progress_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProgressEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProgressEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProgressEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  ProgressEntries createAlias(String alias) {
    return ProgressEntries(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class ProgressEntry extends DataClass implements Insertable<ProgressEntry> {
  final String id;
  final String payload;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  const ProgressEntry({
    required this.id,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<String>(deletedAt);
    }
    return map;
  }

  ProgressEntriesCompanion toCompanion(bool nullToAbsent) {
    return ProgressEntriesCompanion(
      id: Value(id),
      payload: Value(payload),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory ProgressEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProgressEntry(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
      deletedAt: serializer.fromJson<String?>(json['deleted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
      'deleted_at': serializer.toJson<String?>(deletedAt),
    };
  }

  ProgressEntry copyWith({
    String? id,
    String? payload,
    String? createdAt,
    String? updatedAt,
    Value<String?> deletedAt = const Value.absent(),
  }) => ProgressEntry(
    id: id ?? this.id,
    payload: payload ?? this.payload,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  ProgressEntry copyWithCompanion(ProgressEntriesCompanion data) {
    return ProgressEntry(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProgressEntry(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payload, createdAt, updatedAt, deletedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProgressEntry &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class ProgressEntriesCompanion extends UpdateCompanion<ProgressEntry> {
  final Value<String> id;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<String?> deletedAt;
  final Value<int> rowid;
  const ProgressEntriesCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProgressEntriesCompanion.insert({
    required String id,
    required String payload,
    required String createdAt,
    required String updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ProgressEntry> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<String>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProgressEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<String?>? deletedAt,
    Value<int>? rowid,
  }) {
    return ProgressEntriesCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<String>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProgressEntriesCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class AssistantOperations extends Table
    with TableInfo<AssistantOperations, AssistantOperation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AssistantOperations(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _toolMeta = const VerificationMeta('tool');
  late final GeneratedColumn<String> tool = GeneratedColumn<String>(
    'tool',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _requestJsonMeta = const VerificationMeta(
    'requestJson',
  );
  late final GeneratedColumn<String> requestJson = GeneratedColumn<String>(
    'request_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _resultJsonMeta = const VerificationMeta(
    'resultJson',
  );
  late final GeneratedColumn<String> resultJson = GeneratedColumn<String>(
    'result_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (state IN (\'completed\', \'pending\', \'confirmed\', \'cancelled\'))',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    tool,
    requestJson,
    resultJson,
    state,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assistant_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<AssistantOperation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('tool')) {
      context.handle(
        _toolMeta,
        tool.isAcceptableOrUnknown(data['tool']!, _toolMeta),
      );
    } else if (isInserting) {
      context.missing(_toolMeta);
    }
    if (data.containsKey('request_json')) {
      context.handle(
        _requestJsonMeta,
        requestJson.isAcceptableOrUnknown(
          data['request_json']!,
          _requestJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestJsonMeta);
    }
    if (data.containsKey('result_json')) {
      context.handle(
        _resultJsonMeta,
        resultJson.isAcceptableOrUnknown(data['result_json']!, _resultJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_resultJsonMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AssistantOperation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssistantOperation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      tool: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tool'],
      )!,
      requestJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}request_json'],
      )!,
      resultJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result_json'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  AssistantOperations createAlias(String alias) {
    return AssistantOperations(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AssistantOperation extends DataClass
    implements Insertable<AssistantOperation> {
  final String id;
  final String accountId;
  final String tool;
  final String requestJson;
  final String resultJson;
  final String state;
  final String createdAt;
  const AssistantOperation({
    required this.id,
    required this.accountId,
    required this.tool,
    required this.requestJson,
    required this.resultJson,
    required this.state,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['tool'] = Variable<String>(tool);
    map['request_json'] = Variable<String>(requestJson);
    map['result_json'] = Variable<String>(resultJson);
    map['state'] = Variable<String>(state);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  AssistantOperationsCompanion toCompanion(bool nullToAbsent) {
    return AssistantOperationsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      tool: Value(tool),
      requestJson: Value(requestJson),
      resultJson: Value(resultJson),
      state: Value(state),
      createdAt: Value(createdAt),
    );
  }

  factory AssistantOperation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssistantOperation(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['account_id']),
      tool: serializer.fromJson<String>(json['tool']),
      requestJson: serializer.fromJson<String>(json['request_json']),
      resultJson: serializer.fromJson<String>(json['result_json']),
      state: serializer.fromJson<String>(json['state']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'account_id': serializer.toJson<String>(accountId),
      'tool': serializer.toJson<String>(tool),
      'request_json': serializer.toJson<String>(requestJson),
      'result_json': serializer.toJson<String>(resultJson),
      'state': serializer.toJson<String>(state),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  AssistantOperation copyWith({
    String? id,
    String? accountId,
    String? tool,
    String? requestJson,
    String? resultJson,
    String? state,
    String? createdAt,
  }) => AssistantOperation(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    tool: tool ?? this.tool,
    requestJson: requestJson ?? this.requestJson,
    resultJson: resultJson ?? this.resultJson,
    state: state ?? this.state,
    createdAt: createdAt ?? this.createdAt,
  );
  AssistantOperation copyWithCompanion(AssistantOperationsCompanion data) {
    return AssistantOperation(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      tool: data.tool.present ? data.tool.value : this.tool,
      requestJson: data.requestJson.present
          ? data.requestJson.value
          : this.requestJson,
      resultJson: data.resultJson.present
          ? data.resultJson.value
          : this.resultJson,
      state: data.state.present ? data.state.value : this.state,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssistantOperation(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('tool: $tool, ')
          ..write('requestJson: $requestJson, ')
          ..write('resultJson: $resultJson, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    tool,
    requestJson,
    resultJson,
    state,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssistantOperation &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.tool == this.tool &&
          other.requestJson == this.requestJson &&
          other.resultJson == this.resultJson &&
          other.state == this.state &&
          other.createdAt == this.createdAt);
}

class AssistantOperationsCompanion extends UpdateCompanion<AssistantOperation> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> tool;
  final Value<String> requestJson;
  final Value<String> resultJson;
  final Value<String> state;
  final Value<String> createdAt;
  final Value<int> rowid;
  const AssistantOperationsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.tool = const Value.absent(),
    this.requestJson = const Value.absent(),
    this.resultJson = const Value.absent(),
    this.state = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssistantOperationsCompanion.insert({
    required String id,
    required String accountId,
    required String tool,
    required String requestJson,
    required String resultJson,
    required String state,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       tool = Value(tool),
       requestJson = Value(requestJson),
       resultJson = Value(resultJson),
       state = Value(state),
       createdAt = Value(createdAt);
  static Insertable<AssistantOperation> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? tool,
    Expression<String>? requestJson,
    Expression<String>? resultJson,
    Expression<String>? state,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (tool != null) 'tool': tool,
      if (requestJson != null) 'request_json': requestJson,
      if (resultJson != null) 'result_json': resultJson,
      if (state != null) 'state': state,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssistantOperationsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? tool,
    Value<String>? requestJson,
    Value<String>? resultJson,
    Value<String>? state,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return AssistantOperationsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      tool: tool ?? this.tool,
      requestJson: requestJson ?? this.requestJson,
      resultJson: resultJson ?? this.resultJson,
      state: state ?? this.state,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (tool.present) {
      map['tool'] = Variable<String>(tool.value);
    }
    if (requestJson.present) {
      map['request_json'] = Variable<String>(requestJson.value);
    }
    if (resultJson.present) {
      map['result_json'] = Variable<String>(resultJson.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssistantOperationsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('tool: $tool, ')
          ..write('requestJson: $requestJson, ')
          ..write('resultJson: $resultJson, ')
          ..write('state: $state, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class AssistantThreads extends Table
    with TableInfo<AssistantThreads, AssistantThread> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AssistantThreads(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _previewMeta = const VerificationMeta(
    'preview',
  );
  late final GeneratedColumn<String> preview = GeneratedColumn<String>(
    'preview',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _messagesJsonMeta = const VerificationMeta(
    'messagesJson',
  );
  late final GeneratedColumn<String> messagesJson = GeneratedColumn<String>(
    'messages_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _itemsJsonMeta = const VerificationMeta(
    'itemsJson',
  );
  late final GeneratedColumn<String> itemsJson = GeneratedColumn<String>(
    'items_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _pendingNotesJsonMeta = const VerificationMeta(
    'pendingNotesJson',
  );
  late final GeneratedColumn<String> pendingNotesJson = GeneratedColumn<String>(
    'pending_notes_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _messageCountMeta = const VerificationMeta(
    'messageCount',
  );
  late final GeneratedColumn<int> messageCount = GeneratedColumn<int>(
    'message_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    accountId,
    title,
    preview,
    messagesJson,
    itemsJson,
    pendingNotesJson,
    messageCount,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assistant_threads';
  @override
  VerificationContext validateIntegrity(
    Insertable<AssistantThread> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('preview')) {
      context.handle(
        _previewMeta,
        preview.isAcceptableOrUnknown(data['preview']!, _previewMeta),
      );
    }
    if (data.containsKey('messages_json')) {
      context.handle(
        _messagesJsonMeta,
        messagesJson.isAcceptableOrUnknown(
          data['messages_json']!,
          _messagesJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_messagesJsonMeta);
    }
    if (data.containsKey('items_json')) {
      context.handle(
        _itemsJsonMeta,
        itemsJson.isAcceptableOrUnknown(data['items_json']!, _itemsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_itemsJsonMeta);
    }
    if (data.containsKey('pending_notes_json')) {
      context.handle(
        _pendingNotesJsonMeta,
        pendingNotesJson.isAcceptableOrUnknown(
          data['pending_notes_json']!,
          _pendingNotesJsonMeta,
        ),
      );
    }
    if (data.containsKey('message_count')) {
      context.handle(
        _messageCountMeta,
        messageCount.isAcceptableOrUnknown(
          data['message_count']!,
          _messageCountMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AssistantThread map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssistantThread(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      preview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preview'],
      )!,
      messagesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}messages_json'],
      )!,
      itemsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}items_json'],
      )!,
      pendingNotesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pending_notes_json'],
      )!,
      messageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}message_count'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  AssistantThreads createAlias(String alias) {
    return AssistantThreads(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AssistantThread extends DataClass implements Insertable<AssistantThread> {
  final String id;
  final String accountId;
  final String title;
  final String preview;
  final String messagesJson;
  final String itemsJson;
  final String pendingNotesJson;
  final int messageCount;
  final String createdAt;
  final String updatedAt;
  const AssistantThread({
    required this.id,
    required this.accountId,
    required this.title,
    required this.preview,
    required this.messagesJson,
    required this.itemsJson,
    required this.pendingNotesJson,
    required this.messageCount,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['account_id'] = Variable<String>(accountId);
    map['title'] = Variable<String>(title);
    map['preview'] = Variable<String>(preview);
    map['messages_json'] = Variable<String>(messagesJson);
    map['items_json'] = Variable<String>(itemsJson);
    map['pending_notes_json'] = Variable<String>(pendingNotesJson);
    map['message_count'] = Variable<int>(messageCount);
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  AssistantThreadsCompanion toCompanion(bool nullToAbsent) {
    return AssistantThreadsCompanion(
      id: Value(id),
      accountId: Value(accountId),
      title: Value(title),
      preview: Value(preview),
      messagesJson: Value(messagesJson),
      itemsJson: Value(itemsJson),
      pendingNotesJson: Value(pendingNotesJson),
      messageCount: Value(messageCount),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory AssistantThread.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssistantThread(
      id: serializer.fromJson<String>(json['id']),
      accountId: serializer.fromJson<String>(json['account_id']),
      title: serializer.fromJson<String>(json['title']),
      preview: serializer.fromJson<String>(json['preview']),
      messagesJson: serializer.fromJson<String>(json['messages_json']),
      itemsJson: serializer.fromJson<String>(json['items_json']),
      pendingNotesJson: serializer.fromJson<String>(json['pending_notes_json']),
      messageCount: serializer.fromJson<int>(json['message_count']),
      createdAt: serializer.fromJson<String>(json['created_at']),
      updatedAt: serializer.fromJson<String>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'account_id': serializer.toJson<String>(accountId),
      'title': serializer.toJson<String>(title),
      'preview': serializer.toJson<String>(preview),
      'messages_json': serializer.toJson<String>(messagesJson),
      'items_json': serializer.toJson<String>(itemsJson),
      'pending_notes_json': serializer.toJson<String>(pendingNotesJson),
      'message_count': serializer.toJson<int>(messageCount),
      'created_at': serializer.toJson<String>(createdAt),
      'updated_at': serializer.toJson<String>(updatedAt),
    };
  }

  AssistantThread copyWith({
    String? id,
    String? accountId,
    String? title,
    String? preview,
    String? messagesJson,
    String? itemsJson,
    String? pendingNotesJson,
    int? messageCount,
    String? createdAt,
    String? updatedAt,
  }) => AssistantThread(
    id: id ?? this.id,
    accountId: accountId ?? this.accountId,
    title: title ?? this.title,
    preview: preview ?? this.preview,
    messagesJson: messagesJson ?? this.messagesJson,
    itemsJson: itemsJson ?? this.itemsJson,
    pendingNotesJson: pendingNotesJson ?? this.pendingNotesJson,
    messageCount: messageCount ?? this.messageCount,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  AssistantThread copyWithCompanion(AssistantThreadsCompanion data) {
    return AssistantThread(
      id: data.id.present ? data.id.value : this.id,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      title: data.title.present ? data.title.value : this.title,
      preview: data.preview.present ? data.preview.value : this.preview,
      messagesJson: data.messagesJson.present
          ? data.messagesJson.value
          : this.messagesJson,
      itemsJson: data.itemsJson.present ? data.itemsJson.value : this.itemsJson,
      pendingNotesJson: data.pendingNotesJson.present
          ? data.pendingNotesJson.value
          : this.pendingNotesJson,
      messageCount: data.messageCount.present
          ? data.messageCount.value
          : this.messageCount,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssistantThread(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('title: $title, ')
          ..write('preview: $preview, ')
          ..write('messagesJson: $messagesJson, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('pendingNotesJson: $pendingNotesJson, ')
          ..write('messageCount: $messageCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    accountId,
    title,
    preview,
    messagesJson,
    itemsJson,
    pendingNotesJson,
    messageCount,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssistantThread &&
          other.id == this.id &&
          other.accountId == this.accountId &&
          other.title == this.title &&
          other.preview == this.preview &&
          other.messagesJson == this.messagesJson &&
          other.itemsJson == this.itemsJson &&
          other.pendingNotesJson == this.pendingNotesJson &&
          other.messageCount == this.messageCount &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class AssistantThreadsCompanion extends UpdateCompanion<AssistantThread> {
  final Value<String> id;
  final Value<String> accountId;
  final Value<String> title;
  final Value<String> preview;
  final Value<String> messagesJson;
  final Value<String> itemsJson;
  final Value<String> pendingNotesJson;
  final Value<int> messageCount;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const AssistantThreadsCompanion({
    this.id = const Value.absent(),
    this.accountId = const Value.absent(),
    this.title = const Value.absent(),
    this.preview = const Value.absent(),
    this.messagesJson = const Value.absent(),
    this.itemsJson = const Value.absent(),
    this.pendingNotesJson = const Value.absent(),
    this.messageCount = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssistantThreadsCompanion.insert({
    required String id,
    required String accountId,
    required String title,
    this.preview = const Value.absent(),
    required String messagesJson,
    required String itemsJson,
    this.pendingNotesJson = const Value.absent(),
    this.messageCount = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       accountId = Value(accountId),
       title = Value(title),
       messagesJson = Value(messagesJson),
       itemsJson = Value(itemsJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<AssistantThread> custom({
    Expression<String>? id,
    Expression<String>? accountId,
    Expression<String>? title,
    Expression<String>? preview,
    Expression<String>? messagesJson,
    Expression<String>? itemsJson,
    Expression<String>? pendingNotesJson,
    Expression<int>? messageCount,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (accountId != null) 'account_id': accountId,
      if (title != null) 'title': title,
      if (preview != null) 'preview': preview,
      if (messagesJson != null) 'messages_json': messagesJson,
      if (itemsJson != null) 'items_json': itemsJson,
      if (pendingNotesJson != null) 'pending_notes_json': pendingNotesJson,
      if (messageCount != null) 'message_count': messageCount,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssistantThreadsCompanion copyWith({
    Value<String>? id,
    Value<String>? accountId,
    Value<String>? title,
    Value<String>? preview,
    Value<String>? messagesJson,
    Value<String>? itemsJson,
    Value<String>? pendingNotesJson,
    Value<int>? messageCount,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return AssistantThreadsCompanion(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      title: title ?? this.title,
      preview: preview ?? this.preview,
      messagesJson: messagesJson ?? this.messagesJson,
      itemsJson: itemsJson ?? this.itemsJson,
      pendingNotesJson: pendingNotesJson ?? this.pendingNotesJson,
      messageCount: messageCount ?? this.messageCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (preview.present) {
      map['preview'] = Variable<String>(preview.value);
    }
    if (messagesJson.present) {
      map['messages_json'] = Variable<String>(messagesJson.value);
    }
    if (itemsJson.present) {
      map['items_json'] = Variable<String>(itemsJson.value);
    }
    if (pendingNotesJson.present) {
      map['pending_notes_json'] = Variable<String>(pendingNotesJson.value);
    }
    if (messageCount.present) {
      map['message_count'] = Variable<int>(messageCount.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssistantThreadsCompanion(')
          ..write('id: $id, ')
          ..write('accountId: $accountId, ')
          ..write('title: $title, ')
          ..write('preview: $preview, ')
          ..write('messagesJson: $messagesJson, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('pendingNotesJson: $pendingNotesJson, ')
          ..write('messageCount: $messageCount, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class AssistantThreadPhotos extends Table
    with TableInfo<AssistantThreadPhotos, AssistantThreadPhoto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AssistantThreadPhotos(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _threadIdMeta = const VerificationMeta(
    'threadId',
  );
  late final GeneratedColumn<String> threadId = GeneratedColumn<String>(
    'thread_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES assistant_threads(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_profiles(id)ON DELETE CASCADE',
  );
  static const VerificationMeta _mimeMeta = const VerificationMeta('mime');
  late final GeneratedColumn<String> mime = GeneratedColumn<String>(
    'mime',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (length(bytes) <= 2097152)',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    threadId,
    accountId,
    mime,
    bytes,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'assistant_thread_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<AssistantThreadPhoto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('thread_id')) {
      context.handle(
        _threadIdMeta,
        threadId.isAcceptableOrUnknown(data['thread_id']!, _threadIdMeta),
      );
    } else if (isInserting) {
      context.missing(_threadIdMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('mime')) {
      context.handle(
        _mimeMeta,
        mime.isAcceptableOrUnknown(data['mime']!, _mimeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AssistantThreadPhoto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AssistantThreadPhoto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      threadId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thread_id'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      mime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}bytes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  AssistantThreadPhotos createAlias(String alias) {
    return AssistantThreadPhotos(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class AssistantThreadPhoto extends DataClass
    implements Insertable<AssistantThreadPhoto> {
  final String id;
  final String threadId;
  final String accountId;
  final String mime;
  final Uint8List bytes;
  final String createdAt;
  const AssistantThreadPhoto({
    required this.id,
    required this.threadId,
    required this.accountId,
    required this.mime,
    required this.bytes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['thread_id'] = Variable<String>(threadId);
    map['account_id'] = Variable<String>(accountId);
    map['mime'] = Variable<String>(mime);
    map['bytes'] = Variable<Uint8List>(bytes);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  AssistantThreadPhotosCompanion toCompanion(bool nullToAbsent) {
    return AssistantThreadPhotosCompanion(
      id: Value(id),
      threadId: Value(threadId),
      accountId: Value(accountId),
      mime: Value(mime),
      bytes: Value(bytes),
      createdAt: Value(createdAt),
    );
  }

  factory AssistantThreadPhoto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AssistantThreadPhoto(
      id: serializer.fromJson<String>(json['id']),
      threadId: serializer.fromJson<String>(json['thread_id']),
      accountId: serializer.fromJson<String>(json['account_id']),
      mime: serializer.fromJson<String>(json['mime']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
      createdAt: serializer.fromJson<String>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'thread_id': serializer.toJson<String>(threadId),
      'account_id': serializer.toJson<String>(accountId),
      'mime': serializer.toJson<String>(mime),
      'bytes': serializer.toJson<Uint8List>(bytes),
      'created_at': serializer.toJson<String>(createdAt),
    };
  }

  AssistantThreadPhoto copyWith({
    String? id,
    String? threadId,
    String? accountId,
    String? mime,
    Uint8List? bytes,
    String? createdAt,
  }) => AssistantThreadPhoto(
    id: id ?? this.id,
    threadId: threadId ?? this.threadId,
    accountId: accountId ?? this.accountId,
    mime: mime ?? this.mime,
    bytes: bytes ?? this.bytes,
    createdAt: createdAt ?? this.createdAt,
  );
  AssistantThreadPhoto copyWithCompanion(AssistantThreadPhotosCompanion data) {
    return AssistantThreadPhoto(
      id: data.id.present ? data.id.value : this.id,
      threadId: data.threadId.present ? data.threadId.value : this.threadId,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      mime: data.mime.present ? data.mime.value : this.mime,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AssistantThreadPhoto(')
          ..write('id: $id, ')
          ..write('threadId: $threadId, ')
          ..write('accountId: $accountId, ')
          ..write('mime: $mime, ')
          ..write('bytes: $bytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    threadId,
    accountId,
    mime,
    $driftBlobEquality.hash(bytes),
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AssistantThreadPhoto &&
          other.id == this.id &&
          other.threadId == this.threadId &&
          other.accountId == this.accountId &&
          other.mime == this.mime &&
          $driftBlobEquality.equals(other.bytes, this.bytes) &&
          other.createdAt == this.createdAt);
}

class AssistantThreadPhotosCompanion
    extends UpdateCompanion<AssistantThreadPhoto> {
  final Value<String> id;
  final Value<String> threadId;
  final Value<String> accountId;
  final Value<String> mime;
  final Value<Uint8List> bytes;
  final Value<String> createdAt;
  final Value<int> rowid;
  const AssistantThreadPhotosCompanion({
    this.id = const Value.absent(),
    this.threadId = const Value.absent(),
    this.accountId = const Value.absent(),
    this.mime = const Value.absent(),
    this.bytes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AssistantThreadPhotosCompanion.insert({
    required String id,
    required String threadId,
    required String accountId,
    required String mime,
    required Uint8List bytes,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       threadId = Value(threadId),
       accountId = Value(accountId),
       mime = Value(mime),
       bytes = Value(bytes),
       createdAt = Value(createdAt);
  static Insertable<AssistantThreadPhoto> custom({
    Expression<String>? id,
    Expression<String>? threadId,
    Expression<String>? accountId,
    Expression<String>? mime,
    Expression<Uint8List>? bytes,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (threadId != null) 'thread_id': threadId,
      if (accountId != null) 'account_id': accountId,
      if (mime != null) 'mime': mime,
      if (bytes != null) 'bytes': bytes,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AssistantThreadPhotosCompanion copyWith({
    Value<String>? id,
    Value<String>? threadId,
    Value<String>? accountId,
    Value<String>? mime,
    Value<Uint8List>? bytes,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return AssistantThreadPhotosCompanion(
      id: id ?? this.id,
      threadId: threadId ?? this.threadId,
      accountId: accountId ?? this.accountId,
      mime: mime ?? this.mime,
      bytes: bytes ?? this.bytes,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (threadId.present) {
      map['thread_id'] = Variable<String>(threadId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (mime.present) {
      map['mime'] = Variable<String>(mime.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AssistantThreadPhotosCompanion(')
          ..write('id: $id, ')
          ..write('threadId: $threadId, ')
          ..write('accountId: $accountId, ')
          ..write('mime: $mime, ')
          ..write('bytes: $bytes, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final NutritionProducts nutritionProducts = NutritionProducts(this);
  late final NutritionFavorites nutritionFavorites = NutritionFavorites(this);
  late final NutritionRecent nutritionRecent = NutritionRecent(this);
  late final NutritionDiaryEntries nutritionDiaryEntries =
      NutritionDiaryEntries(this);
  late final Index nutritionDiaryDayIdx = Index(
    'nutrition_diary_day_idx',
    'CREATE INDEX nutrition_diary_day_idx ON nutrition_diary_entries (diary_date)',
  );
  late final NutritionWaterEntries nutritionWaterEntries =
      NutritionWaterEntries(this);
  late final Index nutritionWaterDayIdx = Index(
    'nutrition_water_day_idx',
    'CREATE INDEX nutrition_water_day_idx ON nutrition_water_entries (diary_date)',
  );
  late final NutritionTargets nutritionTargets = NutritionTargets(this);
  late final Index nutritionTargetsEffectiveDeletedIdx = Index(
    'nutrition_targets_effective_deleted_idx',
    'CREATE INDEX nutrition_targets_effective_deleted_idx ON nutrition_targets (effective_from, deleted_at)',
  );
  late final NutritionRecipes nutritionRecipes = NutritionRecipes(this);
  late final NutritionProductPhotos nutritionProductPhotos =
      NutritionProductPhotos(this);
  late final LocalProfiles localProfiles = LocalProfiles(this);
  late final DiaryPreferences diaryPreferences = DiaryPreferences(this);
  late final WorkoutPrograms workoutPrograms = WorkoutPrograms(this);
  late final WorkoutCustomExercises workoutCustomExercises =
      WorkoutCustomExercises(this);
  late final WorkoutOccurrences workoutOccurrences = WorkoutOccurrences(this);
  late final WorkoutSessions workoutSessions = WorkoutSessions(this);
  late final WorkoutSelection workoutSelection = WorkoutSelection(this);
  late final WorkoutFavorites workoutFavorites = WorkoutFavorites(this);
  late final Index workoutFavoriteKey = Index(
    'workout_favorite_key',
    'CREATE UNIQUE INDEX workout_favorite_key ON workout_favorites (json_extract(payload, \'\$.exercise_key\'))',
  );
  late final WorkoutSets workoutSets = WorkoutSets(this);
  late final Index workoutSetSlot = Index(
    'workout_set_slot',
    'CREATE UNIQUE INDEX workout_set_slot ON workout_sets (session_id, exercise_id, position) WHERE deleted_at IS NULL',
  );
  late final WorkoutDeviceState workoutDeviceState = WorkoutDeviceState(this);
  late final WorkoutSetup workoutSetup = WorkoutSetup(this);
  late final WorkoutRestPreferences workoutRestPreferences =
      WorkoutRestPreferences(this);
  late final ProgressEntries progressEntries = ProgressEntries(this);
  late final Index progressEntriesDeletedIdx = Index(
    'progress_entries_deleted_idx',
    'CREATE INDEX progress_entries_deleted_idx ON progress_entries (deleted_at)',
  );
  late final AssistantOperations assistantOperations = AssistantOperations(
    this,
  );
  late final Index assistantOperationsLookupIdx = Index(
    'assistant_operations_lookup_idx',
    'CREATE INDEX assistant_operations_lookup_idx ON assistant_operations (account_id, tool, state)',
  );
  late final AssistantThreads assistantThreads = AssistantThreads(this);
  late final Index assistantThreadsAccountUpdatedIdx = Index(
    'assistant_threads_account_updated_idx',
    'CREATE INDEX assistant_threads_account_updated_idx ON assistant_threads (account_id, updated_at)',
  );
  late final AssistantThreadPhotos assistantThreadPhotos =
      AssistantThreadPhotos(this);
  late final Index assistantThreadPhotosThreadIdx = Index(
    'assistant_thread_photos_thread_idx',
    'CREATE INDEX assistant_thread_photos_thread_idx ON assistant_thread_photos (thread_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    nutritionProducts,
    nutritionFavorites,
    nutritionRecent,
    nutritionDiaryEntries,
    nutritionDiaryDayIdx,
    nutritionWaterEntries,
    nutritionWaterDayIdx,
    nutritionTargets,
    nutritionTargetsEffectiveDeletedIdx,
    nutritionRecipes,
    nutritionProductPhotos,
    localProfiles,
    diaryPreferences,
    workoutPrograms,
    workoutCustomExercises,
    workoutOccurrences,
    workoutSessions,
    workoutSelection,
    workoutFavorites,
    workoutFavoriteKey,
    workoutSets,
    workoutSetSlot,
    workoutDeviceState,
    workoutSetup,
    workoutRestPreferences,
    progressEntries,
    progressEntriesDeletedIdx,
    assistantOperations,
    assistantOperationsLookupIdx,
    assistantThreads,
    assistantThreadsAccountUpdatedIdx,
    assistantThreadPhotos,
    assistantThreadPhotosThreadIdx,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'nutrition_products',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('nutrition_favorites', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'nutrition_products',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('nutrition_recent', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'nutrition_products',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('nutrition_product_photos', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workout_sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('workout_sets', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'workout_sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('workout_device_state', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_profiles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('assistant_operations', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_profiles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('assistant_threads', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'assistant_threads',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('assistant_thread_photos', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_profiles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('assistant_thread_photos', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $NutritionProductsCreateCompanionBuilder =
    NutritionProductsCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $NutritionProductsUpdateCompanionBuilder =
    NutritionProductsCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $NutritionProductsFilterComposer
    extends Composer<_$AppDatabase, NutritionProducts> {
  $NutritionProductsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $NutritionProductsOrderingComposer
    extends Composer<_$AppDatabase, NutritionProducts> {
  $NutritionProductsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NutritionProductsAnnotationComposer
    extends Composer<_$AppDatabase, NutritionProducts> {
  $NutritionProductsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $NutritionProductsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          NutritionProducts,
          NutritionProduct,
          $NutritionProductsFilterComposer,
          $NutritionProductsOrderingComposer,
          $NutritionProductsAnnotationComposer,
          $NutritionProductsCreateCompanionBuilder,
          $NutritionProductsUpdateCompanionBuilder,
          (
            NutritionProduct,
            BaseReferences<_$AppDatabase, NutritionProducts, NutritionProduct>,
          ),
          NutritionProduct,
          PrefetchHooks Function()
        > {
  $NutritionProductsTableManager(_$AppDatabase db, NutritionProducts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NutritionProductsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NutritionProductsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NutritionProductsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionProductsCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionProductsCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NutritionProducts, NutritionProduct>(table),
                  BaseReferences<
                    _$AppDatabase,
                    NutritionProducts,
                    NutritionProduct
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NutritionProductsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      NutritionProducts,
      NutritionProduct,
      $NutritionProductsFilterComposer,
      $NutritionProductsOrderingComposer,
      $NutritionProductsAnnotationComposer,
      $NutritionProductsCreateCompanionBuilder,
      $NutritionProductsUpdateCompanionBuilder,
      (
        NutritionProduct,
        BaseReferences<_$AppDatabase, NutritionProducts, NutritionProduct>,
      ),
      NutritionProduct,
      PrefetchHooks Function()
    >;
typedef $NutritionFavoritesCreateCompanionBuilder =
    NutritionFavoritesCompanion Function({
      required String id,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $NutritionFavoritesUpdateCompanionBuilder =
    NutritionFavoritesCompanion Function({
      Value<String> id,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $NutritionFavoritesFilterComposer
    extends Composer<_$AppDatabase, NutritionFavorites> {
  $NutritionFavoritesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $NutritionFavoritesOrderingComposer
    extends Composer<_$AppDatabase, NutritionFavorites> {
  $NutritionFavoritesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NutritionFavoritesAnnotationComposer
    extends Composer<_$AppDatabase, NutritionFavorites> {
  $NutritionFavoritesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $NutritionFavoritesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          NutritionFavorites,
          NutritionFavorite,
          $NutritionFavoritesFilterComposer,
          $NutritionFavoritesOrderingComposer,
          $NutritionFavoritesAnnotationComposer,
          $NutritionFavoritesCreateCompanionBuilder,
          $NutritionFavoritesUpdateCompanionBuilder,
          (
            NutritionFavorite,
            BaseReferences<
              _$AppDatabase,
              NutritionFavorites,
              NutritionFavorite
            >,
          ),
          NutritionFavorite,
          PrefetchHooks Function()
        > {
  $NutritionFavoritesTableManager(_$AppDatabase db, NutritionFavorites table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NutritionFavoritesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NutritionFavoritesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NutritionFavoritesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionFavoritesCompanion(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionFavoritesCompanion.insert(
                id: id,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NutritionFavorites, NutritionFavorite>(table),
                  BaseReferences<
                    _$AppDatabase,
                    NutritionFavorites,
                    NutritionFavorite
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NutritionFavoritesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      NutritionFavorites,
      NutritionFavorite,
      $NutritionFavoritesFilterComposer,
      $NutritionFavoritesOrderingComposer,
      $NutritionFavoritesAnnotationComposer,
      $NutritionFavoritesCreateCompanionBuilder,
      $NutritionFavoritesUpdateCompanionBuilder,
      (
        NutritionFavorite,
        BaseReferences<_$AppDatabase, NutritionFavorites, NutritionFavorite>,
      ),
      NutritionFavorite,
      PrefetchHooks Function()
    >;
typedef $NutritionRecentCreateCompanionBuilder =
    NutritionRecentCompanion Function({
      required String productId,
      required int position,
      Value<int> rowid,
    });
typedef $NutritionRecentUpdateCompanionBuilder =
    NutritionRecentCompanion Function({
      Value<String> productId,
      Value<int> position,
      Value<int> rowid,
    });

class $NutritionRecentFilterComposer
    extends Composer<_$AppDatabase, NutritionRecent> {
  $NutritionRecentFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $NutritionRecentOrderingComposer
    extends Composer<_$AppDatabase, NutritionRecent> {
  $NutritionRecentOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NutritionRecentAnnotationComposer
    extends Composer<_$AppDatabase, NutritionRecent> {
  $NutritionRecentAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $NutritionRecentTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          NutritionRecent,
          NutritionRecentData,
          $NutritionRecentFilterComposer,
          $NutritionRecentOrderingComposer,
          $NutritionRecentAnnotationComposer,
          $NutritionRecentCreateCompanionBuilder,
          $NutritionRecentUpdateCompanionBuilder,
          (
            NutritionRecentData,
            BaseReferences<_$AppDatabase, NutritionRecent, NutritionRecentData>,
          ),
          NutritionRecentData,
          PrefetchHooks Function()
        > {
  $NutritionRecentTableManager(_$AppDatabase db, NutritionRecent table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NutritionRecentFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NutritionRecentOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NutritionRecentAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> productId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionRecentCompanion(
                productId: productId,
                position: position,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String productId,
                required int position,
                Value<int> rowid = const Value.absent(),
              }) => NutritionRecentCompanion.insert(
                productId: productId,
                position: position,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NutritionRecent, NutritionRecentData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    NutritionRecent,
                    NutritionRecentData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NutritionRecentProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      NutritionRecent,
      NutritionRecentData,
      $NutritionRecentFilterComposer,
      $NutritionRecentOrderingComposer,
      $NutritionRecentAnnotationComposer,
      $NutritionRecentCreateCompanionBuilder,
      $NutritionRecentUpdateCompanionBuilder,
      (
        NutritionRecentData,
        BaseReferences<_$AppDatabase, NutritionRecent, NutritionRecentData>,
      ),
      NutritionRecentData,
      PrefetchHooks Function()
    >;
typedef $NutritionDiaryEntriesCreateCompanionBuilder =
    NutritionDiaryEntriesCompanion Function({
      required String id,
      required String diaryDate,
      required String zoneId,
      required int offsetMinutes,
      required String meal,
      Value<String?> productId,
      Value<String?> recipeId,
      required String nameSnapshot,
      required double grams,
      Value<String?> portionName,
      Value<double?> energyKcal,
      Value<double?> proteinG,
      Value<double?> fatG,
      Value<double?> carbsG,
      Value<int> completeness,
      Value<String?> note,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $NutritionDiaryEntriesUpdateCompanionBuilder =
    NutritionDiaryEntriesCompanion Function({
      Value<String> id,
      Value<String> diaryDate,
      Value<String> zoneId,
      Value<int> offsetMinutes,
      Value<String> meal,
      Value<String?> productId,
      Value<String?> recipeId,
      Value<String> nameSnapshot,
      Value<double> grams,
      Value<String?> portionName,
      Value<double?> energyKcal,
      Value<double?> proteinG,
      Value<double?> fatG,
      Value<double?> carbsG,
      Value<int> completeness,
      Value<String?> note,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $NutritionDiaryEntriesFilterComposer
    extends Composer<_$AppDatabase, NutritionDiaryEntries> {
  $NutritionDiaryEntriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get diaryDate => $composableBuilder(
    column: $table.diaryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meal => $composableBuilder(
    column: $table.meal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipeId => $composableBuilder(
    column: $table.recipeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get grams => $composableBuilder(
    column: $table.grams,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get portionName => $composableBuilder(
    column: $table.portionName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completeness => $composableBuilder(
    column: $table.completeness,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $NutritionDiaryEntriesOrderingComposer
    extends Composer<_$AppDatabase, NutritionDiaryEntries> {
  $NutritionDiaryEntriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get diaryDate => $composableBuilder(
    column: $table.diaryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meal => $composableBuilder(
    column: $table.meal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipeId => $composableBuilder(
    column: $table.recipeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get grams => $composableBuilder(
    column: $table.grams,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get portionName => $composableBuilder(
    column: $table.portionName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completeness => $composableBuilder(
    column: $table.completeness,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NutritionDiaryEntriesAnnotationComposer
    extends Composer<_$AppDatabase, NutritionDiaryEntries> {
  $NutritionDiaryEntriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get diaryDate =>
      $composableBuilder(column: $table.diaryDate, builder: (column) => column);

  GeneratedColumn<String> get zoneId =>
      $composableBuilder(column: $table.zoneId, builder: (column) => column);

  GeneratedColumn<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get meal =>
      $composableBuilder(column: $table.meal, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get recipeId =>
      $composableBuilder(column: $table.recipeId, builder: (column) => column);

  GeneratedColumn<String> get nameSnapshot => $composableBuilder(
    column: $table.nameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<double> get grams =>
      $composableBuilder(column: $table.grams, builder: (column) => column);

  GeneratedColumn<String> get portionName => $composableBuilder(
    column: $table.portionName,
    builder: (column) => column,
  );

  GeneratedColumn<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => column,
  );

  GeneratedColumn<double> get proteinG =>
      $composableBuilder(column: $table.proteinG, builder: (column) => column);

  GeneratedColumn<double> get fatG =>
      $composableBuilder(column: $table.fatG, builder: (column) => column);

  GeneratedColumn<double> get carbsG =>
      $composableBuilder(column: $table.carbsG, builder: (column) => column);

  GeneratedColumn<int> get completeness => $composableBuilder(
    column: $table.completeness,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $NutritionDiaryEntriesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          NutritionDiaryEntries,
          NutritionDiaryEntry,
          $NutritionDiaryEntriesFilterComposer,
          $NutritionDiaryEntriesOrderingComposer,
          $NutritionDiaryEntriesAnnotationComposer,
          $NutritionDiaryEntriesCreateCompanionBuilder,
          $NutritionDiaryEntriesUpdateCompanionBuilder,
          (
            NutritionDiaryEntry,
            BaseReferences<
              _$AppDatabase,
              NutritionDiaryEntries,
              NutritionDiaryEntry
            >,
          ),
          NutritionDiaryEntry,
          PrefetchHooks Function()
        > {
  $NutritionDiaryEntriesTableManager(
    _$AppDatabase db,
    NutritionDiaryEntries table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NutritionDiaryEntriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NutritionDiaryEntriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NutritionDiaryEntriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> diaryDate = const Value.absent(),
                Value<String> zoneId = const Value.absent(),
                Value<int> offsetMinutes = const Value.absent(),
                Value<String> meal = const Value.absent(),
                Value<String?> productId = const Value.absent(),
                Value<String?> recipeId = const Value.absent(),
                Value<String> nameSnapshot = const Value.absent(),
                Value<double> grams = const Value.absent(),
                Value<String?> portionName = const Value.absent(),
                Value<double?> energyKcal = const Value.absent(),
                Value<double?> proteinG = const Value.absent(),
                Value<double?> fatG = const Value.absent(),
                Value<double?> carbsG = const Value.absent(),
                Value<int> completeness = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionDiaryEntriesCompanion(
                id: id,
                diaryDate: diaryDate,
                zoneId: zoneId,
                offsetMinutes: offsetMinutes,
                meal: meal,
                productId: productId,
                recipeId: recipeId,
                nameSnapshot: nameSnapshot,
                grams: grams,
                portionName: portionName,
                energyKcal: energyKcal,
                proteinG: proteinG,
                fatG: fatG,
                carbsG: carbsG,
                completeness: completeness,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String diaryDate,
                required String zoneId,
                required int offsetMinutes,
                required String meal,
                Value<String?> productId = const Value.absent(),
                Value<String?> recipeId = const Value.absent(),
                required String nameSnapshot,
                required double grams,
                Value<String?> portionName = const Value.absent(),
                Value<double?> energyKcal = const Value.absent(),
                Value<double?> proteinG = const Value.absent(),
                Value<double?> fatG = const Value.absent(),
                Value<double?> carbsG = const Value.absent(),
                Value<int> completeness = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionDiaryEntriesCompanion.insert(
                id: id,
                diaryDate: diaryDate,
                zoneId: zoneId,
                offsetMinutes: offsetMinutes,
                meal: meal,
                productId: productId,
                recipeId: recipeId,
                nameSnapshot: nameSnapshot,
                grams: grams,
                portionName: portionName,
                energyKcal: energyKcal,
                proteinG: proteinG,
                fatG: fatG,
                carbsG: carbsG,
                completeness: completeness,
                note: note,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NutritionDiaryEntries, NutritionDiaryEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    NutritionDiaryEntries,
                    NutritionDiaryEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NutritionDiaryEntriesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      NutritionDiaryEntries,
      NutritionDiaryEntry,
      $NutritionDiaryEntriesFilterComposer,
      $NutritionDiaryEntriesOrderingComposer,
      $NutritionDiaryEntriesAnnotationComposer,
      $NutritionDiaryEntriesCreateCompanionBuilder,
      $NutritionDiaryEntriesUpdateCompanionBuilder,
      (
        NutritionDiaryEntry,
        BaseReferences<
          _$AppDatabase,
          NutritionDiaryEntries,
          NutritionDiaryEntry
        >,
      ),
      NutritionDiaryEntry,
      PrefetchHooks Function()
    >;
typedef $NutritionWaterEntriesCreateCompanionBuilder =
    NutritionWaterEntriesCompanion Function({
      required String id,
      required String diaryDate,
      required String zoneId,
      required int offsetMinutes,
      required int volumeMl,
      required String recordedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $NutritionWaterEntriesUpdateCompanionBuilder =
    NutritionWaterEntriesCompanion Function({
      Value<String> id,
      Value<String> diaryDate,
      Value<String> zoneId,
      Value<int> offsetMinutes,
      Value<int> volumeMl,
      Value<String> recordedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $NutritionWaterEntriesFilterComposer
    extends Composer<_$AppDatabase, NutritionWaterEntries> {
  $NutritionWaterEntriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get diaryDate => $composableBuilder(
    column: $table.diaryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get volumeMl => $composableBuilder(
    column: $table.volumeMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $NutritionWaterEntriesOrderingComposer
    extends Composer<_$AppDatabase, NutritionWaterEntries> {
  $NutritionWaterEntriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get diaryDate => $composableBuilder(
    column: $table.diaryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zoneId => $composableBuilder(
    column: $table.zoneId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get volumeMl => $composableBuilder(
    column: $table.volumeMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NutritionWaterEntriesAnnotationComposer
    extends Composer<_$AppDatabase, NutritionWaterEntries> {
  $NutritionWaterEntriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get diaryDate =>
      $composableBuilder(column: $table.diaryDate, builder: (column) => column);

  GeneratedColumn<String> get zoneId =>
      $composableBuilder(column: $table.zoneId, builder: (column) => column);

  GeneratedColumn<int> get offsetMinutes => $composableBuilder(
    column: $table.offsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get volumeMl =>
      $composableBuilder(column: $table.volumeMl, builder: (column) => column);

  GeneratedColumn<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $NutritionWaterEntriesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          NutritionWaterEntries,
          NutritionWaterEntry,
          $NutritionWaterEntriesFilterComposer,
          $NutritionWaterEntriesOrderingComposer,
          $NutritionWaterEntriesAnnotationComposer,
          $NutritionWaterEntriesCreateCompanionBuilder,
          $NutritionWaterEntriesUpdateCompanionBuilder,
          (
            NutritionWaterEntry,
            BaseReferences<
              _$AppDatabase,
              NutritionWaterEntries,
              NutritionWaterEntry
            >,
          ),
          NutritionWaterEntry,
          PrefetchHooks Function()
        > {
  $NutritionWaterEntriesTableManager(
    _$AppDatabase db,
    NutritionWaterEntries table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NutritionWaterEntriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NutritionWaterEntriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NutritionWaterEntriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> diaryDate = const Value.absent(),
                Value<String> zoneId = const Value.absent(),
                Value<int> offsetMinutes = const Value.absent(),
                Value<int> volumeMl = const Value.absent(),
                Value<String> recordedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionWaterEntriesCompanion(
                id: id,
                diaryDate: diaryDate,
                zoneId: zoneId,
                offsetMinutes: offsetMinutes,
                volumeMl: volumeMl,
                recordedAt: recordedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String diaryDate,
                required String zoneId,
                required int offsetMinutes,
                required int volumeMl,
                required String recordedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionWaterEntriesCompanion.insert(
                id: id,
                diaryDate: diaryDate,
                zoneId: zoneId,
                offsetMinutes: offsetMinutes,
                volumeMl: volumeMl,
                recordedAt: recordedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NutritionWaterEntries, NutritionWaterEntry>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    NutritionWaterEntries,
                    NutritionWaterEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NutritionWaterEntriesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      NutritionWaterEntries,
      NutritionWaterEntry,
      $NutritionWaterEntriesFilterComposer,
      $NutritionWaterEntriesOrderingComposer,
      $NutritionWaterEntriesAnnotationComposer,
      $NutritionWaterEntriesCreateCompanionBuilder,
      $NutritionWaterEntriesUpdateCompanionBuilder,
      (
        NutritionWaterEntry,
        BaseReferences<
          _$AppDatabase,
          NutritionWaterEntries,
          NutritionWaterEntry
        >,
      ),
      NutritionWaterEntry,
      PrefetchHooks Function()
    >;
typedef $NutritionTargetsCreateCompanionBuilder =
    NutritionTargetsCompanion Function({
      required String id,
      required String effectiveFrom,
      Value<String?> effectiveTo,
      required double energyKcal,
      required double proteinG,
      required double fatG,
      required double carbsG,
      required int waterMl,
      required String source,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $NutritionTargetsUpdateCompanionBuilder =
    NutritionTargetsCompanion Function({
      Value<String> id,
      Value<String> effectiveFrom,
      Value<String?> effectiveTo,
      Value<double> energyKcal,
      Value<double> proteinG,
      Value<double> fatG,
      Value<double> carbsG,
      Value<int> waterMl,
      Value<String> source,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $NutritionTargetsFilterComposer
    extends Composer<_$AppDatabase, NutritionTargets> {
  $NutritionTargetsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get effectiveTo => $composableBuilder(
    column: $table.effectiveTo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get waterMl => $composableBuilder(
    column: $table.waterMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $NutritionTargetsOrderingComposer
    extends Composer<_$AppDatabase, NutritionTargets> {
  $NutritionTargetsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get effectiveTo => $composableBuilder(
    column: $table.effectiveTo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get waterMl => $composableBuilder(
    column: $table.waterMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NutritionTargetsAnnotationComposer
    extends Composer<_$AppDatabase, NutritionTargets> {
  $NutritionTargetsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => column,
  );

  GeneratedColumn<String> get effectiveTo => $composableBuilder(
    column: $table.effectiveTo,
    builder: (column) => column,
  );

  GeneratedColumn<double> get energyKcal => $composableBuilder(
    column: $table.energyKcal,
    builder: (column) => column,
  );

  GeneratedColumn<double> get proteinG =>
      $composableBuilder(column: $table.proteinG, builder: (column) => column);

  GeneratedColumn<double> get fatG =>
      $composableBuilder(column: $table.fatG, builder: (column) => column);

  GeneratedColumn<double> get carbsG =>
      $composableBuilder(column: $table.carbsG, builder: (column) => column);

  GeneratedColumn<int> get waterMl =>
      $composableBuilder(column: $table.waterMl, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $NutritionTargetsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          NutritionTargets,
          NutritionTarget,
          $NutritionTargetsFilterComposer,
          $NutritionTargetsOrderingComposer,
          $NutritionTargetsAnnotationComposer,
          $NutritionTargetsCreateCompanionBuilder,
          $NutritionTargetsUpdateCompanionBuilder,
          (
            NutritionTarget,
            BaseReferences<_$AppDatabase, NutritionTargets, NutritionTarget>,
          ),
          NutritionTarget,
          PrefetchHooks Function()
        > {
  $NutritionTargetsTableManager(_$AppDatabase db, NutritionTargets table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NutritionTargetsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NutritionTargetsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NutritionTargetsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> effectiveFrom = const Value.absent(),
                Value<String?> effectiveTo = const Value.absent(),
                Value<double> energyKcal = const Value.absent(),
                Value<double> proteinG = const Value.absent(),
                Value<double> fatG = const Value.absent(),
                Value<double> carbsG = const Value.absent(),
                Value<int> waterMl = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionTargetsCompanion(
                id: id,
                effectiveFrom: effectiveFrom,
                effectiveTo: effectiveTo,
                energyKcal: energyKcal,
                proteinG: proteinG,
                fatG: fatG,
                carbsG: carbsG,
                waterMl: waterMl,
                source: source,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String effectiveFrom,
                Value<String?> effectiveTo = const Value.absent(),
                required double energyKcal,
                required double proteinG,
                required double fatG,
                required double carbsG,
                required int waterMl,
                required String source,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionTargetsCompanion.insert(
                id: id,
                effectiveFrom: effectiveFrom,
                effectiveTo: effectiveTo,
                energyKcal: energyKcal,
                proteinG: proteinG,
                fatG: fatG,
                carbsG: carbsG,
                waterMl: waterMl,
                source: source,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NutritionTargets, NutritionTarget>(table),
                  BaseReferences<
                    _$AppDatabase,
                    NutritionTargets,
                    NutritionTarget
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NutritionTargetsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      NutritionTargets,
      NutritionTarget,
      $NutritionTargetsFilterComposer,
      $NutritionTargetsOrderingComposer,
      $NutritionTargetsAnnotationComposer,
      $NutritionTargetsCreateCompanionBuilder,
      $NutritionTargetsUpdateCompanionBuilder,
      (
        NutritionTarget,
        BaseReferences<_$AppDatabase, NutritionTargets, NutritionTarget>,
      ),
      NutritionTarget,
      PrefetchHooks Function()
    >;
typedef $NutritionRecipesCreateCompanionBuilder =
    NutritionRecipesCompanion Function({
      required String id,
      required String title,
      required String ingredientsPayload,
      Value<double?> yieldGrams,
      Value<int?> yieldPortions,
      Value<double?> energyKcalPer100g,
      Value<double?> proteinGPer100g,
      Value<double?> fatGPer100g,
      Value<double?> carbsGPer100g,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $NutritionRecipesUpdateCompanionBuilder =
    NutritionRecipesCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> ingredientsPayload,
      Value<double?> yieldGrams,
      Value<int?> yieldPortions,
      Value<double?> energyKcalPer100g,
      Value<double?> proteinGPer100g,
      Value<double?> fatGPer100g,
      Value<double?> carbsGPer100g,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $NutritionRecipesFilterComposer
    extends Composer<_$AppDatabase, NutritionRecipes> {
  $NutritionRecipesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ingredientsPayload => $composableBuilder(
    column: $table.ingredientsPayload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get yieldGrams => $composableBuilder(
    column: $table.yieldGrams,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yieldPortions => $composableBuilder(
    column: $table.yieldPortions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get energyKcalPer100g => $composableBuilder(
    column: $table.energyKcalPer100g,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get proteinGPer100g => $composableBuilder(
    column: $table.proteinGPer100g,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fatGPer100g => $composableBuilder(
    column: $table.fatGPer100g,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get carbsGPer100g => $composableBuilder(
    column: $table.carbsGPer100g,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $NutritionRecipesOrderingComposer
    extends Composer<_$AppDatabase, NutritionRecipes> {
  $NutritionRecipesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ingredientsPayload => $composableBuilder(
    column: $table.ingredientsPayload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get yieldGrams => $composableBuilder(
    column: $table.yieldGrams,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yieldPortions => $composableBuilder(
    column: $table.yieldPortions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get energyKcalPer100g => $composableBuilder(
    column: $table.energyKcalPer100g,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get proteinGPer100g => $composableBuilder(
    column: $table.proteinGPer100g,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fatGPer100g => $composableBuilder(
    column: $table.fatGPer100g,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get carbsGPer100g => $composableBuilder(
    column: $table.carbsGPer100g,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NutritionRecipesAnnotationComposer
    extends Composer<_$AppDatabase, NutritionRecipes> {
  $NutritionRecipesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get ingredientsPayload => $composableBuilder(
    column: $table.ingredientsPayload,
    builder: (column) => column,
  );

  GeneratedColumn<double> get yieldGrams => $composableBuilder(
    column: $table.yieldGrams,
    builder: (column) => column,
  );

  GeneratedColumn<int> get yieldPortions => $composableBuilder(
    column: $table.yieldPortions,
    builder: (column) => column,
  );

  GeneratedColumn<double> get energyKcalPer100g => $composableBuilder(
    column: $table.energyKcalPer100g,
    builder: (column) => column,
  );

  GeneratedColumn<double> get proteinGPer100g => $composableBuilder(
    column: $table.proteinGPer100g,
    builder: (column) => column,
  );

  GeneratedColumn<double> get fatGPer100g => $composableBuilder(
    column: $table.fatGPer100g,
    builder: (column) => column,
  );

  GeneratedColumn<double> get carbsGPer100g => $composableBuilder(
    column: $table.carbsGPer100g,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $NutritionRecipesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          NutritionRecipes,
          NutritionRecipe,
          $NutritionRecipesFilterComposer,
          $NutritionRecipesOrderingComposer,
          $NutritionRecipesAnnotationComposer,
          $NutritionRecipesCreateCompanionBuilder,
          $NutritionRecipesUpdateCompanionBuilder,
          (
            NutritionRecipe,
            BaseReferences<_$AppDatabase, NutritionRecipes, NutritionRecipe>,
          ),
          NutritionRecipe,
          PrefetchHooks Function()
        > {
  $NutritionRecipesTableManager(_$AppDatabase db, NutritionRecipes table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NutritionRecipesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NutritionRecipesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NutritionRecipesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> ingredientsPayload = const Value.absent(),
                Value<double?> yieldGrams = const Value.absent(),
                Value<int?> yieldPortions = const Value.absent(),
                Value<double?> energyKcalPer100g = const Value.absent(),
                Value<double?> proteinGPer100g = const Value.absent(),
                Value<double?> fatGPer100g = const Value.absent(),
                Value<double?> carbsGPer100g = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionRecipesCompanion(
                id: id,
                title: title,
                ingredientsPayload: ingredientsPayload,
                yieldGrams: yieldGrams,
                yieldPortions: yieldPortions,
                energyKcalPer100g: energyKcalPer100g,
                proteinGPer100g: proteinGPer100g,
                fatGPer100g: fatGPer100g,
                carbsGPer100g: carbsGPer100g,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String ingredientsPayload,
                Value<double?> yieldGrams = const Value.absent(),
                Value<int?> yieldPortions = const Value.absent(),
                Value<double?> energyKcalPer100g = const Value.absent(),
                Value<double?> proteinGPer100g = const Value.absent(),
                Value<double?> fatGPer100g = const Value.absent(),
                Value<double?> carbsGPer100g = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionRecipesCompanion.insert(
                id: id,
                title: title,
                ingredientsPayload: ingredientsPayload,
                yieldGrams: yieldGrams,
                yieldPortions: yieldPortions,
                energyKcalPer100g: energyKcalPer100g,
                proteinGPer100g: proteinGPer100g,
                fatGPer100g: fatGPer100g,
                carbsGPer100g: carbsGPer100g,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NutritionRecipes, NutritionRecipe>(table),
                  BaseReferences<
                    _$AppDatabase,
                    NutritionRecipes,
                    NutritionRecipe
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NutritionRecipesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      NutritionRecipes,
      NutritionRecipe,
      $NutritionRecipesFilterComposer,
      $NutritionRecipesOrderingComposer,
      $NutritionRecipesAnnotationComposer,
      $NutritionRecipesCreateCompanionBuilder,
      $NutritionRecipesUpdateCompanionBuilder,
      (
        NutritionRecipe,
        BaseReferences<_$AppDatabase, NutritionRecipes, NutritionRecipe>,
      ),
      NutritionRecipe,
      PrefetchHooks Function()
    >;
typedef $NutritionProductPhotosCreateCompanionBuilder =
    NutritionProductPhotosCompanion Function({
      required String productId,
      required Uint8List bytes,
      Value<int> rowid,
    });
typedef $NutritionProductPhotosUpdateCompanionBuilder =
    NutritionProductPhotosCompanion Function({
      Value<String> productId,
      Value<Uint8List> bytes,
      Value<int> rowid,
    });

class $NutritionProductPhotosFilterComposer
    extends Composer<_$AppDatabase, NutritionProductPhotos> {
  $NutritionProductPhotosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );
}

class $NutritionProductPhotosOrderingComposer
    extends Composer<_$AppDatabase, NutritionProductPhotos> {
  $NutritionProductPhotosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $NutritionProductPhotosAnnotationComposer
    extends Composer<_$AppDatabase, NutritionProductPhotos> {
  $NutritionProductPhotosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);
}

class $NutritionProductPhotosTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          NutritionProductPhotos,
          NutritionProductPhoto,
          $NutritionProductPhotosFilterComposer,
          $NutritionProductPhotosOrderingComposer,
          $NutritionProductPhotosAnnotationComposer,
          $NutritionProductPhotosCreateCompanionBuilder,
          $NutritionProductPhotosUpdateCompanionBuilder,
          (
            NutritionProductPhoto,
            BaseReferences<
              _$AppDatabase,
              NutritionProductPhotos,
              NutritionProductPhoto
            >,
          ),
          NutritionProductPhoto,
          PrefetchHooks Function()
        > {
  $NutritionProductPhotosTableManager(
    _$AppDatabase db,
    NutritionProductPhotos table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $NutritionProductPhotosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $NutritionProductPhotosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $NutritionProductPhotosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> productId = const Value.absent(),
                Value<Uint8List> bytes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => NutritionProductPhotosCompanion(
                productId: productId,
                bytes: bytes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String productId,
                required Uint8List bytes,
                Value<int> rowid = const Value.absent(),
              }) => NutritionProductPhotosCompanion.insert(
                productId: productId,
                bytes: bytes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<NutritionProductPhotos, NutritionProductPhoto>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    NutritionProductPhotos,
                    NutritionProductPhoto
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $NutritionProductPhotosProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      NutritionProductPhotos,
      NutritionProductPhoto,
      $NutritionProductPhotosFilterComposer,
      $NutritionProductPhotosOrderingComposer,
      $NutritionProductPhotosAnnotationComposer,
      $NutritionProductPhotosCreateCompanionBuilder,
      $NutritionProductPhotosUpdateCompanionBuilder,
      (
        NutritionProductPhoto,
        BaseReferences<
          _$AppDatabase,
          NutritionProductPhotos,
          NutritionProductPhoto
        >,
      ),
      NutritionProductPhoto,
      PrefetchHooks Function()
    >;
typedef $LocalProfilesCreateCompanionBuilder = LocalProfilesCompanion Function({
  required String id,
  Value<String?> displayName,
  required String createdAt,
  required String updatedAt,
  Value<int> rowid,
});
typedef $LocalProfilesUpdateCompanionBuilder = LocalProfilesCompanion Function({
  Value<String> id,
  Value<String?> displayName,
  Value<String> createdAt,
  Value<String> updatedAt,
  Value<int> rowid,
});

final class $LocalProfilesReferences
    extends BaseReferences<_$AppDatabase, LocalProfiles, LocalProfile> {
  $LocalProfilesReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<AssistantOperations, List<AssistantOperation>>
  _assistantOperationsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.assistantOperations,
        aliasName: 'local_profiles__id__assistant_operations__account_id',
      );

  $AssistantOperationsProcessedTableManager get assistantOperationsRefs {
    final manager = $AssistantOperationsTableManager(
      $_db,
      $_db.assistantOperations,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _assistantOperationsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<AssistantThreads, List<AssistantThread>>
  _assistantThreadsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.assistantThreads,
    aliasName: 'local_profiles__id__assistant_threads__account_id',
  );

  $AssistantThreadsProcessedTableManager get assistantThreadsRefs {
    final manager = $AssistantThreadsTableManager(
      $_db,
      $_db.assistantThreads,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _assistantThreadsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<AssistantThreadPhotos, List<AssistantThreadPhoto>>
  _assistantThreadPhotosRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.assistantThreadPhotos,
        aliasName: 'local_profiles__id__assistant_thread_photos__account_id',
      );

  $AssistantThreadPhotosProcessedTableManager get assistantThreadPhotosRefs {
    final manager = $AssistantThreadPhotosTableManager(
      $_db,
      $_db.assistantThreadPhotos,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _assistantThreadPhotosRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LocalProfilesFilterComposer
    extends Composer<_$AppDatabase, LocalProfiles> {
  $LocalProfilesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> assistantOperationsRefs(
    Expression<bool> Function($AssistantOperationsFilterComposer f) f,
  ) {
    final $AssistantOperationsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.assistantOperations,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantOperationsFilterComposer(
            $db: $db,
            $table: $db.assistantOperations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> assistantThreadsRefs(
    Expression<bool> Function($AssistantThreadsFilterComposer f) f,
  ) {
    final $AssistantThreadsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.assistantThreads,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadsFilterComposer(
            $db: $db,
            $table: $db.assistantThreads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> assistantThreadPhotosRefs(
    Expression<bool> Function($AssistantThreadPhotosFilterComposer f) f,
  ) {
    final $AssistantThreadPhotosFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.assistantThreadPhotos,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadPhotosFilterComposer(
            $db: $db,
            $table: $db.assistantThreadPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalProfilesOrderingComposer
    extends Composer<_$AppDatabase, LocalProfiles> {
  $LocalProfilesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalProfilesAnnotationComposer
    extends Composer<_$AppDatabase, LocalProfiles> {
  $LocalProfilesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> assistantOperationsRefs<T extends Object>(
    Expression<T> Function($AssistantOperationsAnnotationComposer a) f,
  ) {
    final $AssistantOperationsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.assistantOperations,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantOperationsAnnotationComposer(
            $db: $db,
            $table: $db.assistantOperations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> assistantThreadsRefs<T extends Object>(
    Expression<T> Function($AssistantThreadsAnnotationComposer a) f,
  ) {
    final $AssistantThreadsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.assistantThreads,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadsAnnotationComposer(
            $db: $db,
            $table: $db.assistantThreads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> assistantThreadPhotosRefs<T extends Object>(
    Expression<T> Function($AssistantThreadPhotosAnnotationComposer a) f,
  ) {
    final $AssistantThreadPhotosAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.assistantThreadPhotos,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadPhotosAnnotationComposer(
            $db: $db,
            $table: $db.assistantThreadPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalProfilesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          LocalProfiles,
          LocalProfile,
          $LocalProfilesFilterComposer,
          $LocalProfilesOrderingComposer,
          $LocalProfilesAnnotationComposer,
          $LocalProfilesCreateCompanionBuilder,
          $LocalProfilesUpdateCompanionBuilder,
          (LocalProfile, $LocalProfilesReferences),
          LocalProfile,
          PrefetchHooks Function({
            bool assistantOperationsRefs,
            bool assistantThreadsRefs,
            bool assistantThreadPhotosRefs,
          })
        > {
  $LocalProfilesTableManager(_$AppDatabase db, LocalProfiles table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalProfilesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalProfilesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalProfilesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProfilesCompanion(
                id: id,
                displayName: displayName,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> displayName = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalProfilesCompanion.insert(
                id: id,
                displayName: displayName,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalProfiles, LocalProfile>(table),
                  $LocalProfilesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                assistantOperationsRefs = false,
                assistantThreadsRefs = false,
                assistantThreadPhotosRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (assistantOperationsRefs) db.assistantOperations,
                    if (assistantThreadsRefs) db.assistantThreads,
                    if (assistantThreadPhotosRefs) db.assistantThreadPhotos,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (assistantOperationsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          AssistantOperation,
                          AssistantOperations
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._assistantOperationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).assistantOperationsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (assistantThreadsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          AssistantThread,
                          AssistantThreads
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._assistantThreadsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).assistantThreadsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (assistantThreadPhotosRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalProfile,
                          LocalProfiles,
                          AssistantThreadPhoto,
                          AssistantThreadPhotos
                        >(
                          currentTable: table,
                          referencedTable: $LocalProfilesReferences
                              ._assistantThreadPhotosRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalProfilesReferences(
                                db,
                                table,
                                p0,
                              ).assistantThreadPhotosRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $LocalProfilesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      LocalProfiles,
      LocalProfile,
      $LocalProfilesFilterComposer,
      $LocalProfilesOrderingComposer,
      $LocalProfilesAnnotationComposer,
      $LocalProfilesCreateCompanionBuilder,
      $LocalProfilesUpdateCompanionBuilder,
      (LocalProfile, $LocalProfilesReferences),
      LocalProfile,
      PrefetchHooks Function({
        bool assistantOperationsRefs,
        bool assistantThreadsRefs,
        bool assistantThreadPhotosRefs,
      })
    >;
typedef $DiaryPreferencesCreateCompanionBuilder =
    DiaryPreferencesCompanion Function({
      required String id,
      Value<int> foodEnabled,
      Value<int> waterEnabled,
      Value<int> quickWaterMl,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $DiaryPreferencesUpdateCompanionBuilder =
    DiaryPreferencesCompanion Function({
      Value<String> id,
      Value<int> foodEnabled,
      Value<int> waterEnabled,
      Value<int> quickWaterMl,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

class $DiaryPreferencesFilterComposer
    extends Composer<_$AppDatabase, DiaryPreferences> {
  $DiaryPreferencesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get foodEnabled => $composableBuilder(
    column: $table.foodEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get waterEnabled => $composableBuilder(
    column: $table.waterEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get quickWaterMl => $composableBuilder(
    column: $table.quickWaterMl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $DiaryPreferencesOrderingComposer
    extends Composer<_$AppDatabase, DiaryPreferences> {
  $DiaryPreferencesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get foodEnabled => $composableBuilder(
    column: $table.foodEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get waterEnabled => $composableBuilder(
    column: $table.waterEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get quickWaterMl => $composableBuilder(
    column: $table.quickWaterMl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $DiaryPreferencesAnnotationComposer
    extends Composer<_$AppDatabase, DiaryPreferences> {
  $DiaryPreferencesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get foodEnabled => $composableBuilder(
    column: $table.foodEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get waterEnabled => $composableBuilder(
    column: $table.waterEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get quickWaterMl => $composableBuilder(
    column: $table.quickWaterMl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $DiaryPreferencesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          DiaryPreferences,
          DiaryPreference,
          $DiaryPreferencesFilterComposer,
          $DiaryPreferencesOrderingComposer,
          $DiaryPreferencesAnnotationComposer,
          $DiaryPreferencesCreateCompanionBuilder,
          $DiaryPreferencesUpdateCompanionBuilder,
          (
            DiaryPreference,
            BaseReferences<_$AppDatabase, DiaryPreferences, DiaryPreference>,
          ),
          DiaryPreference,
          PrefetchHooks Function()
        > {
  $DiaryPreferencesTableManager(_$AppDatabase db, DiaryPreferences table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $DiaryPreferencesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $DiaryPreferencesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $DiaryPreferencesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> foodEnabled = const Value.absent(),
                Value<int> waterEnabled = const Value.absent(),
                Value<int> quickWaterMl = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DiaryPreferencesCompanion(
                id: id,
                foodEnabled: foodEnabled,
                waterEnabled: waterEnabled,
                quickWaterMl: quickWaterMl,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<int> foodEnabled = const Value.absent(),
                Value<int> waterEnabled = const Value.absent(),
                Value<int> quickWaterMl = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => DiaryPreferencesCompanion.insert(
                id: id,
                foodEnabled: foodEnabled,
                waterEnabled: waterEnabled,
                quickWaterMl: quickWaterMl,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<DiaryPreferences, DiaryPreference>(table),
                  BaseReferences<
                    _$AppDatabase,
                    DiaryPreferences,
                    DiaryPreference
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $DiaryPreferencesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      DiaryPreferences,
      DiaryPreference,
      $DiaryPreferencesFilterComposer,
      $DiaryPreferencesOrderingComposer,
      $DiaryPreferencesAnnotationComposer,
      $DiaryPreferencesCreateCompanionBuilder,
      $DiaryPreferencesUpdateCompanionBuilder,
      (
        DiaryPreference,
        BaseReferences<_$AppDatabase, DiaryPreferences, DiaryPreference>,
      ),
      DiaryPreference,
      PrefetchHooks Function()
    >;
typedef $WorkoutProgramsCreateCompanionBuilder =
    WorkoutProgramsCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $WorkoutProgramsUpdateCompanionBuilder =
    WorkoutProgramsCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $WorkoutProgramsFilterComposer
    extends Composer<_$AppDatabase, WorkoutPrograms> {
  $WorkoutProgramsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutProgramsOrderingComposer
    extends Composer<_$AppDatabase, WorkoutPrograms> {
  $WorkoutProgramsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutProgramsAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutPrograms> {
  $WorkoutProgramsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $WorkoutProgramsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutPrograms,
          WorkoutProgram,
          $WorkoutProgramsFilterComposer,
          $WorkoutProgramsOrderingComposer,
          $WorkoutProgramsAnnotationComposer,
          $WorkoutProgramsCreateCompanionBuilder,
          $WorkoutProgramsUpdateCompanionBuilder,
          (
            WorkoutProgram,
            BaseReferences<_$AppDatabase, WorkoutPrograms, WorkoutProgram>,
          ),
          WorkoutProgram,
          PrefetchHooks Function()
        > {
  $WorkoutProgramsTableManager(_$AppDatabase db, WorkoutPrograms table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutProgramsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutProgramsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutProgramsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutProgramsCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutProgramsCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutPrograms, WorkoutProgram>(table),
                  BaseReferences<
                    _$AppDatabase,
                    WorkoutPrograms,
                    WorkoutProgram
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutProgramsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutPrograms,
      WorkoutProgram,
      $WorkoutProgramsFilterComposer,
      $WorkoutProgramsOrderingComposer,
      $WorkoutProgramsAnnotationComposer,
      $WorkoutProgramsCreateCompanionBuilder,
      $WorkoutProgramsUpdateCompanionBuilder,
      (
        WorkoutProgram,
        BaseReferences<_$AppDatabase, WorkoutPrograms, WorkoutProgram>,
      ),
      WorkoutProgram,
      PrefetchHooks Function()
    >;
typedef $WorkoutCustomExercisesCreateCompanionBuilder =
    WorkoutCustomExercisesCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $WorkoutCustomExercisesUpdateCompanionBuilder =
    WorkoutCustomExercisesCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $WorkoutCustomExercisesFilterComposer
    extends Composer<_$AppDatabase, WorkoutCustomExercises> {
  $WorkoutCustomExercisesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutCustomExercisesOrderingComposer
    extends Composer<_$AppDatabase, WorkoutCustomExercises> {
  $WorkoutCustomExercisesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutCustomExercisesAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutCustomExercises> {
  $WorkoutCustomExercisesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $WorkoutCustomExercisesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutCustomExercises,
          WorkoutCustomExercise,
          $WorkoutCustomExercisesFilterComposer,
          $WorkoutCustomExercisesOrderingComposer,
          $WorkoutCustomExercisesAnnotationComposer,
          $WorkoutCustomExercisesCreateCompanionBuilder,
          $WorkoutCustomExercisesUpdateCompanionBuilder,
          (
            WorkoutCustomExercise,
            BaseReferences<
              _$AppDatabase,
              WorkoutCustomExercises,
              WorkoutCustomExercise
            >,
          ),
          WorkoutCustomExercise,
          PrefetchHooks Function()
        > {
  $WorkoutCustomExercisesTableManager(
    _$AppDatabase db,
    WorkoutCustomExercises table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutCustomExercisesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutCustomExercisesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutCustomExercisesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutCustomExercisesCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutCustomExercisesCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutCustomExercises, WorkoutCustomExercise>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    WorkoutCustomExercises,
                    WorkoutCustomExercise
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutCustomExercisesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutCustomExercises,
      WorkoutCustomExercise,
      $WorkoutCustomExercisesFilterComposer,
      $WorkoutCustomExercisesOrderingComposer,
      $WorkoutCustomExercisesAnnotationComposer,
      $WorkoutCustomExercisesCreateCompanionBuilder,
      $WorkoutCustomExercisesUpdateCompanionBuilder,
      (
        WorkoutCustomExercise,
        BaseReferences<
          _$AppDatabase,
          WorkoutCustomExercises,
          WorkoutCustomExercise
        >,
      ),
      WorkoutCustomExercise,
      PrefetchHooks Function()
    >;
typedef $WorkoutOccurrencesCreateCompanionBuilder =
    WorkoutOccurrencesCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $WorkoutOccurrencesUpdateCompanionBuilder =
    WorkoutOccurrencesCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $WorkoutOccurrencesFilterComposer
    extends Composer<_$AppDatabase, WorkoutOccurrences> {
  $WorkoutOccurrencesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutOccurrencesOrderingComposer
    extends Composer<_$AppDatabase, WorkoutOccurrences> {
  $WorkoutOccurrencesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutOccurrencesAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutOccurrences> {
  $WorkoutOccurrencesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $WorkoutOccurrencesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutOccurrences,
          WorkoutOccurrence,
          $WorkoutOccurrencesFilterComposer,
          $WorkoutOccurrencesOrderingComposer,
          $WorkoutOccurrencesAnnotationComposer,
          $WorkoutOccurrencesCreateCompanionBuilder,
          $WorkoutOccurrencesUpdateCompanionBuilder,
          (
            WorkoutOccurrence,
            BaseReferences<
              _$AppDatabase,
              WorkoutOccurrences,
              WorkoutOccurrence
            >,
          ),
          WorkoutOccurrence,
          PrefetchHooks Function()
        > {
  $WorkoutOccurrencesTableManager(_$AppDatabase db, WorkoutOccurrences table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutOccurrencesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutOccurrencesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutOccurrencesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutOccurrencesCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutOccurrencesCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutOccurrences, WorkoutOccurrence>(table),
                  BaseReferences<
                    _$AppDatabase,
                    WorkoutOccurrences,
                    WorkoutOccurrence
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutOccurrencesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutOccurrences,
      WorkoutOccurrence,
      $WorkoutOccurrencesFilterComposer,
      $WorkoutOccurrencesOrderingComposer,
      $WorkoutOccurrencesAnnotationComposer,
      $WorkoutOccurrencesCreateCompanionBuilder,
      $WorkoutOccurrencesUpdateCompanionBuilder,
      (
        WorkoutOccurrence,
        BaseReferences<_$AppDatabase, WorkoutOccurrences, WorkoutOccurrence>,
      ),
      WorkoutOccurrence,
      PrefetchHooks Function()
    >;
typedef $WorkoutSessionsCreateCompanionBuilder =
    WorkoutSessionsCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $WorkoutSessionsUpdateCompanionBuilder =
    WorkoutSessionsCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

final class $WorkoutSessionsReferences
    extends BaseReferences<_$AppDatabase, WorkoutSessions, WorkoutSession> {
  $WorkoutSessionsReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<WorkoutDeviceState, List<WorkoutDeviceStateData>>
  _workoutDeviceStateRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.workoutDeviceState,
        aliasName: 'workout_sessions__id__workout_device_state__session_id',
      );

  $WorkoutDeviceStateProcessedTableManager get workoutDeviceStateRefs {
    final manager = $WorkoutDeviceStateTableManager(
      $_db,
      $_db.workoutDeviceState,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _workoutDeviceStateRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $WorkoutSessionsFilterComposer
    extends Composer<_$AppDatabase, WorkoutSessions> {
  $WorkoutSessionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> workoutDeviceStateRefs(
    Expression<bool> Function($WorkoutDeviceStateFilterComposer f) f,
  ) {
    final $WorkoutDeviceStateFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutDeviceState,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutDeviceStateFilterComposer(
            $db: $db,
            $table: $db.workoutDeviceState,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $WorkoutSessionsOrderingComposer
    extends Composer<_$AppDatabase, WorkoutSessions> {
  $WorkoutSessionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutSessionsAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutSessions> {
  $WorkoutSessionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  Expression<T> workoutDeviceStateRefs<T extends Object>(
    Expression<T> Function($WorkoutDeviceStateAnnotationComposer a) f,
  ) {
    final $WorkoutDeviceStateAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.workoutDeviceState,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutDeviceStateAnnotationComposer(
            $db: $db,
            $table: $db.workoutDeviceState,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $WorkoutSessionsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutSessions,
          WorkoutSession,
          $WorkoutSessionsFilterComposer,
          $WorkoutSessionsOrderingComposer,
          $WorkoutSessionsAnnotationComposer,
          $WorkoutSessionsCreateCompanionBuilder,
          $WorkoutSessionsUpdateCompanionBuilder,
          (WorkoutSession, $WorkoutSessionsReferences),
          WorkoutSession,
          PrefetchHooks Function({bool workoutDeviceStateRefs})
        > {
  $WorkoutSessionsTableManager(_$AppDatabase db, WorkoutSessions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutSessionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutSessionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutSessionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSessionsCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSessionsCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutSessions, WorkoutSession>(table),
                  $WorkoutSessionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({workoutDeviceStateRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (workoutDeviceStateRefs) db.workoutDeviceState,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (workoutDeviceStateRefs)
                    await $_getPrefetchedDataByColumns<
                      WorkoutSession,
                      WorkoutSessions,
                      WorkoutDeviceStateData,
                      WorkoutDeviceState
                    >(
                      currentTable: table,
                      referencedTable: $WorkoutSessionsReferences
                          ._workoutDeviceStateRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $WorkoutSessionsReferences(
                            db,
                            table,
                            p0,
                          ).workoutDeviceStateRefs,
                      currentColumn: 'id',
                      referencedColumn: 'session_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $WorkoutSessionsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutSessions,
      WorkoutSession,
      $WorkoutSessionsFilterComposer,
      $WorkoutSessionsOrderingComposer,
      $WorkoutSessionsAnnotationComposer,
      $WorkoutSessionsCreateCompanionBuilder,
      $WorkoutSessionsUpdateCompanionBuilder,
      (WorkoutSession, $WorkoutSessionsReferences),
      WorkoutSession,
      PrefetchHooks Function({bool workoutDeviceStateRefs})
    >;
typedef $WorkoutSelectionCreateCompanionBuilder =
    WorkoutSelectionCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $WorkoutSelectionUpdateCompanionBuilder =
    WorkoutSelectionCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $WorkoutSelectionFilterComposer
    extends Composer<_$AppDatabase, WorkoutSelection> {
  $WorkoutSelectionFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutSelectionOrderingComposer
    extends Composer<_$AppDatabase, WorkoutSelection> {
  $WorkoutSelectionOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutSelectionAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutSelection> {
  $WorkoutSelectionAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $WorkoutSelectionTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutSelection,
          WorkoutSelectionData,
          $WorkoutSelectionFilterComposer,
          $WorkoutSelectionOrderingComposer,
          $WorkoutSelectionAnnotationComposer,
          $WorkoutSelectionCreateCompanionBuilder,
          $WorkoutSelectionUpdateCompanionBuilder,
          (
            WorkoutSelectionData,
            BaseReferences<
              _$AppDatabase,
              WorkoutSelection,
              WorkoutSelectionData
            >,
          ),
          WorkoutSelectionData,
          PrefetchHooks Function()
        > {
  $WorkoutSelectionTableManager(_$AppDatabase db, WorkoutSelection table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutSelectionFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutSelectionOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutSelectionAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSelectionCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSelectionCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutSelection, WorkoutSelectionData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    WorkoutSelection,
                    WorkoutSelectionData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutSelectionProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutSelection,
      WorkoutSelectionData,
      $WorkoutSelectionFilterComposer,
      $WorkoutSelectionOrderingComposer,
      $WorkoutSelectionAnnotationComposer,
      $WorkoutSelectionCreateCompanionBuilder,
      $WorkoutSelectionUpdateCompanionBuilder,
      (
        WorkoutSelectionData,
        BaseReferences<_$AppDatabase, WorkoutSelection, WorkoutSelectionData>,
      ),
      WorkoutSelectionData,
      PrefetchHooks Function()
    >;
typedef $WorkoutFavoritesCreateCompanionBuilder =
    WorkoutFavoritesCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      required String updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $WorkoutFavoritesUpdateCompanionBuilder =
    WorkoutFavoritesCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> localRevision,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $WorkoutFavoritesFilterComposer
    extends Composer<_$AppDatabase, WorkoutFavorites> {
  $WorkoutFavoritesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutFavoritesOrderingComposer
    extends Composer<_$AppDatabase, WorkoutFavorites> {
  $WorkoutFavoritesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutFavoritesAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutFavorites> {
  $WorkoutFavoritesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $WorkoutFavoritesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutFavorites,
          WorkoutFavorite,
          $WorkoutFavoritesFilterComposer,
          $WorkoutFavoritesOrderingComposer,
          $WorkoutFavoritesAnnotationComposer,
          $WorkoutFavoritesCreateCompanionBuilder,
          $WorkoutFavoritesUpdateCompanionBuilder,
          (
            WorkoutFavorite,
            BaseReferences<_$AppDatabase, WorkoutFavorites, WorkoutFavorite>,
          ),
          WorkoutFavorite,
          PrefetchHooks Function()
        > {
  $WorkoutFavoritesTableManager(_$AppDatabase db, WorkoutFavorites table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutFavoritesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutFavoritesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutFavoritesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutFavoritesCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutFavoritesCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutFavorites, WorkoutFavorite>(table),
                  BaseReferences<
                    _$AppDatabase,
                    WorkoutFavorites,
                    WorkoutFavorite
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutFavoritesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutFavorites,
      WorkoutFavorite,
      $WorkoutFavoritesFilterComposer,
      $WorkoutFavoritesOrderingComposer,
      $WorkoutFavoritesAnnotationComposer,
      $WorkoutFavoritesCreateCompanionBuilder,
      $WorkoutFavoritesUpdateCompanionBuilder,
      (
        WorkoutFavorite,
        BaseReferences<_$AppDatabase, WorkoutFavorites, WorkoutFavorite>,
      ),
      WorkoutFavorite,
      PrefetchHooks Function()
    >;
typedef $WorkoutSetsCreateCompanionBuilder = WorkoutSetsCompanion Function({
  required String id,
  required String sessionId,
  required String exerciseId,
  required int position,
  required String payload,
  required String createdAt,
  required String updatedAt,
  Value<int> localRevision,
  Value<String?> deletedAt,
  Value<int> rowid,
});
typedef $WorkoutSetsUpdateCompanionBuilder = WorkoutSetsCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<String> exerciseId,
  Value<int> position,
  Value<String> payload,
  Value<String> createdAt,
  Value<String> updatedAt,
  Value<int> localRevision,
  Value<String?> deletedAt,
  Value<int> rowid,
});

class $WorkoutSetsFilterComposer extends Composer<_$AppDatabase, WorkoutSets> {
  $WorkoutSetsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutSetsOrderingComposer
    extends Composer<_$AppDatabase, WorkoutSets> {
  $WorkoutSetsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutSetsAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutSets> {
  $WorkoutSetsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sessionId =>
      $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get exerciseId => $composableBuilder(
    column: $table.exerciseId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get localRevision => $composableBuilder(
    column: $table.localRevision,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $WorkoutSetsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutSets,
          WorkoutSet,
          $WorkoutSetsFilterComposer,
          $WorkoutSetsOrderingComposer,
          $WorkoutSetsAnnotationComposer,
          $WorkoutSetsCreateCompanionBuilder,
          $WorkoutSetsUpdateCompanionBuilder,
          (WorkoutSet, BaseReferences<_$AppDatabase, WorkoutSets, WorkoutSet>),
          WorkoutSet,
          PrefetchHooks Function()
        > {
  $WorkoutSetsTableManager(_$AppDatabase db, WorkoutSets table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutSetsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutSetsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutSetsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> exerciseId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSetsCompanion(
                id: id,
                sessionId: sessionId,
                exerciseId: exerciseId,
                position: position,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String exerciseId,
                required int position,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<int> localRevision = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSetsCompanion.insert(
                id: id,
                sessionId: sessionId,
                exerciseId: exerciseId,
                position: position,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                localRevision: localRevision,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutSets, WorkoutSet>(table),
                  BaseReferences<_$AppDatabase, WorkoutSets, WorkoutSet>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutSetsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutSets,
      WorkoutSet,
      $WorkoutSetsFilterComposer,
      $WorkoutSetsOrderingComposer,
      $WorkoutSetsAnnotationComposer,
      $WorkoutSetsCreateCompanionBuilder,
      $WorkoutSetsUpdateCompanionBuilder,
      (WorkoutSet, BaseReferences<_$AppDatabase, WorkoutSets, WorkoutSet>),
      WorkoutSet,
      PrefetchHooks Function()
    >;
typedef $WorkoutDeviceStateCreateCompanionBuilder =
    WorkoutDeviceStateCompanion Function({
      required String sessionId,
      required String payload,
      Value<int> rowid,
    });
typedef $WorkoutDeviceStateUpdateCompanionBuilder =
    WorkoutDeviceStateCompanion Function({
      Value<String> sessionId,
      Value<String> payload,
      Value<int> rowid,
    });

final class $WorkoutDeviceStateReferences
    extends
        BaseReferences<
          _$AppDatabase,
          WorkoutDeviceState,
          WorkoutDeviceStateData
        > {
  $WorkoutDeviceStateReferences(super.$_db, super.$_table, super.$_typedResult);

  static WorkoutSessions _sessionIdTable(_$AppDatabase db) => db.workoutSessions
      .createAlias('workout_device_state__session_id__workout_sessions__id');

  $WorkoutSessionsProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $WorkoutSessionsTableManager(
      $_db,
      $_db.workoutSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $WorkoutDeviceStateFilterComposer
    extends Composer<_$AppDatabase, WorkoutDeviceState> {
  $WorkoutDeviceStateFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  $WorkoutSessionsFilterComposer get sessionId {
    final $WorkoutSessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.workoutSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutSessionsFilterComposer(
            $db: $db,
            $table: $db.workoutSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutDeviceStateOrderingComposer
    extends Composer<_$AppDatabase, WorkoutDeviceState> {
  $WorkoutDeviceStateOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  $WorkoutSessionsOrderingComposer get sessionId {
    final $WorkoutSessionsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.workoutSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutSessionsOrderingComposer(
            $db: $db,
            $table: $db.workoutSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutDeviceStateAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutDeviceState> {
  $WorkoutDeviceStateAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  $WorkoutSessionsAnnotationComposer get sessionId {
    final $WorkoutSessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.workoutSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $WorkoutSessionsAnnotationComposer(
            $db: $db,
            $table: $db.workoutSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $WorkoutDeviceStateTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutDeviceState,
          WorkoutDeviceStateData,
          $WorkoutDeviceStateFilterComposer,
          $WorkoutDeviceStateOrderingComposer,
          $WorkoutDeviceStateAnnotationComposer,
          $WorkoutDeviceStateCreateCompanionBuilder,
          $WorkoutDeviceStateUpdateCompanionBuilder,
          (WorkoutDeviceStateData, $WorkoutDeviceStateReferences),
          WorkoutDeviceStateData,
          PrefetchHooks Function({bool sessionId})
        > {
  $WorkoutDeviceStateTableManager(_$AppDatabase db, WorkoutDeviceState table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutDeviceStateFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutDeviceStateOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutDeviceStateAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutDeviceStateCompanion(
                sessionId: sessionId,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => WorkoutDeviceStateCompanion.insert(
                sessionId: sessionId,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutDeviceState, WorkoutDeviceStateData>(
                    table,
                  ),
                  $WorkoutDeviceStateReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $WorkoutDeviceStateReferences
                            ._sessionIdTable(db),
                        referencedColumn: $WorkoutDeviceStateReferences
                            ._sessionIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $WorkoutDeviceStateProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutDeviceState,
      WorkoutDeviceStateData,
      $WorkoutDeviceStateFilterComposer,
      $WorkoutDeviceStateOrderingComposer,
      $WorkoutDeviceStateAnnotationComposer,
      $WorkoutDeviceStateCreateCompanionBuilder,
      $WorkoutDeviceStateUpdateCompanionBuilder,
      (WorkoutDeviceStateData, $WorkoutDeviceStateReferences),
      WorkoutDeviceStateData,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $WorkoutSetupCreateCompanionBuilder = WorkoutSetupCompanion Function({
  required String id,
  required String payload,
  Value<int> rowid,
});
typedef $WorkoutSetupUpdateCompanionBuilder = WorkoutSetupCompanion Function({
  Value<String> id,
  Value<String> payload,
  Value<int> rowid,
});

class $WorkoutSetupFilterComposer
    extends Composer<_$AppDatabase, WorkoutSetup> {
  $WorkoutSetupFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutSetupOrderingComposer
    extends Composer<_$AppDatabase, WorkoutSetup> {
  $WorkoutSetupOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutSetupAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutSetup> {
  $WorkoutSetupAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $WorkoutSetupTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutSetup,
          WorkoutSetupData,
          $WorkoutSetupFilterComposer,
          $WorkoutSetupOrderingComposer,
          $WorkoutSetupAnnotationComposer,
          $WorkoutSetupCreateCompanionBuilder,
          $WorkoutSetupUpdateCompanionBuilder,
          (
            WorkoutSetupData,
            BaseReferences<_$AppDatabase, WorkoutSetup, WorkoutSetupData>,
          ),
          WorkoutSetupData,
          PrefetchHooks Function()
        > {
  $WorkoutSetupTableManager(_$AppDatabase db, WorkoutSetup table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutSetupFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutSetupOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutSetupAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> payload = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => WorkoutSetupCompanion(id: id, payload: payload, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => WorkoutSetupCompanion.insert(
                id: id,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutSetup, WorkoutSetupData>(table),
                  BaseReferences<_$AppDatabase, WorkoutSetup, WorkoutSetupData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutSetupProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutSetup,
      WorkoutSetupData,
      $WorkoutSetupFilterComposer,
      $WorkoutSetupOrderingComposer,
      $WorkoutSetupAnnotationComposer,
      $WorkoutSetupCreateCompanionBuilder,
      $WorkoutSetupUpdateCompanionBuilder,
      (
        WorkoutSetupData,
        BaseReferences<_$AppDatabase, WorkoutSetup, WorkoutSetupData>,
      ),
      WorkoutSetupData,
      PrefetchHooks Function()
    >;
typedef $WorkoutRestPreferencesCreateCompanionBuilder =
    WorkoutRestPreferencesCompanion Function({
      required String id,
      required String payload,
      Value<int> rowid,
    });
typedef $WorkoutRestPreferencesUpdateCompanionBuilder =
    WorkoutRestPreferencesCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<int> rowid,
    });

class $WorkoutRestPreferencesFilterComposer
    extends Composer<_$AppDatabase, WorkoutRestPreferences> {
  $WorkoutRestPreferencesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $WorkoutRestPreferencesOrderingComposer
    extends Composer<_$AppDatabase, WorkoutRestPreferences> {
  $WorkoutRestPreferencesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $WorkoutRestPreferencesAnnotationComposer
    extends Composer<_$AppDatabase, WorkoutRestPreferences> {
  $WorkoutRestPreferencesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $WorkoutRestPreferencesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          WorkoutRestPreferences,
          WorkoutRestPreference,
          $WorkoutRestPreferencesFilterComposer,
          $WorkoutRestPreferencesOrderingComposer,
          $WorkoutRestPreferencesAnnotationComposer,
          $WorkoutRestPreferencesCreateCompanionBuilder,
          $WorkoutRestPreferencesUpdateCompanionBuilder,
          (
            WorkoutRestPreference,
            BaseReferences<
              _$AppDatabase,
              WorkoutRestPreferences,
              WorkoutRestPreference
            >,
          ),
          WorkoutRestPreference,
          PrefetchHooks Function()
        > {
  $WorkoutRestPreferencesTableManager(
    _$AppDatabase db,
    WorkoutRestPreferences table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $WorkoutRestPreferencesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $WorkoutRestPreferencesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $WorkoutRestPreferencesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorkoutRestPreferencesCompanion(
                id: id,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => WorkoutRestPreferencesCompanion.insert(
                id: id,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<WorkoutRestPreferences, WorkoutRestPreference>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    WorkoutRestPreferences,
                    WorkoutRestPreference
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $WorkoutRestPreferencesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      WorkoutRestPreferences,
      WorkoutRestPreference,
      $WorkoutRestPreferencesFilterComposer,
      $WorkoutRestPreferencesOrderingComposer,
      $WorkoutRestPreferencesAnnotationComposer,
      $WorkoutRestPreferencesCreateCompanionBuilder,
      $WorkoutRestPreferencesUpdateCompanionBuilder,
      (
        WorkoutRestPreference,
        BaseReferences<
          _$AppDatabase,
          WorkoutRestPreferences,
          WorkoutRestPreference
        >,
      ),
      WorkoutRestPreference,
      PrefetchHooks Function()
    >;
typedef $ProgressEntriesCreateCompanionBuilder =
    ProgressEntriesCompanion Function({
      required String id,
      required String payload,
      required String createdAt,
      required String updatedAt,
      Value<String?> deletedAt,
      Value<int> rowid,
    });
typedef $ProgressEntriesUpdateCompanionBuilder =
    ProgressEntriesCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<String?> deletedAt,
      Value<int> rowid,
    });

class $ProgressEntriesFilterComposer
    extends Composer<_$AppDatabase, ProgressEntries> {
  $ProgressEntriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $ProgressEntriesOrderingComposer
    extends Composer<_$AppDatabase, ProgressEntries> {
  $ProgressEntriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $ProgressEntriesAnnotationComposer
    extends Composer<_$AppDatabase, ProgressEntries> {
  $ProgressEntriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $ProgressEntriesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          ProgressEntries,
          ProgressEntry,
          $ProgressEntriesFilterComposer,
          $ProgressEntriesOrderingComposer,
          $ProgressEntriesAnnotationComposer,
          $ProgressEntriesCreateCompanionBuilder,
          $ProgressEntriesUpdateCompanionBuilder,
          (
            ProgressEntry,
            BaseReferences<_$AppDatabase, ProgressEntries, ProgressEntry>,
          ),
          ProgressEntry,
          PrefetchHooks Function()
        > {
  $ProgressEntriesTableManager(_$AppDatabase db, ProgressEntries table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ProgressEntriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ProgressEntriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ProgressEntriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProgressEntriesCompanion(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                required String createdAt,
                required String updatedAt,
                Value<String?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProgressEntriesCompanion.insert(
                id: id,
                payload: payload,
                createdAt: createdAt,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ProgressEntries, ProgressEntry>(table),
                  BaseReferences<_$AppDatabase, ProgressEntries, ProgressEntry>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $ProgressEntriesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      ProgressEntries,
      ProgressEntry,
      $ProgressEntriesFilterComposer,
      $ProgressEntriesOrderingComposer,
      $ProgressEntriesAnnotationComposer,
      $ProgressEntriesCreateCompanionBuilder,
      $ProgressEntriesUpdateCompanionBuilder,
      (
        ProgressEntry,
        BaseReferences<_$AppDatabase, ProgressEntries, ProgressEntry>,
      ),
      ProgressEntry,
      PrefetchHooks Function()
    >;
typedef $AssistantOperationsCreateCompanionBuilder =
    AssistantOperationsCompanion Function({
      required String id,
      required String accountId,
      required String tool,
      required String requestJson,
      required String resultJson,
      required String state,
      required String createdAt,
      Value<int> rowid,
    });
typedef $AssistantOperationsUpdateCompanionBuilder =
    AssistantOperationsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String> tool,
      Value<String> requestJson,
      Value<String> resultJson,
      Value<String> state,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $AssistantOperationsReferences
    extends
        BaseReferences<_$AppDatabase, AssistantOperations, AssistantOperation> {
  $AssistantOperationsReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static LocalProfiles _accountIdTable(_$AppDatabase db) => db.localProfiles
      .createAlias('assistant_operations__account_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $AssistantOperationsFilterComposer
    extends Composer<_$AppDatabase, AssistantOperations> {
  $AssistantOperationsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tool => $composableBuilder(
    column: $table.tool,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get accountId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AssistantOperationsOrderingComposer
    extends Composer<_$AppDatabase, AssistantOperations> {
  $AssistantOperationsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tool => $composableBuilder(
    column: $table.tool,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get accountId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AssistantOperationsAnnotationComposer
    extends Composer<_$AppDatabase, AssistantOperations> {
  $AssistantOperationsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get tool =>
      $composableBuilder(column: $table.tool, builder: (column) => column);

  GeneratedColumn<String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get resultJson => $composableBuilder(
    column: $table.resultJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $LocalProfilesAnnotationComposer get accountId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AssistantOperationsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          AssistantOperations,
          AssistantOperation,
          $AssistantOperationsFilterComposer,
          $AssistantOperationsOrderingComposer,
          $AssistantOperationsAnnotationComposer,
          $AssistantOperationsCreateCompanionBuilder,
          $AssistantOperationsUpdateCompanionBuilder,
          (AssistantOperation, $AssistantOperationsReferences),
          AssistantOperation,
          PrefetchHooks Function({bool accountId})
        > {
  $AssistantOperationsTableManager(_$AppDatabase db, AssistantOperations table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AssistantOperationsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AssistantOperationsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AssistantOperationsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> tool = const Value.absent(),
                Value<String> requestJson = const Value.absent(),
                Value<String> resultJson = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssistantOperationsCompanion(
                id: id,
                accountId: accountId,
                tool: tool,
                requestJson: requestJson,
                resultJson: resultJson,
                state: state,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String tool,
                required String requestJson,
                required String resultJson,
                required String state,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => AssistantOperationsCompanion.insert(
                id: id,
                accountId: accountId,
                tool: tool,
                requestJson: requestJson,
                resultJson: resultJson,
                state: state,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<AssistantOperations, AssistantOperation>(table),
                  $AssistantOperationsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $AssistantOperationsReferences
                            ._accountIdTable(db),
                        referencedColumn: $AssistantOperationsReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $AssistantOperationsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      AssistantOperations,
      AssistantOperation,
      $AssistantOperationsFilterComposer,
      $AssistantOperationsOrderingComposer,
      $AssistantOperationsAnnotationComposer,
      $AssistantOperationsCreateCompanionBuilder,
      $AssistantOperationsUpdateCompanionBuilder,
      (AssistantOperation, $AssistantOperationsReferences),
      AssistantOperation,
      PrefetchHooks Function({bool accountId})
    >;
typedef $AssistantThreadsCreateCompanionBuilder =
    AssistantThreadsCompanion Function({
      required String id,
      required String accountId,
      required String title,
      Value<String> preview,
      required String messagesJson,
      required String itemsJson,
      Value<String> pendingNotesJson,
      Value<int> messageCount,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $AssistantThreadsUpdateCompanionBuilder =
    AssistantThreadsCompanion Function({
      Value<String> id,
      Value<String> accountId,
      Value<String> title,
      Value<String> preview,
      Value<String> messagesJson,
      Value<String> itemsJson,
      Value<String> pendingNotesJson,
      Value<int> messageCount,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $AssistantThreadsReferences
    extends BaseReferences<_$AppDatabase, AssistantThreads, AssistantThread> {
  $AssistantThreadsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalProfiles _accountIdTable(_$AppDatabase db) => db.localProfiles
      .createAlias('assistant_threads__account_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<AssistantThreadPhotos, List<AssistantThreadPhoto>>
  _assistantThreadPhotosRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.assistantThreadPhotos,
        aliasName: 'assistant_threads__id__assistant_thread_photos__thread_id',
      );

  $AssistantThreadPhotosProcessedTableManager get assistantThreadPhotosRefs {
    final manager = $AssistantThreadPhotosTableManager(
      $_db,
      $_db.assistantThreadPhotos,
    ).filter((f) => f.threadId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _assistantThreadPhotosRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $AssistantThreadsFilterComposer
    extends Composer<_$AppDatabase, AssistantThreads> {
  $AssistantThreadsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get preview => $composableBuilder(
    column: $table.preview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get messagesJson => $composableBuilder(
    column: $table.messagesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pendingNotesJson => $composableBuilder(
    column: $table.pendingNotesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get messageCount => $composableBuilder(
    column: $table.messageCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $LocalProfilesFilterComposer get accountId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> assistantThreadPhotosRefs(
    Expression<bool> Function($AssistantThreadPhotosFilterComposer f) f,
  ) {
    final $AssistantThreadPhotosFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.assistantThreadPhotos,
      getReferencedColumn: (t) => t.threadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadPhotosFilterComposer(
            $db: $db,
            $table: $db.assistantThreadPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $AssistantThreadsOrderingComposer
    extends Composer<_$AppDatabase, AssistantThreads> {
  $AssistantThreadsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preview => $composableBuilder(
    column: $table.preview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get messagesJson => $composableBuilder(
    column: $table.messagesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pendingNotesJson => $composableBuilder(
    column: $table.pendingNotesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get messageCount => $composableBuilder(
    column: $table.messageCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalProfilesOrderingComposer get accountId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AssistantThreadsAnnotationComposer
    extends Composer<_$AppDatabase, AssistantThreads> {
  $AssistantThreadsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get preview =>
      $composableBuilder(column: $table.preview, builder: (column) => column);

  GeneratedColumn<String> get messagesJson => $composableBuilder(
    column: $table.messagesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemsJson =>
      $composableBuilder(column: $table.itemsJson, builder: (column) => column);

  GeneratedColumn<String> get pendingNotesJson => $composableBuilder(
    column: $table.pendingNotesJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get messageCount => $composableBuilder(
    column: $table.messageCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $LocalProfilesAnnotationComposer get accountId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> assistantThreadPhotosRefs<T extends Object>(
    Expression<T> Function($AssistantThreadPhotosAnnotationComposer a) f,
  ) {
    final $AssistantThreadPhotosAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.assistantThreadPhotos,
      getReferencedColumn: (t) => t.threadId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadPhotosAnnotationComposer(
            $db: $db,
            $table: $db.assistantThreadPhotos,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $AssistantThreadsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          AssistantThreads,
          AssistantThread,
          $AssistantThreadsFilterComposer,
          $AssistantThreadsOrderingComposer,
          $AssistantThreadsAnnotationComposer,
          $AssistantThreadsCreateCompanionBuilder,
          $AssistantThreadsUpdateCompanionBuilder,
          (AssistantThread, $AssistantThreadsReferences),
          AssistantThread,
          PrefetchHooks Function({
            bool accountId,
            bool assistantThreadPhotosRefs,
          })
        > {
  $AssistantThreadsTableManager(_$AppDatabase db, AssistantThreads table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AssistantThreadsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AssistantThreadsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AssistantThreadsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> preview = const Value.absent(),
                Value<String> messagesJson = const Value.absent(),
                Value<String> itemsJson = const Value.absent(),
                Value<String> pendingNotesJson = const Value.absent(),
                Value<int> messageCount = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssistantThreadsCompanion(
                id: id,
                accountId: accountId,
                title: title,
                preview: preview,
                messagesJson: messagesJson,
                itemsJson: itemsJson,
                pendingNotesJson: pendingNotesJson,
                messageCount: messageCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String accountId,
                required String title,
                Value<String> preview = const Value.absent(),
                required String messagesJson,
                required String itemsJson,
                Value<String> pendingNotesJson = const Value.absent(),
                Value<int> messageCount = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => AssistantThreadsCompanion.insert(
                id: id,
                accountId: accountId,
                title: title,
                preview: preview,
                messagesJson: messagesJson,
                itemsJson: itemsJson,
                pendingNotesJson: pendingNotesJson,
                messageCount: messageCount,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<AssistantThreads, AssistantThread>(table),
                  $AssistantThreadsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({accountId = false, assistantThreadPhotosRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (assistantThreadPhotosRefs) db.assistantThreadPhotos,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (accountId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.accountId,
                            referencedTable: $AssistantThreadsReferences
                                ._accountIdTable(db),
                            referencedColumn: $AssistantThreadsReferences
                                ._accountIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (assistantThreadPhotosRefs)
                        await $_getPrefetchedDataByColumns<
                          AssistantThread,
                          AssistantThreads,
                          AssistantThreadPhoto,
                          AssistantThreadPhotos
                        >(
                          currentTable: table,
                          referencedTable: $AssistantThreadsReferences
                              ._assistantThreadPhotosRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $AssistantThreadsReferences(
                                db,
                                table,
                                p0,
                              ).assistantThreadPhotosRefs,
                          currentColumn: 'id',
                          referencedColumn: 'thread_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $AssistantThreadsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      AssistantThreads,
      AssistantThread,
      $AssistantThreadsFilterComposer,
      $AssistantThreadsOrderingComposer,
      $AssistantThreadsAnnotationComposer,
      $AssistantThreadsCreateCompanionBuilder,
      $AssistantThreadsUpdateCompanionBuilder,
      (AssistantThread, $AssistantThreadsReferences),
      AssistantThread,
      PrefetchHooks Function({bool accountId, bool assistantThreadPhotosRefs})
    >;
typedef $AssistantThreadPhotosCreateCompanionBuilder =
    AssistantThreadPhotosCompanion Function({
      required String id,
      required String threadId,
      required String accountId,
      required String mime,
      required Uint8List bytes,
      required String createdAt,
      Value<int> rowid,
    });
typedef $AssistantThreadPhotosUpdateCompanionBuilder =
    AssistantThreadPhotosCompanion Function({
      Value<String> id,
      Value<String> threadId,
      Value<String> accountId,
      Value<String> mime,
      Value<Uint8List> bytes,
      Value<String> createdAt,
      Value<int> rowid,
    });

final class $AssistantThreadPhotosReferences
    extends
        BaseReferences<
          _$AppDatabase,
          AssistantThreadPhotos,
          AssistantThreadPhoto
        > {
  $AssistantThreadPhotosReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static AssistantThreads _threadIdTable(_$AppDatabase db) => db
      .assistantThreads
      .createAlias('assistant_thread_photos__thread_id__assistant_threads__id');

  $AssistantThreadsProcessedTableManager get threadId {
    final $_column = $_itemColumn<String>('thread_id')!;

    final manager = $AssistantThreadsTableManager(
      $_db,
      $_db.assistantThreads,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_threadIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static LocalProfiles _accountIdTable(_$AppDatabase db) => db.localProfiles
      .createAlias('assistant_thread_photos__account_id__local_profiles__id');

  $LocalProfilesProcessedTableManager get accountId {
    final $_column = $_itemColumn<String>('account_id')!;

    final manager = $LocalProfilesTableManager(
      $_db,
      $_db.localProfiles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $AssistantThreadPhotosFilterComposer
    extends Composer<_$AppDatabase, AssistantThreadPhotos> {
  $AssistantThreadPhotosFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $AssistantThreadsFilterComposer get threadId {
    final $AssistantThreadsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.threadId,
      referencedTable: $db.assistantThreads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadsFilterComposer(
            $db: $db,
            $table: $db.assistantThreads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $LocalProfilesFilterComposer get accountId {
    final $LocalProfilesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesFilterComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AssistantThreadPhotosOrderingComposer
    extends Composer<_$AppDatabase, AssistantThreadPhotos> {
  $AssistantThreadPhotosOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mime => $composableBuilder(
    column: $table.mime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $AssistantThreadsOrderingComposer get threadId {
    final $AssistantThreadsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.threadId,
      referencedTable: $db.assistantThreads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadsOrderingComposer(
            $db: $db,
            $table: $db.assistantThreads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $LocalProfilesOrderingComposer get accountId {
    final $LocalProfilesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesOrderingComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AssistantThreadPhotosAnnotationComposer
    extends Composer<_$AppDatabase, AssistantThreadPhotos> {
  $AssistantThreadPhotosAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mime =>
      $composableBuilder(column: $table.mime, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $AssistantThreadsAnnotationComposer get threadId {
    final $AssistantThreadsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.threadId,
      referencedTable: $db.assistantThreads,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AssistantThreadsAnnotationComposer(
            $db: $db,
            $table: $db.assistantThreads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $LocalProfilesAnnotationComposer get accountId {
    final $LocalProfilesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.localProfiles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalProfilesAnnotationComposer(
            $db: $db,
            $table: $db.localProfiles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $AssistantThreadPhotosTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          AssistantThreadPhotos,
          AssistantThreadPhoto,
          $AssistantThreadPhotosFilterComposer,
          $AssistantThreadPhotosOrderingComposer,
          $AssistantThreadPhotosAnnotationComposer,
          $AssistantThreadPhotosCreateCompanionBuilder,
          $AssistantThreadPhotosUpdateCompanionBuilder,
          (AssistantThreadPhoto, $AssistantThreadPhotosReferences),
          AssistantThreadPhoto,
          PrefetchHooks Function({bool threadId, bool accountId})
        > {
  $AssistantThreadPhotosTableManager(
    _$AppDatabase db,
    AssistantThreadPhotos table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AssistantThreadPhotosFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AssistantThreadPhotosOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AssistantThreadPhotosAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> threadId = const Value.absent(),
                Value<String> accountId = const Value.absent(),
                Value<String> mime = const Value.absent(),
                Value<Uint8List> bytes = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AssistantThreadPhotosCompanion(
                id: id,
                threadId: threadId,
                accountId: accountId,
                mime: mime,
                bytes: bytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String threadId,
                required String accountId,
                required String mime,
                required Uint8List bytes,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => AssistantThreadPhotosCompanion.insert(
                id: id,
                threadId: threadId,
                accountId: accountId,
                mime: mime,
                bytes: bytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<AssistantThreadPhotos, AssistantThreadPhoto>(
                    table,
                  ),
                  $AssistantThreadPhotosReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({threadId = false, accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (threadId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.threadId,
                        referencedTable: $AssistantThreadPhotosReferences
                            ._threadIdTable(db),
                        referencedColumn: $AssistantThreadPhotosReferences
                            ._threadIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $AssistantThreadPhotosReferences
                            ._accountIdTable(db),
                        referencedColumn: $AssistantThreadPhotosReferences
                            ._accountIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $AssistantThreadPhotosProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      AssistantThreadPhotos,
      AssistantThreadPhoto,
      $AssistantThreadPhotosFilterComposer,
      $AssistantThreadPhotosOrderingComposer,
      $AssistantThreadPhotosAnnotationComposer,
      $AssistantThreadPhotosCreateCompanionBuilder,
      $AssistantThreadPhotosUpdateCompanionBuilder,
      (AssistantThreadPhoto, $AssistantThreadPhotosReferences),
      AssistantThreadPhoto,
      PrefetchHooks Function({bool threadId, bool accountId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $NutritionProductsTableManager get nutritionProducts =>
      $NutritionProductsTableManager(_db, _db.nutritionProducts);
  $NutritionFavoritesTableManager get nutritionFavorites =>
      $NutritionFavoritesTableManager(_db, _db.nutritionFavorites);
  $NutritionRecentTableManager get nutritionRecent =>
      $NutritionRecentTableManager(_db, _db.nutritionRecent);
  $NutritionDiaryEntriesTableManager get nutritionDiaryEntries =>
      $NutritionDiaryEntriesTableManager(_db, _db.nutritionDiaryEntries);
  $NutritionWaterEntriesTableManager get nutritionWaterEntries =>
      $NutritionWaterEntriesTableManager(_db, _db.nutritionWaterEntries);
  $NutritionTargetsTableManager get nutritionTargets =>
      $NutritionTargetsTableManager(_db, _db.nutritionTargets);
  $NutritionRecipesTableManager get nutritionRecipes =>
      $NutritionRecipesTableManager(_db, _db.nutritionRecipes);
  $NutritionProductPhotosTableManager get nutritionProductPhotos =>
      $NutritionProductPhotosTableManager(_db, _db.nutritionProductPhotos);
  $LocalProfilesTableManager get localProfiles =>
      $LocalProfilesTableManager(_db, _db.localProfiles);
  $DiaryPreferencesTableManager get diaryPreferences =>
      $DiaryPreferencesTableManager(_db, _db.diaryPreferences);
  $WorkoutProgramsTableManager get workoutPrograms =>
      $WorkoutProgramsTableManager(_db, _db.workoutPrograms);
  $WorkoutCustomExercisesTableManager get workoutCustomExercises =>
      $WorkoutCustomExercisesTableManager(_db, _db.workoutCustomExercises);
  $WorkoutOccurrencesTableManager get workoutOccurrences =>
      $WorkoutOccurrencesTableManager(_db, _db.workoutOccurrences);
  $WorkoutSessionsTableManager get workoutSessions =>
      $WorkoutSessionsTableManager(_db, _db.workoutSessions);
  $WorkoutSelectionTableManager get workoutSelection =>
      $WorkoutSelectionTableManager(_db, _db.workoutSelection);
  $WorkoutFavoritesTableManager get workoutFavorites =>
      $WorkoutFavoritesTableManager(_db, _db.workoutFavorites);
  $WorkoutSetsTableManager get workoutSets =>
      $WorkoutSetsTableManager(_db, _db.workoutSets);
  $WorkoutDeviceStateTableManager get workoutDeviceState =>
      $WorkoutDeviceStateTableManager(_db, _db.workoutDeviceState);
  $WorkoutSetupTableManager get workoutSetup =>
      $WorkoutSetupTableManager(_db, _db.workoutSetup);
  $WorkoutRestPreferencesTableManager get workoutRestPreferences =>
      $WorkoutRestPreferencesTableManager(_db, _db.workoutRestPreferences);
  $ProgressEntriesTableManager get progressEntries =>
      $ProgressEntriesTableManager(_db, _db.progressEntries);
  $AssistantOperationsTableManager get assistantOperations =>
      $AssistantOperationsTableManager(_db, _db.assistantOperations);
  $AssistantThreadsTableManager get assistantThreads =>
      $AssistantThreadsTableManager(_db, _db.assistantThreads);
  $AssistantThreadPhotosTableManager get assistantThreadPhotos =>
      $AssistantThreadPhotosTableManager(_db, _db.assistantThreadPhotos);
}
