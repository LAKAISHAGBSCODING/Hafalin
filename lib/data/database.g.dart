// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CoursesTable extends Courses with TableInfo<$CoursesTable, Course> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CoursesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customCharsMeta = const VerificationMeta(
    'customChars',
  );
  @override
  late final GeneratedColumn<String> customChars = GeneratedColumn<String>(
    'custom_chars',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastOpenedAtMeta = const VerificationMeta(
    'lastOpenedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastOpenedAt = GeneratedColumn<DateTime>(
    'last_opened_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    language,
    customChars,
    createdAt,
    lastOpenedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'courses';
  @override
  VerificationContext validateIntegrity(
    Insertable<Course> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('custom_chars')) {
      context.handle(
        _customCharsMeta,
        customChars.isAcceptableOrUnknown(
          data['custom_chars']!,
          _customCharsMeta,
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
    if (data.containsKey('last_opened_at')) {
      context.handle(
        _lastOpenedAtMeta,
        lastOpenedAt.isAcceptableOrUnknown(
          data['last_opened_at']!,
          _lastOpenedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Course map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Course(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      customChars: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_chars'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      lastOpenedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_opened_at'],
      ),
    );
  }

  @override
  $CoursesTable createAlias(String alias) {
    return $CoursesTable(attachedDatabase, alias);
  }
}

class Course extends DataClass implements Insertable<Course> {
  final int id;
  final String name;
  final String language;

  /// Huruf khusus isian pengguna untuk bahasa "Lainnya".
  final String customChars;
  final DateTime createdAt;
  final DateTime? lastOpenedAt;
  const Course({
    required this.id,
    required this.name,
    required this.language,
    required this.customChars,
    required this.createdAt,
    this.lastOpenedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['language'] = Variable<String>(language);
    map['custom_chars'] = Variable<String>(customChars);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || lastOpenedAt != null) {
      map['last_opened_at'] = Variable<DateTime>(lastOpenedAt);
    }
    return map;
  }

  CoursesCompanion toCompanion(bool nullToAbsent) {
    return CoursesCompanion(
      id: Value(id),
      name: Value(name),
      language: Value(language),
      customChars: Value(customChars),
      createdAt: Value(createdAt),
      lastOpenedAt: lastOpenedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpenedAt),
    );
  }

  factory Course.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Course(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      language: serializer.fromJson<String>(json['language']),
      customChars: serializer.fromJson<String>(json['customChars']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      lastOpenedAt: serializer.fromJson<DateTime?>(json['lastOpenedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'language': serializer.toJson<String>(language),
      'customChars': serializer.toJson<String>(customChars),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'lastOpenedAt': serializer.toJson<DateTime?>(lastOpenedAt),
    };
  }

  Course copyWith({
    int? id,
    String? name,
    String? language,
    String? customChars,
    DateTime? createdAt,
    Value<DateTime?> lastOpenedAt = const Value.absent(),
  }) => Course(
    id: id ?? this.id,
    name: name ?? this.name,
    language: language ?? this.language,
    customChars: customChars ?? this.customChars,
    createdAt: createdAt ?? this.createdAt,
    lastOpenedAt: lastOpenedAt.present ? lastOpenedAt.value : this.lastOpenedAt,
  );
  Course copyWithCompanion(CoursesCompanion data) {
    return Course(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      language: data.language.present ? data.language.value : this.language,
      customChars: data.customChars.present
          ? data.customChars.value
          : this.customChars,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastOpenedAt: data.lastOpenedAt.present
          ? data.lastOpenedAt.value
          : this.lastOpenedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Course(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('language: $language, ')
          ..write('customChars: $customChars, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastOpenedAt: $lastOpenedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, language, customChars, createdAt, lastOpenedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Course &&
          other.id == this.id &&
          other.name == this.name &&
          other.language == this.language &&
          other.customChars == this.customChars &&
          other.createdAt == this.createdAt &&
          other.lastOpenedAt == this.lastOpenedAt);
}

class CoursesCompanion extends UpdateCompanion<Course> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> language;
  final Value<String> customChars;
  final Value<DateTime> createdAt;
  final Value<DateTime?> lastOpenedAt;
  const CoursesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.language = const Value.absent(),
    this.customChars = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastOpenedAt = const Value.absent(),
  });
  CoursesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String language,
    this.customChars = const Value.absent(),
    required DateTime createdAt,
    this.lastOpenedAt = const Value.absent(),
  }) : name = Value(name),
       language = Value(language),
       createdAt = Value(createdAt);
  static Insertable<Course> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? language,
    Expression<String>? customChars,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastOpenedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (language != null) 'language': language,
      if (customChars != null) 'custom_chars': customChars,
      if (createdAt != null) 'created_at': createdAt,
      if (lastOpenedAt != null) 'last_opened_at': lastOpenedAt,
    });
  }

  CoursesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? language,
    Value<String>? customChars,
    Value<DateTime>? createdAt,
    Value<DateTime?>? lastOpenedAt,
  }) {
    return CoursesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      language: language ?? this.language,
      customChars: customChars ?? this.customChars,
      createdAt: createdAt ?? this.createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (customChars.present) {
      map['custom_chars'] = Variable<String>(customChars.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastOpenedAt.present) {
      map['last_opened_at'] = Variable<DateTime>(lastOpenedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CoursesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('language: $language, ')
          ..write('customChars: $customChars, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastOpenedAt: $lastOpenedAt')
          ..write(')'))
        .toString();
  }
}

class $WordsTable extends Words with TableInfo<$WordsTable, Word> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES courses (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fileOrderMeta = const VerificationMeta(
    'fileOrder',
  );
  @override
  late final GeneratedColumn<int> fileOrder = GeneratedColumn<int>(
    'file_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _indonesianMeta = const VerificationMeta(
    'indonesian',
  );
  @override
  late final GeneratedColumn<String> indonesian = GeneratedColumn<String>(
    'indonesian',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _foreignMeta = const VerificationMeta(
    'foreign',
  );
  @override
  late final GeneratedColumn<String> foreign = GeneratedColumn<String>(
    'foreign_word',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readingMeta = const VerificationMeta(
    'reading',
  );
  @override
  late final GeneratedColumn<String> reading = GeneratedColumn<String>(
    'reading',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _exampleMeta = const VerificationMeta(
    'example',
  );
  @override
  late final GeneratedColumn<String> example = GeneratedColumn<String>(
    'example',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _exampleMeaningMeta = const VerificationMeta(
    'exampleMeaning',
  );
  @override
  late final GeneratedColumn<String> exampleMeaning = GeneratedColumn<String>(
    'example_meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _mnemonicMeta = const VerificationMeta(
    'mnemonic',
  );
  @override
  late final GeneratedColumn<String> mnemonic = GeneratedColumn<String>(
    'mnemonic',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _starredMeta = const VerificationMeta(
    'starred',
  );
  @override
  late final GeneratedColumn<bool> starred = GeneratedColumn<bool>(
    'starred',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("starred" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _memorizedMeta = const VerificationMeta(
    'memorized',
  );
  @override
  late final GeneratedColumn<bool> memorized = GeneratedColumn<bool>(
    'memorized',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("memorized" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<int> level = GeneratedColumn<int>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _memorizedAtMeta = const VerificationMeta(
    'memorizedAt',
  );
  @override
  late final GeneratedColumn<DateTime> memorizedAt = GeneratedColumn<DateTime>(
    'memorized_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastReviewedAtMeta = const VerificationMeta(
    'lastReviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastReviewedAt =
      GeneratedColumn<DateTime>(
        'last_reviewed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _nextReviewAtMeta = const VerificationMeta(
    'nextReviewAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextReviewAt = GeneratedColumn<DateTime>(
    'next_review_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    courseId,
    fileOrder,
    indonesian,
    foreign,
    reading,
    example,
    exampleMeaning,
    mnemonic,
    note,
    category,
    starred,
    memorized,
    level,
    memorizedAt,
    lastReviewedAt,
    nextReviewAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'words';
  @override
  VerificationContext validateIntegrity(
    Insertable<Word> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_courseIdMeta);
    }
    if (data.containsKey('file_order')) {
      context.handle(
        _fileOrderMeta,
        fileOrder.isAcceptableOrUnknown(data['file_order']!, _fileOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_fileOrderMeta);
    }
    if (data.containsKey('indonesian')) {
      context.handle(
        _indonesianMeta,
        indonesian.isAcceptableOrUnknown(data['indonesian']!, _indonesianMeta),
      );
    } else if (isInserting) {
      context.missing(_indonesianMeta);
    }
    if (data.containsKey('foreign_word')) {
      context.handle(
        _foreignMeta,
        foreign.isAcceptableOrUnknown(data['foreign_word']!, _foreignMeta),
      );
    } else if (isInserting) {
      context.missing(_foreignMeta);
    }
    if (data.containsKey('reading')) {
      context.handle(
        _readingMeta,
        reading.isAcceptableOrUnknown(data['reading']!, _readingMeta),
      );
    }
    if (data.containsKey('example')) {
      context.handle(
        _exampleMeta,
        example.isAcceptableOrUnknown(data['example']!, _exampleMeta),
      );
    }
    if (data.containsKey('example_meaning')) {
      context.handle(
        _exampleMeaningMeta,
        exampleMeaning.isAcceptableOrUnknown(
          data['example_meaning']!,
          _exampleMeaningMeta,
        ),
      );
    }
    if (data.containsKey('mnemonic')) {
      context.handle(
        _mnemonicMeta,
        mnemonic.isAcceptableOrUnknown(data['mnemonic']!, _mnemonicMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('starred')) {
      context.handle(
        _starredMeta,
        starred.isAcceptableOrUnknown(data['starred']!, _starredMeta),
      );
    }
    if (data.containsKey('memorized')) {
      context.handle(
        _memorizedMeta,
        memorized.isAcceptableOrUnknown(data['memorized']!, _memorizedMeta),
      );
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    }
    if (data.containsKey('memorized_at')) {
      context.handle(
        _memorizedAtMeta,
        memorizedAt.isAcceptableOrUnknown(
          data['memorized_at']!,
          _memorizedAtMeta,
        ),
      );
    }
    if (data.containsKey('last_reviewed_at')) {
      context.handle(
        _lastReviewedAtMeta,
        lastReviewedAt.isAcceptableOrUnknown(
          data['last_reviewed_at']!,
          _lastReviewedAtMeta,
        ),
      );
    }
    if (data.containsKey('next_review_at')) {
      context.handle(
        _nextReviewAtMeta,
        nextReviewAt.isAcceptableOrUnknown(
          data['next_review_at']!,
          _nextReviewAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Word map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Word(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      fileOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_order'],
      )!,
      indonesian: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}indonesian'],
      )!,
      foreign: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}foreign_word'],
      )!,
      reading: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading'],
      )!,
      example: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example'],
      )!,
      exampleMeaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_meaning'],
      )!,
      mnemonic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mnemonic'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      starred: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}starred'],
      )!,
      memorized: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}memorized'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}level'],
      )!,
      memorizedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}memorized_at'],
      ),
      lastReviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_reviewed_at'],
      ),
      nextReviewAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_review_at'],
      ),
    );
  }

  @override
  $WordsTable createAlias(String alias) {
    return $WordsTable(attachedDatabase, alias);
  }
}

class Word extends DataClass implements Insertable<Word> {
  final int id;
  final int courseId;
  final int fileOrder;
  final String indonesian;
  final String foreign;
  final String reading;
  final String example;

  /// Arti contoh kalimat (sejak skema 3).
  final String exampleMeaning;
  final String mnemonic;

  /// Penjelasan singkat (sejak skema 2).
  final String note;

  /// Kelompok kata, misalnya "Hewan" (sejak skema 5).
  final String category;

  /// Ditandai bintang oleh pengguna (sejak skema 4).
  final bool starred;
  final bool memorized;
  final int level;
  final DateTime? memorizedAt;
  final DateTime? lastReviewedAt;
  final DateTime? nextReviewAt;
  const Word({
    required this.id,
    required this.courseId,
    required this.fileOrder,
    required this.indonesian,
    required this.foreign,
    required this.reading,
    required this.example,
    required this.exampleMeaning,
    required this.mnemonic,
    required this.note,
    required this.category,
    required this.starred,
    required this.memorized,
    required this.level,
    this.memorizedAt,
    this.lastReviewedAt,
    this.nextReviewAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['course_id'] = Variable<int>(courseId);
    map['file_order'] = Variable<int>(fileOrder);
    map['indonesian'] = Variable<String>(indonesian);
    map['foreign_word'] = Variable<String>(foreign);
    map['reading'] = Variable<String>(reading);
    map['example'] = Variable<String>(example);
    map['example_meaning'] = Variable<String>(exampleMeaning);
    map['mnemonic'] = Variable<String>(mnemonic);
    map['note'] = Variable<String>(note);
    map['category'] = Variable<String>(category);
    map['starred'] = Variable<bool>(starred);
    map['memorized'] = Variable<bool>(memorized);
    map['level'] = Variable<int>(level);
    if (!nullToAbsent || memorizedAt != null) {
      map['memorized_at'] = Variable<DateTime>(memorizedAt);
    }
    if (!nullToAbsent || lastReviewedAt != null) {
      map['last_reviewed_at'] = Variable<DateTime>(lastReviewedAt);
    }
    if (!nullToAbsent || nextReviewAt != null) {
      map['next_review_at'] = Variable<DateTime>(nextReviewAt);
    }
    return map;
  }

  WordsCompanion toCompanion(bool nullToAbsent) {
    return WordsCompanion(
      id: Value(id),
      courseId: Value(courseId),
      fileOrder: Value(fileOrder),
      indonesian: Value(indonesian),
      foreign: Value(foreign),
      reading: Value(reading),
      example: Value(example),
      exampleMeaning: Value(exampleMeaning),
      mnemonic: Value(mnemonic),
      note: Value(note),
      category: Value(category),
      starred: Value(starred),
      memorized: Value(memorized),
      level: Value(level),
      memorizedAt: memorizedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(memorizedAt),
      lastReviewedAt: lastReviewedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReviewedAt),
      nextReviewAt: nextReviewAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextReviewAt),
    );
  }

  factory Word.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Word(
      id: serializer.fromJson<int>(json['id']),
      courseId: serializer.fromJson<int>(json['courseId']),
      fileOrder: serializer.fromJson<int>(json['fileOrder']),
      indonesian: serializer.fromJson<String>(json['indonesian']),
      foreign: serializer.fromJson<String>(json['foreign']),
      reading: serializer.fromJson<String>(json['reading']),
      example: serializer.fromJson<String>(json['example']),
      exampleMeaning: serializer.fromJson<String>(json['exampleMeaning']),
      mnemonic: serializer.fromJson<String>(json['mnemonic']),
      note: serializer.fromJson<String>(json['note']),
      category: serializer.fromJson<String>(json['category']),
      starred: serializer.fromJson<bool>(json['starred']),
      memorized: serializer.fromJson<bool>(json['memorized']),
      level: serializer.fromJson<int>(json['level']),
      memorizedAt: serializer.fromJson<DateTime?>(json['memorizedAt']),
      lastReviewedAt: serializer.fromJson<DateTime?>(json['lastReviewedAt']),
      nextReviewAt: serializer.fromJson<DateTime?>(json['nextReviewAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'courseId': serializer.toJson<int>(courseId),
      'fileOrder': serializer.toJson<int>(fileOrder),
      'indonesian': serializer.toJson<String>(indonesian),
      'foreign': serializer.toJson<String>(foreign),
      'reading': serializer.toJson<String>(reading),
      'example': serializer.toJson<String>(example),
      'exampleMeaning': serializer.toJson<String>(exampleMeaning),
      'mnemonic': serializer.toJson<String>(mnemonic),
      'note': serializer.toJson<String>(note),
      'category': serializer.toJson<String>(category),
      'starred': serializer.toJson<bool>(starred),
      'memorized': serializer.toJson<bool>(memorized),
      'level': serializer.toJson<int>(level),
      'memorizedAt': serializer.toJson<DateTime?>(memorizedAt),
      'lastReviewedAt': serializer.toJson<DateTime?>(lastReviewedAt),
      'nextReviewAt': serializer.toJson<DateTime?>(nextReviewAt),
    };
  }

  Word copyWith({
    int? id,
    int? courseId,
    int? fileOrder,
    String? indonesian,
    String? foreign,
    String? reading,
    String? example,
    String? exampleMeaning,
    String? mnemonic,
    String? note,
    String? category,
    bool? starred,
    bool? memorized,
    int? level,
    Value<DateTime?> memorizedAt = const Value.absent(),
    Value<DateTime?> lastReviewedAt = const Value.absent(),
    Value<DateTime?> nextReviewAt = const Value.absent(),
  }) => Word(
    id: id ?? this.id,
    courseId: courseId ?? this.courseId,
    fileOrder: fileOrder ?? this.fileOrder,
    indonesian: indonesian ?? this.indonesian,
    foreign: foreign ?? this.foreign,
    reading: reading ?? this.reading,
    example: example ?? this.example,
    exampleMeaning: exampleMeaning ?? this.exampleMeaning,
    mnemonic: mnemonic ?? this.mnemonic,
    note: note ?? this.note,
    category: category ?? this.category,
    starred: starred ?? this.starred,
    memorized: memorized ?? this.memorized,
    level: level ?? this.level,
    memorizedAt: memorizedAt.present ? memorizedAt.value : this.memorizedAt,
    lastReviewedAt: lastReviewedAt.present
        ? lastReviewedAt.value
        : this.lastReviewedAt,
    nextReviewAt: nextReviewAt.present ? nextReviewAt.value : this.nextReviewAt,
  );
  Word copyWithCompanion(WordsCompanion data) {
    return Word(
      id: data.id.present ? data.id.value : this.id,
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      fileOrder: data.fileOrder.present ? data.fileOrder.value : this.fileOrder,
      indonesian: data.indonesian.present
          ? data.indonesian.value
          : this.indonesian,
      foreign: data.foreign.present ? data.foreign.value : this.foreign,
      reading: data.reading.present ? data.reading.value : this.reading,
      example: data.example.present ? data.example.value : this.example,
      exampleMeaning: data.exampleMeaning.present
          ? data.exampleMeaning.value
          : this.exampleMeaning,
      mnemonic: data.mnemonic.present ? data.mnemonic.value : this.mnemonic,
      note: data.note.present ? data.note.value : this.note,
      category: data.category.present ? data.category.value : this.category,
      starred: data.starred.present ? data.starred.value : this.starred,
      memorized: data.memorized.present ? data.memorized.value : this.memorized,
      level: data.level.present ? data.level.value : this.level,
      memorizedAt: data.memorizedAt.present
          ? data.memorizedAt.value
          : this.memorizedAt,
      lastReviewedAt: data.lastReviewedAt.present
          ? data.lastReviewedAt.value
          : this.lastReviewedAt,
      nextReviewAt: data.nextReviewAt.present
          ? data.nextReviewAt.value
          : this.nextReviewAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Word(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('fileOrder: $fileOrder, ')
          ..write('indonesian: $indonesian, ')
          ..write('foreign: $foreign, ')
          ..write('reading: $reading, ')
          ..write('example: $example, ')
          ..write('exampleMeaning: $exampleMeaning, ')
          ..write('mnemonic: $mnemonic, ')
          ..write('note: $note, ')
          ..write('category: $category, ')
          ..write('starred: $starred, ')
          ..write('memorized: $memorized, ')
          ..write('level: $level, ')
          ..write('memorizedAt: $memorizedAt, ')
          ..write('lastReviewedAt: $lastReviewedAt, ')
          ..write('nextReviewAt: $nextReviewAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    courseId,
    fileOrder,
    indonesian,
    foreign,
    reading,
    example,
    exampleMeaning,
    mnemonic,
    note,
    category,
    starred,
    memorized,
    level,
    memorizedAt,
    lastReviewedAt,
    nextReviewAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Word &&
          other.id == this.id &&
          other.courseId == this.courseId &&
          other.fileOrder == this.fileOrder &&
          other.indonesian == this.indonesian &&
          other.foreign == this.foreign &&
          other.reading == this.reading &&
          other.example == this.example &&
          other.exampleMeaning == this.exampleMeaning &&
          other.mnemonic == this.mnemonic &&
          other.note == this.note &&
          other.category == this.category &&
          other.starred == this.starred &&
          other.memorized == this.memorized &&
          other.level == this.level &&
          other.memorizedAt == this.memorizedAt &&
          other.lastReviewedAt == this.lastReviewedAt &&
          other.nextReviewAt == this.nextReviewAt);
}

class WordsCompanion extends UpdateCompanion<Word> {
  final Value<int> id;
  final Value<int> courseId;
  final Value<int> fileOrder;
  final Value<String> indonesian;
  final Value<String> foreign;
  final Value<String> reading;
  final Value<String> example;
  final Value<String> exampleMeaning;
  final Value<String> mnemonic;
  final Value<String> note;
  final Value<String> category;
  final Value<bool> starred;
  final Value<bool> memorized;
  final Value<int> level;
  final Value<DateTime?> memorizedAt;
  final Value<DateTime?> lastReviewedAt;
  final Value<DateTime?> nextReviewAt;
  const WordsCompanion({
    this.id = const Value.absent(),
    this.courseId = const Value.absent(),
    this.fileOrder = const Value.absent(),
    this.indonesian = const Value.absent(),
    this.foreign = const Value.absent(),
    this.reading = const Value.absent(),
    this.example = const Value.absent(),
    this.exampleMeaning = const Value.absent(),
    this.mnemonic = const Value.absent(),
    this.note = const Value.absent(),
    this.category = const Value.absent(),
    this.starred = const Value.absent(),
    this.memorized = const Value.absent(),
    this.level = const Value.absent(),
    this.memorizedAt = const Value.absent(),
    this.lastReviewedAt = const Value.absent(),
    this.nextReviewAt = const Value.absent(),
  });
  WordsCompanion.insert({
    this.id = const Value.absent(),
    required int courseId,
    required int fileOrder,
    required String indonesian,
    required String foreign,
    this.reading = const Value.absent(),
    this.example = const Value.absent(),
    this.exampleMeaning = const Value.absent(),
    this.mnemonic = const Value.absent(),
    this.note = const Value.absent(),
    this.category = const Value.absent(),
    this.starred = const Value.absent(),
    this.memorized = const Value.absent(),
    this.level = const Value.absent(),
    this.memorizedAt = const Value.absent(),
    this.lastReviewedAt = const Value.absent(),
    this.nextReviewAt = const Value.absent(),
  }) : courseId = Value(courseId),
       fileOrder = Value(fileOrder),
       indonesian = Value(indonesian),
       foreign = Value(foreign);
  static Insertable<Word> custom({
    Expression<int>? id,
    Expression<int>? courseId,
    Expression<int>? fileOrder,
    Expression<String>? indonesian,
    Expression<String>? foreign,
    Expression<String>? reading,
    Expression<String>? example,
    Expression<String>? exampleMeaning,
    Expression<String>? mnemonic,
    Expression<String>? note,
    Expression<String>? category,
    Expression<bool>? starred,
    Expression<bool>? memorized,
    Expression<int>? level,
    Expression<DateTime>? memorizedAt,
    Expression<DateTime>? lastReviewedAt,
    Expression<DateTime>? nextReviewAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (courseId != null) 'course_id': courseId,
      if (fileOrder != null) 'file_order': fileOrder,
      if (indonesian != null) 'indonesian': indonesian,
      if (foreign != null) 'foreign_word': foreign,
      if (reading != null) 'reading': reading,
      if (example != null) 'example': example,
      if (exampleMeaning != null) 'example_meaning': exampleMeaning,
      if (mnemonic != null) 'mnemonic': mnemonic,
      if (note != null) 'note': note,
      if (category != null) 'category': category,
      if (starred != null) 'starred': starred,
      if (memorized != null) 'memorized': memorized,
      if (level != null) 'level': level,
      if (memorizedAt != null) 'memorized_at': memorizedAt,
      if (lastReviewedAt != null) 'last_reviewed_at': lastReviewedAt,
      if (nextReviewAt != null) 'next_review_at': nextReviewAt,
    });
  }

  WordsCompanion copyWith({
    Value<int>? id,
    Value<int>? courseId,
    Value<int>? fileOrder,
    Value<String>? indonesian,
    Value<String>? foreign,
    Value<String>? reading,
    Value<String>? example,
    Value<String>? exampleMeaning,
    Value<String>? mnemonic,
    Value<String>? note,
    Value<String>? category,
    Value<bool>? starred,
    Value<bool>? memorized,
    Value<int>? level,
    Value<DateTime?>? memorizedAt,
    Value<DateTime?>? lastReviewedAt,
    Value<DateTime?>? nextReviewAt,
  }) {
    return WordsCompanion(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      fileOrder: fileOrder ?? this.fileOrder,
      indonesian: indonesian ?? this.indonesian,
      foreign: foreign ?? this.foreign,
      reading: reading ?? this.reading,
      example: example ?? this.example,
      exampleMeaning: exampleMeaning ?? this.exampleMeaning,
      mnemonic: mnemonic ?? this.mnemonic,
      note: note ?? this.note,
      category: category ?? this.category,
      starred: starred ?? this.starred,
      memorized: memorized ?? this.memorized,
      level: level ?? this.level,
      memorizedAt: memorizedAt ?? this.memorizedAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      nextReviewAt: nextReviewAt ?? this.nextReviewAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (fileOrder.present) {
      map['file_order'] = Variable<int>(fileOrder.value);
    }
    if (indonesian.present) {
      map['indonesian'] = Variable<String>(indonesian.value);
    }
    if (foreign.present) {
      map['foreign_word'] = Variable<String>(foreign.value);
    }
    if (reading.present) {
      map['reading'] = Variable<String>(reading.value);
    }
    if (example.present) {
      map['example'] = Variable<String>(example.value);
    }
    if (exampleMeaning.present) {
      map['example_meaning'] = Variable<String>(exampleMeaning.value);
    }
    if (mnemonic.present) {
      map['mnemonic'] = Variable<String>(mnemonic.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (starred.present) {
      map['starred'] = Variable<bool>(starred.value);
    }
    if (memorized.present) {
      map['memorized'] = Variable<bool>(memorized.value);
    }
    if (level.present) {
      map['level'] = Variable<int>(level.value);
    }
    if (memorizedAt.present) {
      map['memorized_at'] = Variable<DateTime>(memorizedAt.value);
    }
    if (lastReviewedAt.present) {
      map['last_reviewed_at'] = Variable<DateTime>(lastReviewedAt.value);
    }
    if (nextReviewAt.present) {
      map['next_review_at'] = Variable<DateTime>(nextReviewAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordsCompanion(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('fileOrder: $fileOrder, ')
          ..write('indonesian: $indonesian, ')
          ..write('foreign: $foreign, ')
          ..write('reading: $reading, ')
          ..write('example: $example, ')
          ..write('exampleMeaning: $exampleMeaning, ')
          ..write('mnemonic: $mnemonic, ')
          ..write('note: $note, ')
          ..write('category: $category, ')
          ..write('starred: $starred, ')
          ..write('memorized: $memorized, ')
          ..write('level: $level, ')
          ..write('memorizedAt: $memorizedAt, ')
          ..write('lastReviewedAt: $lastReviewedAt, ')
          ..write('nextReviewAt: $nextReviewAt')
          ..write(')'))
        .toString();
  }
}

class $StudySessionsTable extends StudySessions
    with TableInfo<$StudySessionsTable, StudySession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudySessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES courses (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _optionsMeta = const VerificationMeta(
    'options',
  );
  @override
  late final GeneratedColumn<String> options = GeneratedColumn<String>(
    'options',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMsMeta = const VerificationMeta(
    'activeMs',
  );
  @override
  late final GeneratedColumn<int> activeMs = GeneratedColumn<int>(
    'active_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('aktif'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    courseId,
    kind,
    mode,
    direction,
    options,
    state,
    startedAt,
    endedAt,
    activeMs,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<StudySession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('options')) {
      context.handle(
        _optionsMeta,
        options.isAcceptableOrUnknown(data['options']!, _optionsMeta),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    if (data.containsKey('active_ms')) {
      context.handle(
        _activeMsMeta,
        activeMs.isAcceptableOrUnknown(data['active_ms']!, _activeMsMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StudySession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudySession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      options: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
      activeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}active_ms'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $StudySessionsTable createAlias(String alias) {
    return $StudySessionsTable(attachedDatabase, alias);
  }
}

class StudySession extends DataClass implements Insertable<StudySession> {
  final int id;
  final int? courseId;
  final String kind;
  final String mode;
  final String direction;
  final String options;
  final String state;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int activeMs;

  /// aktif, selesai, atau ditinggal.
  final String status;
  const StudySession({
    required this.id,
    this.courseId,
    required this.kind,
    required this.mode,
    required this.direction,
    required this.options,
    required this.state,
    required this.startedAt,
    this.endedAt,
    required this.activeMs,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || courseId != null) {
      map['course_id'] = Variable<int>(courseId);
    }
    map['kind'] = Variable<String>(kind);
    map['mode'] = Variable<String>(mode);
    map['direction'] = Variable<String>(direction);
    map['options'] = Variable<String>(options);
    map['state'] = Variable<String>(state);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    map['active_ms'] = Variable<int>(activeMs);
    map['status'] = Variable<String>(status);
    return map;
  }

  StudySessionsCompanion toCompanion(bool nullToAbsent) {
    return StudySessionsCompanion(
      id: Value(id),
      courseId: courseId == null && nullToAbsent
          ? const Value.absent()
          : Value(courseId),
      kind: Value(kind),
      mode: Value(mode),
      direction: Value(direction),
      options: Value(options),
      state: Value(state),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      activeMs: Value(activeMs),
      status: Value(status),
    );
  }

  factory StudySession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudySession(
      id: serializer.fromJson<int>(json['id']),
      courseId: serializer.fromJson<int?>(json['courseId']),
      kind: serializer.fromJson<String>(json['kind']),
      mode: serializer.fromJson<String>(json['mode']),
      direction: serializer.fromJson<String>(json['direction']),
      options: serializer.fromJson<String>(json['options']),
      state: serializer.fromJson<String>(json['state']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      activeMs: serializer.fromJson<int>(json['activeMs']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'courseId': serializer.toJson<int?>(courseId),
      'kind': serializer.toJson<String>(kind),
      'mode': serializer.toJson<String>(mode),
      'direction': serializer.toJson<String>(direction),
      'options': serializer.toJson<String>(options),
      'state': serializer.toJson<String>(state),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'activeMs': serializer.toJson<int>(activeMs),
      'status': serializer.toJson<String>(status),
    };
  }

  StudySession copyWith({
    int? id,
    Value<int?> courseId = const Value.absent(),
    String? kind,
    String? mode,
    String? direction,
    String? options,
    String? state,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    int? activeMs,
    String? status,
  }) => StudySession(
    id: id ?? this.id,
    courseId: courseId.present ? courseId.value : this.courseId,
    kind: kind ?? this.kind,
    mode: mode ?? this.mode,
    direction: direction ?? this.direction,
    options: options ?? this.options,
    state: state ?? this.state,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    activeMs: activeMs ?? this.activeMs,
    status: status ?? this.status,
  );
  StudySession copyWithCompanion(StudySessionsCompanion data) {
    return StudySession(
      id: data.id.present ? data.id.value : this.id,
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      kind: data.kind.present ? data.kind.value : this.kind,
      mode: data.mode.present ? data.mode.value : this.mode,
      direction: data.direction.present ? data.direction.value : this.direction,
      options: data.options.present ? data.options.value : this.options,
      state: data.state.present ? data.state.value : this.state,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      activeMs: data.activeMs.present ? data.activeMs.value : this.activeMs,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudySession(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('kind: $kind, ')
          ..write('mode: $mode, ')
          ..write('direction: $direction, ')
          ..write('options: $options, ')
          ..write('state: $state, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('activeMs: $activeMs, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    courseId,
    kind,
    mode,
    direction,
    options,
    state,
    startedAt,
    endedAt,
    activeMs,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudySession &&
          other.id == this.id &&
          other.courseId == this.courseId &&
          other.kind == this.kind &&
          other.mode == this.mode &&
          other.direction == this.direction &&
          other.options == this.options &&
          other.state == this.state &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.activeMs == this.activeMs &&
          other.status == this.status);
}

class StudySessionsCompanion extends UpdateCompanion<StudySession> {
  final Value<int> id;
  final Value<int?> courseId;
  final Value<String> kind;
  final Value<String> mode;
  final Value<String> direction;
  final Value<String> options;
  final Value<String> state;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<int> activeMs;
  final Value<String> status;
  const StudySessionsCompanion({
    this.id = const Value.absent(),
    this.courseId = const Value.absent(),
    this.kind = const Value.absent(),
    this.mode = const Value.absent(),
    this.direction = const Value.absent(),
    this.options = const Value.absent(),
    this.state = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.activeMs = const Value.absent(),
    this.status = const Value.absent(),
  });
  StudySessionsCompanion.insert({
    this.id = const Value.absent(),
    this.courseId = const Value.absent(),
    required String kind,
    required String mode,
    required String direction,
    this.options = const Value.absent(),
    required String state,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    this.activeMs = const Value.absent(),
    this.status = const Value.absent(),
  }) : kind = Value(kind),
       mode = Value(mode),
       direction = Value(direction),
       state = Value(state),
       startedAt = Value(startedAt);
  static Insertable<StudySession> custom({
    Expression<int>? id,
    Expression<int>? courseId,
    Expression<String>? kind,
    Expression<String>? mode,
    Expression<String>? direction,
    Expression<String>? options,
    Expression<String>? state,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<int>? activeMs,
    Expression<String>? status,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (courseId != null) 'course_id': courseId,
      if (kind != null) 'kind': kind,
      if (mode != null) 'mode': mode,
      if (direction != null) 'direction': direction,
      if (options != null) 'options': options,
      if (state != null) 'state': state,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (activeMs != null) 'active_ms': activeMs,
      if (status != null) 'status': status,
    });
  }

  StudySessionsCompanion copyWith({
    Value<int>? id,
    Value<int?>? courseId,
    Value<String>? kind,
    Value<String>? mode,
    Value<String>? direction,
    Value<String>? options,
    Value<String>? state,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<int>? activeMs,
    Value<String>? status,
  }) {
    return StudySessionsCompanion(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      kind: kind ?? this.kind,
      mode: mode ?? this.mode,
      direction: direction ?? this.direction,
      options: options ?? this.options,
      state: state ?? this.state,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      activeMs: activeMs ?? this.activeMs,
      status: status ?? this.status,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (options.present) {
      map['options'] = Variable<String>(options.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (activeMs.present) {
      map['active_ms'] = Variable<int>(activeMs.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudySessionsCompanion(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('kind: $kind, ')
          ..write('mode: $mode, ')
          ..write('direction: $direction, ')
          ..write('options: $options, ')
          ..write('state: $state, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('activeMs: $activeMs, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }
}

class $AnswerLogsTable extends AnswerLogs
    with TableInfo<$AnswerLogsTable, AnswerLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AnswerLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _wordIdMeta = const VerificationMeta('wordId');
  @override
  late final GeneratedColumn<int> wordId = GeneratedColumn<int>(
    'word_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES words (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES courses (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES study_sessions (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contextMeta = const VerificationMeta(
    'context',
  );
  @override
  late final GeneratedColumn<String> context = GeneratedColumn<String>(
    'context',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _directionMeta = const VerificationMeta(
    'direction',
  );
  @override
  late final GeneratedColumn<String> direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstAttemptMeta = const VerificationMeta(
    'firstAttempt',
  );
  @override
  late final GeneratedColumn<bool> firstAttempt = GeneratedColumn<bool>(
    'first_attempt',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("first_attempt" IN (0, 1))',
    ),
  );
  static const VerificationMeta _resultMeta = const VerificationMeta('result');
  @override
  late final GeneratedColumn<String> result = GeneratedColumn<String>(
    'result',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usedHintMeta = const VerificationMeta(
    'usedHint',
  );
  @override
  late final GeneratedColumn<bool> usedHint = GeneratedColumn<bool>(
    'used_hint',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("used_hint" IN (0, 1))',
    ),
  );
  static const VerificationMeta _wasDueMeta = const VerificationMeta('wasDue');
  @override
  late final GeneratedColumn<bool> wasDue = GeneratedColumn<bool>(
    'was_due',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("was_due" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _confusedWithMeta = const VerificationMeta(
    'confusedWith',
  );
  @override
  late final GeneratedColumn<int> confusedWith = GeneratedColumn<int>(
    'confused_with',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeMsMeta = const VerificationMeta(
    'activeMs',
  );
  @override
  late final GeneratedColumn<int> activeMs = GeneratedColumn<int>(
    'active_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    wordId,
    courseId,
    sessionId,
    at,
    context,
    mode,
    direction,
    firstAttempt,
    result,
    usedHint,
    wasDue,
    confusedWith,
    activeMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'answer_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<AnswerLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('word_id')) {
      context.handle(
        _wordIdMeta,
        wordId.isAcceptableOrUnknown(data['word_id']!, _wordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_wordIdMeta);
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_courseIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('context')) {
      context.handle(
        _contextMeta,
        this.context.isAcceptableOrUnknown(data['context']!, _contextMeta),
      );
    } else if (isInserting) {
      context.missing(_contextMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('direction')) {
      context.handle(
        _directionMeta,
        direction.isAcceptableOrUnknown(data['direction']!, _directionMeta),
      );
    } else if (isInserting) {
      context.missing(_directionMeta);
    }
    if (data.containsKey('first_attempt')) {
      context.handle(
        _firstAttemptMeta,
        firstAttempt.isAcceptableOrUnknown(
          data['first_attempt']!,
          _firstAttemptMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_firstAttemptMeta);
    }
    if (data.containsKey('result')) {
      context.handle(
        _resultMeta,
        result.isAcceptableOrUnknown(data['result']!, _resultMeta),
      );
    } else if (isInserting) {
      context.missing(_resultMeta);
    }
    if (data.containsKey('used_hint')) {
      context.handle(
        _usedHintMeta,
        usedHint.isAcceptableOrUnknown(data['used_hint']!, _usedHintMeta),
      );
    } else if (isInserting) {
      context.missing(_usedHintMeta);
    }
    if (data.containsKey('was_due')) {
      context.handle(
        _wasDueMeta,
        wasDue.isAcceptableOrUnknown(data['was_due']!, _wasDueMeta),
      );
    }
    if (data.containsKey('confused_with')) {
      context.handle(
        _confusedWithMeta,
        confusedWith.isAcceptableOrUnknown(
          data['confused_with']!,
          _confusedWithMeta,
        ),
      );
    }
    if (data.containsKey('active_ms')) {
      context.handle(
        _activeMsMeta,
        activeMs.isAcceptableOrUnknown(data['active_ms']!, _activeMsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AnswerLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AnswerLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      wordId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}word_id'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      ),
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
      context: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}context'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      direction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}direction'],
      )!,
      firstAttempt: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}first_attempt'],
      )!,
      result: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result'],
      )!,
      usedHint: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}used_hint'],
      )!,
      wasDue: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}was_due'],
      )!,
      confusedWith: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confused_with'],
      ),
      activeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}active_ms'],
      )!,
    );
  }

  @override
  $AnswerLogsTable createAlias(String alias) {
    return $AnswerLogsTable(attachedDatabase, alias);
  }
}

class AnswerLog extends DataClass implements Insertable<AnswerLog> {
  final int id;
  final int wordId;
  final int courseId;
  final int? sessionId;
  final DateTime at;
  final String context;
  final String mode;
  final String direction;
  final bool firstAttempt;
  final String result;
  final bool usedHint;

  /// Ulasan yang memang sudah waktunya (untuk Daya ingat).
  final bool wasDue;

  /// Kata lain yang dijawab untuk soal ini, kalau tertukar (sejak skema 4).
  /// Tanpa kunci asing: kata yang sudah terhapus cukup diabaikan.
  final int? confusedWith;

  /// Waktu belajar aktif yang dihitung sampai jawaban ini.
  final int activeMs;
  const AnswerLog({
    required this.id,
    required this.wordId,
    required this.courseId,
    this.sessionId,
    required this.at,
    required this.context,
    required this.mode,
    required this.direction,
    required this.firstAttempt,
    required this.result,
    required this.usedHint,
    required this.wasDue,
    this.confusedWith,
    required this.activeMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['word_id'] = Variable<int>(wordId);
    map['course_id'] = Variable<int>(courseId);
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<int>(sessionId);
    }
    map['at'] = Variable<DateTime>(at);
    map['context'] = Variable<String>(context);
    map['mode'] = Variable<String>(mode);
    map['direction'] = Variable<String>(direction);
    map['first_attempt'] = Variable<bool>(firstAttempt);
    map['result'] = Variable<String>(result);
    map['used_hint'] = Variable<bool>(usedHint);
    map['was_due'] = Variable<bool>(wasDue);
    if (!nullToAbsent || confusedWith != null) {
      map['confused_with'] = Variable<int>(confusedWith);
    }
    map['active_ms'] = Variable<int>(activeMs);
    return map;
  }

  AnswerLogsCompanion toCompanion(bool nullToAbsent) {
    return AnswerLogsCompanion(
      id: Value(id),
      wordId: Value(wordId),
      courseId: Value(courseId),
      sessionId: sessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionId),
      at: Value(at),
      context: Value(context),
      mode: Value(mode),
      direction: Value(direction),
      firstAttempt: Value(firstAttempt),
      result: Value(result),
      usedHint: Value(usedHint),
      wasDue: Value(wasDue),
      confusedWith: confusedWith == null && nullToAbsent
          ? const Value.absent()
          : Value(confusedWith),
      activeMs: Value(activeMs),
    );
  }

  factory AnswerLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AnswerLog(
      id: serializer.fromJson<int>(json['id']),
      wordId: serializer.fromJson<int>(json['wordId']),
      courseId: serializer.fromJson<int>(json['courseId']),
      sessionId: serializer.fromJson<int?>(json['sessionId']),
      at: serializer.fromJson<DateTime>(json['at']),
      context: serializer.fromJson<String>(json['context']),
      mode: serializer.fromJson<String>(json['mode']),
      direction: serializer.fromJson<String>(json['direction']),
      firstAttempt: serializer.fromJson<bool>(json['firstAttempt']),
      result: serializer.fromJson<String>(json['result']),
      usedHint: serializer.fromJson<bool>(json['usedHint']),
      wasDue: serializer.fromJson<bool>(json['wasDue']),
      confusedWith: serializer.fromJson<int?>(json['confusedWith']),
      activeMs: serializer.fromJson<int>(json['activeMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'wordId': serializer.toJson<int>(wordId),
      'courseId': serializer.toJson<int>(courseId),
      'sessionId': serializer.toJson<int?>(sessionId),
      'at': serializer.toJson<DateTime>(at),
      'context': serializer.toJson<String>(context),
      'mode': serializer.toJson<String>(mode),
      'direction': serializer.toJson<String>(direction),
      'firstAttempt': serializer.toJson<bool>(firstAttempt),
      'result': serializer.toJson<String>(result),
      'usedHint': serializer.toJson<bool>(usedHint),
      'wasDue': serializer.toJson<bool>(wasDue),
      'confusedWith': serializer.toJson<int?>(confusedWith),
      'activeMs': serializer.toJson<int>(activeMs),
    };
  }

  AnswerLog copyWith({
    int? id,
    int? wordId,
    int? courseId,
    Value<int?> sessionId = const Value.absent(),
    DateTime? at,
    String? context,
    String? mode,
    String? direction,
    bool? firstAttempt,
    String? result,
    bool? usedHint,
    bool? wasDue,
    Value<int?> confusedWith = const Value.absent(),
    int? activeMs,
  }) => AnswerLog(
    id: id ?? this.id,
    wordId: wordId ?? this.wordId,
    courseId: courseId ?? this.courseId,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    at: at ?? this.at,
    context: context ?? this.context,
    mode: mode ?? this.mode,
    direction: direction ?? this.direction,
    firstAttempt: firstAttempt ?? this.firstAttempt,
    result: result ?? this.result,
    usedHint: usedHint ?? this.usedHint,
    wasDue: wasDue ?? this.wasDue,
    confusedWith: confusedWith.present ? confusedWith.value : this.confusedWith,
    activeMs: activeMs ?? this.activeMs,
  );
  AnswerLog copyWithCompanion(AnswerLogsCompanion data) {
    return AnswerLog(
      id: data.id.present ? data.id.value : this.id,
      wordId: data.wordId.present ? data.wordId.value : this.wordId,
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      at: data.at.present ? data.at.value : this.at,
      context: data.context.present ? data.context.value : this.context,
      mode: data.mode.present ? data.mode.value : this.mode,
      direction: data.direction.present ? data.direction.value : this.direction,
      firstAttempt: data.firstAttempt.present
          ? data.firstAttempt.value
          : this.firstAttempt,
      result: data.result.present ? data.result.value : this.result,
      usedHint: data.usedHint.present ? data.usedHint.value : this.usedHint,
      wasDue: data.wasDue.present ? data.wasDue.value : this.wasDue,
      confusedWith: data.confusedWith.present
          ? data.confusedWith.value
          : this.confusedWith,
      activeMs: data.activeMs.present ? data.activeMs.value : this.activeMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AnswerLog(')
          ..write('id: $id, ')
          ..write('wordId: $wordId, ')
          ..write('courseId: $courseId, ')
          ..write('sessionId: $sessionId, ')
          ..write('at: $at, ')
          ..write('context: $context, ')
          ..write('mode: $mode, ')
          ..write('direction: $direction, ')
          ..write('firstAttempt: $firstAttempt, ')
          ..write('result: $result, ')
          ..write('usedHint: $usedHint, ')
          ..write('wasDue: $wasDue, ')
          ..write('confusedWith: $confusedWith, ')
          ..write('activeMs: $activeMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    wordId,
    courseId,
    sessionId,
    at,
    context,
    mode,
    direction,
    firstAttempt,
    result,
    usedHint,
    wasDue,
    confusedWith,
    activeMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AnswerLog &&
          other.id == this.id &&
          other.wordId == this.wordId &&
          other.courseId == this.courseId &&
          other.sessionId == this.sessionId &&
          other.at == this.at &&
          other.context == this.context &&
          other.mode == this.mode &&
          other.direction == this.direction &&
          other.firstAttempt == this.firstAttempt &&
          other.result == this.result &&
          other.usedHint == this.usedHint &&
          other.wasDue == this.wasDue &&
          other.confusedWith == this.confusedWith &&
          other.activeMs == this.activeMs);
}

class AnswerLogsCompanion extends UpdateCompanion<AnswerLog> {
  final Value<int> id;
  final Value<int> wordId;
  final Value<int> courseId;
  final Value<int?> sessionId;
  final Value<DateTime> at;
  final Value<String> context;
  final Value<String> mode;
  final Value<String> direction;
  final Value<bool> firstAttempt;
  final Value<String> result;
  final Value<bool> usedHint;
  final Value<bool> wasDue;
  final Value<int?> confusedWith;
  final Value<int> activeMs;
  const AnswerLogsCompanion({
    this.id = const Value.absent(),
    this.wordId = const Value.absent(),
    this.courseId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.at = const Value.absent(),
    this.context = const Value.absent(),
    this.mode = const Value.absent(),
    this.direction = const Value.absent(),
    this.firstAttempt = const Value.absent(),
    this.result = const Value.absent(),
    this.usedHint = const Value.absent(),
    this.wasDue = const Value.absent(),
    this.confusedWith = const Value.absent(),
    this.activeMs = const Value.absent(),
  });
  AnswerLogsCompanion.insert({
    this.id = const Value.absent(),
    required int wordId,
    required int courseId,
    this.sessionId = const Value.absent(),
    required DateTime at,
    required String context,
    required String mode,
    required String direction,
    required bool firstAttempt,
    required String result,
    required bool usedHint,
    this.wasDue = const Value.absent(),
    this.confusedWith = const Value.absent(),
    this.activeMs = const Value.absent(),
  }) : wordId = Value(wordId),
       courseId = Value(courseId),
       at = Value(at),
       context = Value(context),
       mode = Value(mode),
       direction = Value(direction),
       firstAttempt = Value(firstAttempt),
       result = Value(result),
       usedHint = Value(usedHint);
  static Insertable<AnswerLog> custom({
    Expression<int>? id,
    Expression<int>? wordId,
    Expression<int>? courseId,
    Expression<int>? sessionId,
    Expression<DateTime>? at,
    Expression<String>? context,
    Expression<String>? mode,
    Expression<String>? direction,
    Expression<bool>? firstAttempt,
    Expression<String>? result,
    Expression<bool>? usedHint,
    Expression<bool>? wasDue,
    Expression<int>? confusedWith,
    Expression<int>? activeMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wordId != null) 'word_id': wordId,
      if (courseId != null) 'course_id': courseId,
      if (sessionId != null) 'session_id': sessionId,
      if (at != null) 'at': at,
      if (context != null) 'context': context,
      if (mode != null) 'mode': mode,
      if (direction != null) 'direction': direction,
      if (firstAttempt != null) 'first_attempt': firstAttempt,
      if (result != null) 'result': result,
      if (usedHint != null) 'used_hint': usedHint,
      if (wasDue != null) 'was_due': wasDue,
      if (confusedWith != null) 'confused_with': confusedWith,
      if (activeMs != null) 'active_ms': activeMs,
    });
  }

  AnswerLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? wordId,
    Value<int>? courseId,
    Value<int?>? sessionId,
    Value<DateTime>? at,
    Value<String>? context,
    Value<String>? mode,
    Value<String>? direction,
    Value<bool>? firstAttempt,
    Value<String>? result,
    Value<bool>? usedHint,
    Value<bool>? wasDue,
    Value<int?>? confusedWith,
    Value<int>? activeMs,
  }) {
    return AnswerLogsCompanion(
      id: id ?? this.id,
      wordId: wordId ?? this.wordId,
      courseId: courseId ?? this.courseId,
      sessionId: sessionId ?? this.sessionId,
      at: at ?? this.at,
      context: context ?? this.context,
      mode: mode ?? this.mode,
      direction: direction ?? this.direction,
      firstAttempt: firstAttempt ?? this.firstAttempt,
      result: result ?? this.result,
      usedHint: usedHint ?? this.usedHint,
      wasDue: wasDue ?? this.wasDue,
      confusedWith: confusedWith ?? this.confusedWith,
      activeMs: activeMs ?? this.activeMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (wordId.present) {
      map['word_id'] = Variable<int>(wordId.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (context.present) {
      map['context'] = Variable<String>(context.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(direction.value);
    }
    if (firstAttempt.present) {
      map['first_attempt'] = Variable<bool>(firstAttempt.value);
    }
    if (result.present) {
      map['result'] = Variable<String>(result.value);
    }
    if (usedHint.present) {
      map['used_hint'] = Variable<bool>(usedHint.value);
    }
    if (wasDue.present) {
      map['was_due'] = Variable<bool>(wasDue.value);
    }
    if (confusedWith.present) {
      map['confused_with'] = Variable<int>(confusedWith.value);
    }
    if (activeMs.present) {
      map['active_ms'] = Variable<int>(activeMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AnswerLogsCompanion(')
          ..write('id: $id, ')
          ..write('wordId: $wordId, ')
          ..write('courseId: $courseId, ')
          ..write('sessionId: $sessionId, ')
          ..write('at: $at, ')
          ..write('context: $context, ')
          ..write('mode: $mode, ')
          ..write('direction: $direction, ')
          ..write('firstAttempt: $firstAttempt, ')
          ..write('result: $result, ')
          ..write('usedHint: $usedHint, ')
          ..write('wasDue: $wasDue, ')
          ..write('confusedWith: $confusedWith, ')
          ..write('activeMs: $activeMs')
          ..write(')'))
        .toString();
  }
}

class $StatusLogsTable extends StatusLogs
    with TableInfo<$StatusLogsTable, StatusLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StatusLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _wordIdMeta = const VerificationMeta('wordId');
  @override
  late final GeneratedColumn<int> wordId = GeneratedColumn<int>(
    'word_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES words (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES courses (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _upMeta = const VerificationMeta('up');
  @override
  late final GeneratedColumn<bool> up = GeneratedColumn<bool>(
    'up',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("up" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [id, wordId, courseId, at, up];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'status_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<StatusLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('word_id')) {
      context.handle(
        _wordIdMeta,
        wordId.isAcceptableOrUnknown(data['word_id']!, _wordIdMeta),
      );
    } else if (isInserting) {
      context.missing(_wordIdMeta);
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_courseIdMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('up')) {
      context.handle(_upMeta, up.isAcceptableOrUnknown(data['up']!, _upMeta));
    } else if (isInserting) {
      context.missing(_upMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StatusLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StatusLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      wordId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}word_id'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
      up: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}up'],
      )!,
    );
  }

  @override
  $StatusLogsTable createAlias(String alias) {
    return $StatusLogsTable(attachedDatabase, alias);
  }
}

class StatusLog extends DataClass implements Insertable<StatusLog> {
  final int id;
  final int wordId;
  final int courseId;
  final DateTime at;
  final bool up;
  const StatusLog({
    required this.id,
    required this.wordId,
    required this.courseId,
    required this.at,
    required this.up,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['word_id'] = Variable<int>(wordId);
    map['course_id'] = Variable<int>(courseId);
    map['at'] = Variable<DateTime>(at);
    map['up'] = Variable<bool>(up);
    return map;
  }

  StatusLogsCompanion toCompanion(bool nullToAbsent) {
    return StatusLogsCompanion(
      id: Value(id),
      wordId: Value(wordId),
      courseId: Value(courseId),
      at: Value(at),
      up: Value(up),
    );
  }

  factory StatusLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StatusLog(
      id: serializer.fromJson<int>(json['id']),
      wordId: serializer.fromJson<int>(json['wordId']),
      courseId: serializer.fromJson<int>(json['courseId']),
      at: serializer.fromJson<DateTime>(json['at']),
      up: serializer.fromJson<bool>(json['up']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'wordId': serializer.toJson<int>(wordId),
      'courseId': serializer.toJson<int>(courseId),
      'at': serializer.toJson<DateTime>(at),
      'up': serializer.toJson<bool>(up),
    };
  }

  StatusLog copyWith({
    int? id,
    int? wordId,
    int? courseId,
    DateTime? at,
    bool? up,
  }) => StatusLog(
    id: id ?? this.id,
    wordId: wordId ?? this.wordId,
    courseId: courseId ?? this.courseId,
    at: at ?? this.at,
    up: up ?? this.up,
  );
  StatusLog copyWithCompanion(StatusLogsCompanion data) {
    return StatusLog(
      id: data.id.present ? data.id.value : this.id,
      wordId: data.wordId.present ? data.wordId.value : this.wordId,
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      at: data.at.present ? data.at.value : this.at,
      up: data.up.present ? data.up.value : this.up,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StatusLog(')
          ..write('id: $id, ')
          ..write('wordId: $wordId, ')
          ..write('courseId: $courseId, ')
          ..write('at: $at, ')
          ..write('up: $up')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, wordId, courseId, at, up);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StatusLog &&
          other.id == this.id &&
          other.wordId == this.wordId &&
          other.courseId == this.courseId &&
          other.at == this.at &&
          other.up == this.up);
}

class StatusLogsCompanion extends UpdateCompanion<StatusLog> {
  final Value<int> id;
  final Value<int> wordId;
  final Value<int> courseId;
  final Value<DateTime> at;
  final Value<bool> up;
  const StatusLogsCompanion({
    this.id = const Value.absent(),
    this.wordId = const Value.absent(),
    this.courseId = const Value.absent(),
    this.at = const Value.absent(),
    this.up = const Value.absent(),
  });
  StatusLogsCompanion.insert({
    this.id = const Value.absent(),
    required int wordId,
    required int courseId,
    required DateTime at,
    required bool up,
  }) : wordId = Value(wordId),
       courseId = Value(courseId),
       at = Value(at),
       up = Value(up);
  static Insertable<StatusLog> custom({
    Expression<int>? id,
    Expression<int>? wordId,
    Expression<int>? courseId,
    Expression<DateTime>? at,
    Expression<bool>? up,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wordId != null) 'word_id': wordId,
      if (courseId != null) 'course_id': courseId,
      if (at != null) 'at': at,
      if (up != null) 'up': up,
    });
  }

  StatusLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? wordId,
    Value<int>? courseId,
    Value<DateTime>? at,
    Value<bool>? up,
  }) {
    return StatusLogsCompanion(
      id: id ?? this.id,
      wordId: wordId ?? this.wordId,
      courseId: courseId ?? this.courseId,
      at: at ?? this.at,
      up: up ?? this.up,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (wordId.present) {
      map['word_id'] = Variable<int>(wordId.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (up.present) {
      map['up'] = Variable<bool>(up.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StatusLogsCompanion(')
          ..write('id: $id, ')
          ..write('wordId: $wordId, ')
          ..write('courseId: $courseId, ')
          ..write('at: $at, ')
          ..write('up: $up')
          ..write(')'))
        .toString();
  }
}

class $KilatRecordsTable extends KilatRecords
    with TableInfo<$KilatRecordsTable, KilatRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KilatRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES courses (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _bestScoreMeta = const VerificationMeta(
    'bestScore',
  );
  @override
  late final GeneratedColumn<int> bestScore = GeneratedColumn<int>(
    'best_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _achievedAtMeta = const VerificationMeta(
    'achievedAt',
  );
  @override
  late final GeneratedColumn<DateTime> achievedAt = GeneratedColumn<DateTime>(
    'achieved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [courseId, bestScore, achievedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kilat_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<KilatRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    }
    if (data.containsKey('best_score')) {
      context.handle(
        _bestScoreMeta,
        bestScore.isAcceptableOrUnknown(data['best_score']!, _bestScoreMeta),
      );
    } else if (isInserting) {
      context.missing(_bestScoreMeta);
    }
    if (data.containsKey('achieved_at')) {
      context.handle(
        _achievedAtMeta,
        achievedAt.isAcceptableOrUnknown(data['achieved_at']!, _achievedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_achievedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {courseId};
  @override
  KilatRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KilatRecord(
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      bestScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}best_score'],
      )!,
      achievedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}achieved_at'],
      )!,
    );
  }

  @override
  $KilatRecordsTable createAlias(String alias) {
    return $KilatRecordsTable(attachedDatabase, alias);
  }
}

class KilatRecord extends DataClass implements Insertable<KilatRecord> {
  final int courseId;
  final int bestScore;
  final DateTime achievedAt;
  const KilatRecord({
    required this.courseId,
    required this.bestScore,
    required this.achievedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['course_id'] = Variable<int>(courseId);
    map['best_score'] = Variable<int>(bestScore);
    map['achieved_at'] = Variable<DateTime>(achievedAt);
    return map;
  }

  KilatRecordsCompanion toCompanion(bool nullToAbsent) {
    return KilatRecordsCompanion(
      courseId: Value(courseId),
      bestScore: Value(bestScore),
      achievedAt: Value(achievedAt),
    );
  }

  factory KilatRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KilatRecord(
      courseId: serializer.fromJson<int>(json['courseId']),
      bestScore: serializer.fromJson<int>(json['bestScore']),
      achievedAt: serializer.fromJson<DateTime>(json['achievedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'courseId': serializer.toJson<int>(courseId),
      'bestScore': serializer.toJson<int>(bestScore),
      'achievedAt': serializer.toJson<DateTime>(achievedAt),
    };
  }

  KilatRecord copyWith({int? courseId, int? bestScore, DateTime? achievedAt}) =>
      KilatRecord(
        courseId: courseId ?? this.courseId,
        bestScore: bestScore ?? this.bestScore,
        achievedAt: achievedAt ?? this.achievedAt,
      );
  KilatRecord copyWithCompanion(KilatRecordsCompanion data) {
    return KilatRecord(
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      bestScore: data.bestScore.present ? data.bestScore.value : this.bestScore,
      achievedAt: data.achievedAt.present
          ? data.achievedAt.value
          : this.achievedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KilatRecord(')
          ..write('courseId: $courseId, ')
          ..write('bestScore: $bestScore, ')
          ..write('achievedAt: $achievedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(courseId, bestScore, achievedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KilatRecord &&
          other.courseId == this.courseId &&
          other.bestScore == this.bestScore &&
          other.achievedAt == this.achievedAt);
}

class KilatRecordsCompanion extends UpdateCompanion<KilatRecord> {
  final Value<int> courseId;
  final Value<int> bestScore;
  final Value<DateTime> achievedAt;
  const KilatRecordsCompanion({
    this.courseId = const Value.absent(),
    this.bestScore = const Value.absent(),
    this.achievedAt = const Value.absent(),
  });
  KilatRecordsCompanion.insert({
    this.courseId = const Value.absent(),
    required int bestScore,
    required DateTime achievedAt,
  }) : bestScore = Value(bestScore),
       achievedAt = Value(achievedAt);
  static Insertable<KilatRecord> custom({
    Expression<int>? courseId,
    Expression<int>? bestScore,
    Expression<DateTime>? achievedAt,
  }) {
    return RawValuesInsertable({
      if (courseId != null) 'course_id': courseId,
      if (bestScore != null) 'best_score': bestScore,
      if (achievedAt != null) 'achieved_at': achievedAt,
    });
  }

  KilatRecordsCompanion copyWith({
    Value<int>? courseId,
    Value<int>? bestScore,
    Value<DateTime>? achievedAt,
  }) {
    return KilatRecordsCompanion(
      courseId: courseId ?? this.courseId,
      bestScore: bestScore ?? this.bestScore,
      achievedAt: achievedAt ?? this.achievedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (bestScore.present) {
      map['best_score'] = Variable<int>(bestScore.value);
    }
    if (achievedAt.present) {
      map['achieved_at'] = Variable<DateTime>(achievedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KilatRecordsCompanion(')
          ..write('courseId: $courseId, ')
          ..write('bestScore: $bestScore, ')
          ..write('achievedAt: $achievedAt')
          ..write(')'))
        .toString();
  }
}

class $GrammarTopicsTable extends GrammarTopics
    with TableInfo<$GrammarTopicsTable, GrammarTopic> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GrammarTopicsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES courses (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fileOrderMeta = const VerificationMeta(
    'fileOrder',
  );
  @override
  late final GeneratedColumn<int> fileOrder = GeneratedColumn<int>(
    'file_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  @override
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _examplesMeta = const VerificationMeta(
    'examples',
  );
  @override
  late final GeneratedColumn<String> examples = GeneratedColumn<String>(
    'examples',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _questionsMeta = const VerificationMeta(
    'questions',
  );
  @override
  late final GeneratedColumn<String> questions = GeneratedColumn<String>(
    'questions',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    courseId,
    fileOrder,
    title,
    explanation,
    examples,
    level,
    category,
    questions,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'grammar_topics';
  @override
  VerificationContext validateIntegrity(
    Insertable<GrammarTopic> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_courseIdMeta);
    }
    if (data.containsKey('file_order')) {
      context.handle(
        _fileOrderMeta,
        fileOrder.isAcceptableOrUnknown(data['file_order']!, _fileOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_fileOrderMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    }
    if (data.containsKey('examples')) {
      context.handle(
        _examplesMeta,
        examples.isAcceptableOrUnknown(data['examples']!, _examplesMeta),
      );
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('questions')) {
      context.handle(
        _questionsMeta,
        questions.isAcceptableOrUnknown(data['questions']!, _questionsMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GrammarTopic map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GrammarTopic(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      fileOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_order'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      )!,
      examples: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}examples'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      questions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}questions'],
      )!,
    );
  }

  @override
  $GrammarTopicsTable createAlias(String alias) {
    return $GrammarTopicsTable(attachedDatabase, alias);
  }
}

class GrammarTopic extends DataClass implements Insertable<GrammarTopic> {
  final int id;
  final int courseId;
  final int fileOrder;
  final String title;
  final String explanation;

  /// Contoh kalimat dan artinya sebagai JSON, lihat domain/grammar.dart.
  final String examples;

  /// Level, kategori, dan soal pilihan sebagai JSON (sejak skema 7).
  final String level;
  final String category;
  final String questions;
  const GrammarTopic({
    required this.id,
    required this.courseId,
    required this.fileOrder,
    required this.title,
    required this.explanation,
    required this.examples,
    required this.level,
    required this.category,
    required this.questions,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['course_id'] = Variable<int>(courseId);
    map['file_order'] = Variable<int>(fileOrder);
    map['title'] = Variable<String>(title);
    map['explanation'] = Variable<String>(explanation);
    map['examples'] = Variable<String>(examples);
    map['level'] = Variable<String>(level);
    map['category'] = Variable<String>(category);
    map['questions'] = Variable<String>(questions);
    return map;
  }

  GrammarTopicsCompanion toCompanion(bool nullToAbsent) {
    return GrammarTopicsCompanion(
      id: Value(id),
      courseId: Value(courseId),
      fileOrder: Value(fileOrder),
      title: Value(title),
      explanation: Value(explanation),
      examples: Value(examples),
      level: Value(level),
      category: Value(category),
      questions: Value(questions),
    );
  }

  factory GrammarTopic.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GrammarTopic(
      id: serializer.fromJson<int>(json['id']),
      courseId: serializer.fromJson<int>(json['courseId']),
      fileOrder: serializer.fromJson<int>(json['fileOrder']),
      title: serializer.fromJson<String>(json['title']),
      explanation: serializer.fromJson<String>(json['explanation']),
      examples: serializer.fromJson<String>(json['examples']),
      level: serializer.fromJson<String>(json['level']),
      category: serializer.fromJson<String>(json['category']),
      questions: serializer.fromJson<String>(json['questions']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'courseId': serializer.toJson<int>(courseId),
      'fileOrder': serializer.toJson<int>(fileOrder),
      'title': serializer.toJson<String>(title),
      'explanation': serializer.toJson<String>(explanation),
      'examples': serializer.toJson<String>(examples),
      'level': serializer.toJson<String>(level),
      'category': serializer.toJson<String>(category),
      'questions': serializer.toJson<String>(questions),
    };
  }

  GrammarTopic copyWith({
    int? id,
    int? courseId,
    int? fileOrder,
    String? title,
    String? explanation,
    String? examples,
    String? level,
    String? category,
    String? questions,
  }) => GrammarTopic(
    id: id ?? this.id,
    courseId: courseId ?? this.courseId,
    fileOrder: fileOrder ?? this.fileOrder,
    title: title ?? this.title,
    explanation: explanation ?? this.explanation,
    examples: examples ?? this.examples,
    level: level ?? this.level,
    category: category ?? this.category,
    questions: questions ?? this.questions,
  );
  GrammarTopic copyWithCompanion(GrammarTopicsCompanion data) {
    return GrammarTopic(
      id: data.id.present ? data.id.value : this.id,
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      fileOrder: data.fileOrder.present ? data.fileOrder.value : this.fileOrder,
      title: data.title.present ? data.title.value : this.title,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      examples: data.examples.present ? data.examples.value : this.examples,
      level: data.level.present ? data.level.value : this.level,
      category: data.category.present ? data.category.value : this.category,
      questions: data.questions.present ? data.questions.value : this.questions,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GrammarTopic(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('fileOrder: $fileOrder, ')
          ..write('title: $title, ')
          ..write('explanation: $explanation, ')
          ..write('examples: $examples, ')
          ..write('level: $level, ')
          ..write('category: $category, ')
          ..write('questions: $questions')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    courseId,
    fileOrder,
    title,
    explanation,
    examples,
    level,
    category,
    questions,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GrammarTopic &&
          other.id == this.id &&
          other.courseId == this.courseId &&
          other.fileOrder == this.fileOrder &&
          other.title == this.title &&
          other.explanation == this.explanation &&
          other.examples == this.examples &&
          other.level == this.level &&
          other.category == this.category &&
          other.questions == this.questions);
}

class GrammarTopicsCompanion extends UpdateCompanion<GrammarTopic> {
  final Value<int> id;
  final Value<int> courseId;
  final Value<int> fileOrder;
  final Value<String> title;
  final Value<String> explanation;
  final Value<String> examples;
  final Value<String> level;
  final Value<String> category;
  final Value<String> questions;
  const GrammarTopicsCompanion({
    this.id = const Value.absent(),
    this.courseId = const Value.absent(),
    this.fileOrder = const Value.absent(),
    this.title = const Value.absent(),
    this.explanation = const Value.absent(),
    this.examples = const Value.absent(),
    this.level = const Value.absent(),
    this.category = const Value.absent(),
    this.questions = const Value.absent(),
  });
  GrammarTopicsCompanion.insert({
    this.id = const Value.absent(),
    required int courseId,
    required int fileOrder,
    required String title,
    this.explanation = const Value.absent(),
    this.examples = const Value.absent(),
    this.level = const Value.absent(),
    this.category = const Value.absent(),
    this.questions = const Value.absent(),
  }) : courseId = Value(courseId),
       fileOrder = Value(fileOrder),
       title = Value(title);
  static Insertable<GrammarTopic> custom({
    Expression<int>? id,
    Expression<int>? courseId,
    Expression<int>? fileOrder,
    Expression<String>? title,
    Expression<String>? explanation,
    Expression<String>? examples,
    Expression<String>? level,
    Expression<String>? category,
    Expression<String>? questions,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (courseId != null) 'course_id': courseId,
      if (fileOrder != null) 'file_order': fileOrder,
      if (title != null) 'title': title,
      if (explanation != null) 'explanation': explanation,
      if (examples != null) 'examples': examples,
      if (level != null) 'level': level,
      if (category != null) 'category': category,
      if (questions != null) 'questions': questions,
    });
  }

  GrammarTopicsCompanion copyWith({
    Value<int>? id,
    Value<int>? courseId,
    Value<int>? fileOrder,
    Value<String>? title,
    Value<String>? explanation,
    Value<String>? examples,
    Value<String>? level,
    Value<String>? category,
    Value<String>? questions,
  }) {
    return GrammarTopicsCompanion(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      fileOrder: fileOrder ?? this.fileOrder,
      title: title ?? this.title,
      explanation: explanation ?? this.explanation,
      examples: examples ?? this.examples,
      level: level ?? this.level,
      category: category ?? this.category,
      questions: questions ?? this.questions,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (fileOrder.present) {
      map['file_order'] = Variable<int>(fileOrder.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (examples.present) {
      map['examples'] = Variable<String>(examples.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (questions.present) {
      map['questions'] = Variable<String>(questions.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GrammarTopicsCompanion(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('fileOrder: $fileOrder, ')
          ..write('title: $title, ')
          ..write('explanation: $explanation, ')
          ..write('examples: $examples, ')
          ..write('level: $level, ')
          ..write('category: $category, ')
          ..write('questions: $questions')
          ..write(')'))
        .toString();
  }
}

class $ConversationsTable extends Conversations
    with TableInfo<$ConversationsTable, Conversation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _courseIdMeta = const VerificationMeta(
    'courseId',
  );
  @override
  late final GeneratedColumn<int> courseId = GeneratedColumn<int>(
    'course_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES courses (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fileOrderMeta = const VerificationMeta(
    'fileOrder',
  );
  @override
  late final GeneratedColumn<int> fileOrder = GeneratedColumn<int>(
    'file_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _situationMeta = const VerificationMeta(
    'situation',
  );
  @override
  late final GeneratedColumn<String> situation = GeneratedColumn<String>(
    'situation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _linesMeta = const VerificationMeta('lines');
  @override
  late final GeneratedColumn<String> lines = GeneratedColumn<String>(
    'lines',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    courseId,
    fileOrder,
    title,
    situation,
    level,
    category,
    lines,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversations';
  @override
  VerificationContext validateIntegrity(
    Insertable<Conversation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_courseIdMeta);
    }
    if (data.containsKey('file_order')) {
      context.handle(
        _fileOrderMeta,
        fileOrder.isAcceptableOrUnknown(data['file_order']!, _fileOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_fileOrderMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('situation')) {
      context.handle(
        _situationMeta,
        situation.isAcceptableOrUnknown(data['situation']!, _situationMeta),
      );
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('lines')) {
      context.handle(
        _linesMeta,
        lines.isAcceptableOrUnknown(data['lines']!, _linesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Conversation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Conversation(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      fileOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_order'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      situation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}situation'],
      )!,
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      lines: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lines'],
      )!,
    );
  }

  @override
  $ConversationsTable createAlias(String alias) {
    return $ConversationsTable(attachedDatabase, alias);
  }
}

class Conversation extends DataClass implements Insertable<Conversation> {
  final int id;
  final int courseId;
  final int fileOrder;
  final String title;
  final String situation;
  final String level;
  final String category;

  /// Kalimatnya sebagai JSON, lihat domain/conversation.dart.
  final String lines;
  const Conversation({
    required this.id,
    required this.courseId,
    required this.fileOrder,
    required this.title,
    required this.situation,
    required this.level,
    required this.category,
    required this.lines,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['course_id'] = Variable<int>(courseId);
    map['file_order'] = Variable<int>(fileOrder);
    map['title'] = Variable<String>(title);
    map['situation'] = Variable<String>(situation);
    map['level'] = Variable<String>(level);
    map['category'] = Variable<String>(category);
    map['lines'] = Variable<String>(lines);
    return map;
  }

  ConversationsCompanion toCompanion(bool nullToAbsent) {
    return ConversationsCompanion(
      id: Value(id),
      courseId: Value(courseId),
      fileOrder: Value(fileOrder),
      title: Value(title),
      situation: Value(situation),
      level: Value(level),
      category: Value(category),
      lines: Value(lines),
    );
  }

  factory Conversation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Conversation(
      id: serializer.fromJson<int>(json['id']),
      courseId: serializer.fromJson<int>(json['courseId']),
      fileOrder: serializer.fromJson<int>(json['fileOrder']),
      title: serializer.fromJson<String>(json['title']),
      situation: serializer.fromJson<String>(json['situation']),
      level: serializer.fromJson<String>(json['level']),
      category: serializer.fromJson<String>(json['category']),
      lines: serializer.fromJson<String>(json['lines']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'courseId': serializer.toJson<int>(courseId),
      'fileOrder': serializer.toJson<int>(fileOrder),
      'title': serializer.toJson<String>(title),
      'situation': serializer.toJson<String>(situation),
      'level': serializer.toJson<String>(level),
      'category': serializer.toJson<String>(category),
      'lines': serializer.toJson<String>(lines),
    };
  }

  Conversation copyWith({
    int? id,
    int? courseId,
    int? fileOrder,
    String? title,
    String? situation,
    String? level,
    String? category,
    String? lines,
  }) => Conversation(
    id: id ?? this.id,
    courseId: courseId ?? this.courseId,
    fileOrder: fileOrder ?? this.fileOrder,
    title: title ?? this.title,
    situation: situation ?? this.situation,
    level: level ?? this.level,
    category: category ?? this.category,
    lines: lines ?? this.lines,
  );
  Conversation copyWithCompanion(ConversationsCompanion data) {
    return Conversation(
      id: data.id.present ? data.id.value : this.id,
      courseId: data.courseId.present ? data.courseId.value : this.courseId,
      fileOrder: data.fileOrder.present ? data.fileOrder.value : this.fileOrder,
      title: data.title.present ? data.title.value : this.title,
      situation: data.situation.present ? data.situation.value : this.situation,
      level: data.level.present ? data.level.value : this.level,
      category: data.category.present ? data.category.value : this.category,
      lines: data.lines.present ? data.lines.value : this.lines,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Conversation(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('fileOrder: $fileOrder, ')
          ..write('title: $title, ')
          ..write('situation: $situation, ')
          ..write('level: $level, ')
          ..write('category: $category, ')
          ..write('lines: $lines')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    courseId,
    fileOrder,
    title,
    situation,
    level,
    category,
    lines,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Conversation &&
          other.id == this.id &&
          other.courseId == this.courseId &&
          other.fileOrder == this.fileOrder &&
          other.title == this.title &&
          other.situation == this.situation &&
          other.level == this.level &&
          other.category == this.category &&
          other.lines == this.lines);
}

class ConversationsCompanion extends UpdateCompanion<Conversation> {
  final Value<int> id;
  final Value<int> courseId;
  final Value<int> fileOrder;
  final Value<String> title;
  final Value<String> situation;
  final Value<String> level;
  final Value<String> category;
  final Value<String> lines;
  const ConversationsCompanion({
    this.id = const Value.absent(),
    this.courseId = const Value.absent(),
    this.fileOrder = const Value.absent(),
    this.title = const Value.absent(),
    this.situation = const Value.absent(),
    this.level = const Value.absent(),
    this.category = const Value.absent(),
    this.lines = const Value.absent(),
  });
  ConversationsCompanion.insert({
    this.id = const Value.absent(),
    required int courseId,
    required int fileOrder,
    required String title,
    this.situation = const Value.absent(),
    this.level = const Value.absent(),
    this.category = const Value.absent(),
    this.lines = const Value.absent(),
  }) : courseId = Value(courseId),
       fileOrder = Value(fileOrder),
       title = Value(title);
  static Insertable<Conversation> custom({
    Expression<int>? id,
    Expression<int>? courseId,
    Expression<int>? fileOrder,
    Expression<String>? title,
    Expression<String>? situation,
    Expression<String>? level,
    Expression<String>? category,
    Expression<String>? lines,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (courseId != null) 'course_id': courseId,
      if (fileOrder != null) 'file_order': fileOrder,
      if (title != null) 'title': title,
      if (situation != null) 'situation': situation,
      if (level != null) 'level': level,
      if (category != null) 'category': category,
      if (lines != null) 'lines': lines,
    });
  }

  ConversationsCompanion copyWith({
    Value<int>? id,
    Value<int>? courseId,
    Value<int>? fileOrder,
    Value<String>? title,
    Value<String>? situation,
    Value<String>? level,
    Value<String>? category,
    Value<String>? lines,
  }) {
    return ConversationsCompanion(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      fileOrder: fileOrder ?? this.fileOrder,
      title: title ?? this.title,
      situation: situation ?? this.situation,
      level: level ?? this.level,
      category: category ?? this.category,
      lines: lines ?? this.lines,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (fileOrder.present) {
      map['file_order'] = Variable<int>(fileOrder.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (situation.present) {
      map['situation'] = Variable<String>(situation.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (lines.present) {
      map['lines'] = Variable<String>(lines.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationsCompanion(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('fileOrder: $fileOrder, ')
          ..write('title: $title, ')
          ..write('situation: $situation, ')
          ..write('level: $level, ')
          ..write('category: $category, ')
          ..write('lines: $lines')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  final String key;
  final String value;
  const AppSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  AppSetting copyWith({String? key, String? value}) =>
      AppSetting(key: key ?? this.key, value: value ?? this.value);
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.key == this.key &&
          other.value == this.value);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<AppSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CoursesTable courses = $CoursesTable(this);
  late final $WordsTable words = $WordsTable(this);
  late final $StudySessionsTable studySessions = $StudySessionsTable(this);
  late final $AnswerLogsTable answerLogs = $AnswerLogsTable(this);
  late final $StatusLogsTable statusLogs = $StatusLogsTable(this);
  late final $KilatRecordsTable kilatRecords = $KilatRecordsTable(this);
  late final $GrammarTopicsTable grammarTopics = $GrammarTopicsTable(this);
  late final $ConversationsTable conversations = $ConversationsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final Index wordsCourse = Index(
    'words_course',
    'CREATE INDEX words_course ON words (course_id)',
  );
  late final Index wordsNextReview = Index(
    'words_next_review',
    'CREATE INDEX words_next_review ON words (memorized, next_review_at)',
  );
  late final Index sessionsCourse = Index(
    'sessions_course',
    'CREATE INDEX sessions_course ON study_sessions (course_id, status)',
  );
  late final Index answersWord = Index(
    'answers_word',
    'CREATE INDEX answers_word ON answer_logs (word_id, at)',
  );
  late final Index answersAt = Index(
    'answers_at',
    'CREATE INDEX answers_at ON answer_logs (at)',
  );
  late final Index statusAt = Index(
    'status_at',
    'CREATE INDEX status_at ON status_logs (at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    courses,
    words,
    studySessions,
    answerLogs,
    statusLogs,
    kilatRecords,
    grammarTopics,
    conversations,
    appSettings,
    wordsCourse,
    wordsNextReview,
    sessionsCourse,
    answersWord,
    answersAt,
    statusAt,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'courses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('words', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'courses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('study_sessions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'words',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('answer_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'courses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('answer_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'study_sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('answer_logs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'words',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('status_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'courses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('status_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'courses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('kilat_records', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'courses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('grammar_topics', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'courses',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('conversations', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$CoursesTableCreateCompanionBuilder = CoursesCompanion Function({
  Value<int> id,
  required String name,
  required String language,
  Value<String> customChars,
  required DateTime createdAt,
  Value<DateTime?> lastOpenedAt,
});
typedef $$CoursesTableUpdateCompanionBuilder = CoursesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> language,
  Value<String> customChars,
  Value<DateTime> createdAt,
  Value<DateTime?> lastOpenedAt,
});

final class $$CoursesTableReferences
    extends BaseReferences<_$AppDatabase, $CoursesTable, Course> {
  $$CoursesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WordsTable, List<Word>> _wordsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.words,
    aliasName: 'courses__id__words__course_id',
  );

  $$WordsTableProcessedTableManager get wordsRefs {
    final manager = $$WordsTableTableManager(
      $_db,
      $_db.words,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_wordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$StudySessionsTable, List<StudySession>>
  _studySessionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.studySessions,
    aliasName: 'courses__id__study_sessions__course_id',
  );

  $$StudySessionsTableProcessedTableManager get studySessionsRefs {
    final manager = $$StudySessionsTableTableManager(
      $_db,
      $_db.studySessions,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_studySessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AnswerLogsTable, List<AnswerLog>>
  _answerLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.answerLogs,
    aliasName: 'courses__id__answer_logs__course_id',
  );

  $$AnswerLogsTableProcessedTableManager get answerLogsRefs {
    final manager = $$AnswerLogsTableTableManager(
      $_db,
      $_db.answerLogs,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_answerLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$StatusLogsTable, List<StatusLog>>
  _statusLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.statusLogs,
    aliasName: 'courses__id__status_logs__course_id',
  );

  $$StatusLogsTableProcessedTableManager get statusLogsRefs {
    final manager = $$StatusLogsTableTableManager(
      $_db,
      $_db.statusLogs,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_statusLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$KilatRecordsTable, List<KilatRecord>>
  _kilatRecordsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.kilatRecords,
    aliasName: 'courses__id__kilat_records__course_id',
  );

  $$KilatRecordsTableProcessedTableManager get kilatRecordsRefs {
    final manager = $$KilatRecordsTableTableManager(
      $_db,
      $_db.kilatRecords,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_kilatRecordsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GrammarTopicsTable, List<GrammarTopic>>
  _grammarTopicsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.grammarTopics,
    aliasName: 'courses__id__grammar_topics__course_id',
  );

  $$GrammarTopicsTableProcessedTableManager get grammarTopicsRefs {
    final manager = $$GrammarTopicsTableTableManager(
      $_db,
      $_db.grammarTopics,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_grammarTopicsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ConversationsTable, List<Conversation>>
  _conversationsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.conversations,
    aliasName: 'courses__id__conversations__course_id',
  );

  $$ConversationsTableProcessedTableManager get conversationsRefs {
    final manager = $$ConversationsTableTableManager(
      $_db,
      $_db.conversations,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_conversationsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CoursesTableFilterComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customChars => $composableBuilder(
    column: $table.customChars,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> wordsRefs(
    Expression<bool> Function($$WordsTableFilterComposer f) f,
  ) {
    final $$WordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.words,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WordsTableFilterComposer(
            $db: $db,
            $table: $db.words,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> studySessionsRefs(
    Expression<bool> Function($$StudySessionsTableFilterComposer f) f,
  ) {
    final $$StudySessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.studySessions,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudySessionsTableFilterComposer(
            $db: $db,
            $table: $db.studySessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> answerLogsRefs(
    Expression<bool> Function($$AnswerLogsTableFilterComposer f) f,
  ) {
    final $$AnswerLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.answerLogs,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnswerLogsTableFilterComposer(
            $db: $db,
            $table: $db.answerLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> statusLogsRefs(
    Expression<bool> Function($$StatusLogsTableFilterComposer f) f,
  ) {
    final $$StatusLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.statusLogs,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatusLogsTableFilterComposer(
            $db: $db,
            $table: $db.statusLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> kilatRecordsRefs(
    Expression<bool> Function($$KilatRecordsTableFilterComposer f) f,
  ) {
    final $$KilatRecordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kilatRecords,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KilatRecordsTableFilterComposer(
            $db: $db,
            $table: $db.kilatRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> grammarTopicsRefs(
    Expression<bool> Function($$GrammarTopicsTableFilterComposer f) f,
  ) {
    final $$GrammarTopicsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.grammarTopics,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GrammarTopicsTableFilterComposer(
            $db: $db,
            $table: $db.grammarTopics,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> conversationsRefs(
    Expression<bool> Function($$ConversationsTableFilterComposer f) f,
  ) {
    final $$ConversationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableFilterComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CoursesTableOrderingComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customChars => $composableBuilder(
    column: $table.customChars,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CoursesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CoursesTable> {
  $$CoursesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get customChars => $composableBuilder(
    column: $table.customChars,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => column,
  );

  Expression<T> wordsRefs<T extends Object>(
    Expression<T> Function($$WordsTableAnnotationComposer a) f,
  ) {
    final $$WordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.words,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WordsTableAnnotationComposer(
            $db: $db,
            $table: $db.words,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> studySessionsRefs<T extends Object>(
    Expression<T> Function($$StudySessionsTableAnnotationComposer a) f,
  ) {
    final $$StudySessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.studySessions,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudySessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.studySessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> answerLogsRefs<T extends Object>(
    Expression<T> Function($$AnswerLogsTableAnnotationComposer a) f,
  ) {
    final $$AnswerLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.answerLogs,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnswerLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.answerLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> statusLogsRefs<T extends Object>(
    Expression<T> Function($$StatusLogsTableAnnotationComposer a) f,
  ) {
    final $$StatusLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.statusLogs,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatusLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.statusLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> kilatRecordsRefs<T extends Object>(
    Expression<T> Function($$KilatRecordsTableAnnotationComposer a) f,
  ) {
    final $$KilatRecordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.kilatRecords,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$KilatRecordsTableAnnotationComposer(
            $db: $db,
            $table: $db.kilatRecords,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> grammarTopicsRefs<T extends Object>(
    Expression<T> Function($$GrammarTopicsTableAnnotationComposer a) f,
  ) {
    final $$GrammarTopicsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.grammarTopics,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GrammarTopicsTableAnnotationComposer(
            $db: $db,
            $table: $db.grammarTopics,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> conversationsRefs<T extends Object>(
    Expression<T> Function($$ConversationsTableAnnotationComposer a) f,
  ) {
    final $$ConversationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.conversations,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ConversationsTableAnnotationComposer(
            $db: $db,
            $table: $db.conversations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CoursesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CoursesTable,
          Course,
          $$CoursesTableFilterComposer,
          $$CoursesTableOrderingComposer,
          $$CoursesTableAnnotationComposer,
          $$CoursesTableCreateCompanionBuilder,
          $$CoursesTableUpdateCompanionBuilder,
          (Course, $$CoursesTableReferences),
          Course,
          PrefetchHooks Function({
            bool wordsRefs,
            bool studySessionsRefs,
            bool answerLogsRefs,
            bool statusLogsRefs,
            bool kilatRecordsRefs,
            bool grammarTopicsRefs,
            bool conversationsRefs,
          })
        > {
  $$CoursesTableTableManager(_$AppDatabase db, $CoursesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CoursesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CoursesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CoursesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> customChars = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> lastOpenedAt = const Value.absent(),
              }) => CoursesCompanion(
                id: id,
                name: name,
                language: language,
                customChars: customChars,
                createdAt: createdAt,
                lastOpenedAt: lastOpenedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String language,
                Value<String> customChars = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> lastOpenedAt = const Value.absent(),
              }) => CoursesCompanion.insert(
                id: id,
                name: name,
                language: language,
                customChars: customChars,
                createdAt: createdAt,
                lastOpenedAt: lastOpenedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CoursesTable, Course>(table),
                  $$CoursesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                wordsRefs = false,
                studySessionsRefs = false,
                answerLogsRefs = false,
                statusLogsRefs = false,
                kilatRecordsRefs = false,
                grammarTopicsRefs = false,
                conversationsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (wordsRefs) db.words,
                    if (studySessionsRefs) db.studySessions,
                    if (answerLogsRefs) db.answerLogs,
                    if (statusLogsRefs) db.statusLogs,
                    if (kilatRecordsRefs) db.kilatRecords,
                    if (grammarTopicsRefs) db.grammarTopics,
                    if (conversationsRefs) db.conversations,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (wordsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          Word,
                          $WordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._wordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(db, table, p0).wordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (studySessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          StudySession,
                          $StudySessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._studySessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).studySessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (answerLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          AnswerLog,
                          $AnswerLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._answerLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).answerLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (statusLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          StatusLog,
                          $StatusLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._statusLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).statusLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (kilatRecordsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          KilatRecord,
                          $KilatRecordsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._kilatRecordsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).kilatRecordsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (grammarTopicsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          GrammarTopic,
                          $GrammarTopicsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._grammarTopicsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).grammarTopicsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (conversationsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          Conversation,
                          $ConversationsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._conversationsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).conversationsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CoursesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CoursesTable,
      Course,
      $$CoursesTableFilterComposer,
      $$CoursesTableOrderingComposer,
      $$CoursesTableAnnotationComposer,
      $$CoursesTableCreateCompanionBuilder,
      $$CoursesTableUpdateCompanionBuilder,
      (Course, $$CoursesTableReferences),
      Course,
      PrefetchHooks Function({
        bool wordsRefs,
        bool studySessionsRefs,
        bool answerLogsRefs,
        bool statusLogsRefs,
        bool kilatRecordsRefs,
        bool grammarTopicsRefs,
        bool conversationsRefs,
      })
    >;
typedef $$WordsTableCreateCompanionBuilder = WordsCompanion Function({
  Value<int> id,
  required int courseId,
  required int fileOrder,
  required String indonesian,
  required String foreign,
  Value<String> reading,
  Value<String> example,
  Value<String> exampleMeaning,
  Value<String> mnemonic,
  Value<String> note,
  Value<String> category,
  Value<bool> starred,
  Value<bool> memorized,
  Value<int> level,
  Value<DateTime?> memorizedAt,
  Value<DateTime?> lastReviewedAt,
  Value<DateTime?> nextReviewAt,
});
typedef $$WordsTableUpdateCompanionBuilder = WordsCompanion Function({
  Value<int> id,
  Value<int> courseId,
  Value<int> fileOrder,
  Value<String> indonesian,
  Value<String> foreign,
  Value<String> reading,
  Value<String> example,
  Value<String> exampleMeaning,
  Value<String> mnemonic,
  Value<String> note,
  Value<String> category,
  Value<bool> starred,
  Value<bool> memorized,
  Value<int> level,
  Value<DateTime?> memorizedAt,
  Value<DateTime?> lastReviewedAt,
  Value<DateTime?> nextReviewAt,
});

final class $$WordsTableReferences
    extends BaseReferences<_$AppDatabase, $WordsTable, Word> {
  $$WordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('words__course_id__courses__id');

  $$CoursesTableProcessedTableManager get courseId {
    final $_column = $_itemColumn<int>('course_id')!;

    final manager = $$CoursesTableTableManager(
      $_db,
      $_db.courses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_courseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$AnswerLogsTable, List<AnswerLog>>
  _answerLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.answerLogs,
    aliasName: 'words__id__answer_logs__word_id',
  );

  $$AnswerLogsTableProcessedTableManager get answerLogsRefs {
    final manager = $$AnswerLogsTableTableManager(
      $_db,
      $_db.answerLogs,
    ).filter((f) => f.wordId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_answerLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$StatusLogsTable, List<StatusLog>>
  _statusLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.statusLogs,
    aliasName: 'words__id__status_logs__word_id',
  );

  $$StatusLogsTableProcessedTableManager get statusLogsRefs {
    final manager = $$StatusLogsTableTableManager(
      $_db,
      $_db.statusLogs,
    ).filter((f) => f.wordId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_statusLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$WordsTableFilterComposer extends Composer<_$AppDatabase, $WordsTable> {
  $$WordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileOrder => $composableBuilder(
    column: $table.fileOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get indonesian => $composableBuilder(
    column: $table.indonesian,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get foreign => $composableBuilder(
    column: $table.foreign,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get example => $composableBuilder(
    column: $table.example,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleMeaning => $composableBuilder(
    column: $table.exampleMeaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mnemonic => $composableBuilder(
    column: $table.mnemonic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get starred => $composableBuilder(
    column: $table.starred,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get memorized => $composableBuilder(
    column: $table.memorized,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get memorizedAt => $composableBuilder(
    column: $table.memorizedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextReviewAt => $composableBuilder(
    column: $table.nextReviewAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CoursesTableFilterComposer get courseId {
    final $$CoursesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableFilterComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> answerLogsRefs(
    Expression<bool> Function($$AnswerLogsTableFilterComposer f) f,
  ) {
    final $$AnswerLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.answerLogs,
      getReferencedColumn: (t) => t.wordId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnswerLogsTableFilterComposer(
            $db: $db,
            $table: $db.answerLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> statusLogsRefs(
    Expression<bool> Function($$StatusLogsTableFilterComposer f) f,
  ) {
    final $$StatusLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.statusLogs,
      getReferencedColumn: (t) => t.wordId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatusLogsTableFilterComposer(
            $db: $db,
            $table: $db.statusLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WordsTableOrderingComposer
    extends Composer<_$AppDatabase, $WordsTable> {
  $$WordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileOrder => $composableBuilder(
    column: $table.fileOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get indonesian => $composableBuilder(
    column: $table.indonesian,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get foreign => $composableBuilder(
    column: $table.foreign,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get example => $composableBuilder(
    column: $table.example,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleMeaning => $composableBuilder(
    column: $table.exampleMeaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mnemonic => $composableBuilder(
    column: $table.mnemonic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get starred => $composableBuilder(
    column: $table.starred,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get memorized => $composableBuilder(
    column: $table.memorized,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get memorizedAt => $composableBuilder(
    column: $table.memorizedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextReviewAt => $composableBuilder(
    column: $table.nextReviewAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CoursesTableOrderingComposer get courseId {
    final $$CoursesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableOrderingComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WordsTable> {
  $$WordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get fileOrder =>
      $composableBuilder(column: $table.fileOrder, builder: (column) => column);

  GeneratedColumn<String> get indonesian => $composableBuilder(
    column: $table.indonesian,
    builder: (column) => column,
  );

  GeneratedColumn<String> get foreign =>
      $composableBuilder(column: $table.foreign, builder: (column) => column);

  GeneratedColumn<String> get reading =>
      $composableBuilder(column: $table.reading, builder: (column) => column);

  GeneratedColumn<String> get example =>
      $composableBuilder(column: $table.example, builder: (column) => column);

  GeneratedColumn<String> get exampleMeaning => $composableBuilder(
    column: $table.exampleMeaning,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mnemonic =>
      $composableBuilder(column: $table.mnemonic, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<bool> get starred =>
      $composableBuilder(column: $table.starred, builder: (column) => column);

  GeneratedColumn<bool> get memorized =>
      $composableBuilder(column: $table.memorized, builder: (column) => column);

  GeneratedColumn<int> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<DateTime> get memorizedAt => $composableBuilder(
    column: $table.memorizedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextReviewAt => $composableBuilder(
    column: $table.nextReviewAt,
    builder: (column) => column,
  );

  $$CoursesTableAnnotationComposer get courseId {
    final $$CoursesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableAnnotationComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> answerLogsRefs<T extends Object>(
    Expression<T> Function($$AnswerLogsTableAnnotationComposer a) f,
  ) {
    final $$AnswerLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.answerLogs,
      getReferencedColumn: (t) => t.wordId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnswerLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.answerLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> statusLogsRefs<T extends Object>(
    Expression<T> Function($$StatusLogsTableAnnotationComposer a) f,
  ) {
    final $$StatusLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.statusLogs,
      getReferencedColumn: (t) => t.wordId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StatusLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.statusLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$WordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WordsTable,
          Word,
          $$WordsTableFilterComposer,
          $$WordsTableOrderingComposer,
          $$WordsTableAnnotationComposer,
          $$WordsTableCreateCompanionBuilder,
          $$WordsTableUpdateCompanionBuilder,
          (Word, $$WordsTableReferences),
          Word,
          PrefetchHooks Function({
            bool courseId,
            bool answerLogsRefs,
            bool statusLogsRefs,
          })
        > {
  $$WordsTableTableManager(_$AppDatabase db, $WordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> courseId = const Value.absent(),
                Value<int> fileOrder = const Value.absent(),
                Value<String> indonesian = const Value.absent(),
                Value<String> foreign = const Value.absent(),
                Value<String> reading = const Value.absent(),
                Value<String> example = const Value.absent(),
                Value<String> exampleMeaning = const Value.absent(),
                Value<String> mnemonic = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<bool> starred = const Value.absent(),
                Value<bool> memorized = const Value.absent(),
                Value<int> level = const Value.absent(),
                Value<DateTime?> memorizedAt = const Value.absent(),
                Value<DateTime?> lastReviewedAt = const Value.absent(),
                Value<DateTime?> nextReviewAt = const Value.absent(),
              }) => WordsCompanion(
                id: id,
                courseId: courseId,
                fileOrder: fileOrder,
                indonesian: indonesian,
                foreign: foreign,
                reading: reading,
                example: example,
                exampleMeaning: exampleMeaning,
                mnemonic: mnemonic,
                note: note,
                category: category,
                starred: starred,
                memorized: memorized,
                level: level,
                memorizedAt: memorizedAt,
                lastReviewedAt: lastReviewedAt,
                nextReviewAt: nextReviewAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int courseId,
                required int fileOrder,
                required String indonesian,
                required String foreign,
                Value<String> reading = const Value.absent(),
                Value<String> example = const Value.absent(),
                Value<String> exampleMeaning = const Value.absent(),
                Value<String> mnemonic = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<bool> starred = const Value.absent(),
                Value<bool> memorized = const Value.absent(),
                Value<int> level = const Value.absent(),
                Value<DateTime?> memorizedAt = const Value.absent(),
                Value<DateTime?> lastReviewedAt = const Value.absent(),
                Value<DateTime?> nextReviewAt = const Value.absent(),
              }) => WordsCompanion.insert(
                id: id,
                courseId: courseId,
                fileOrder: fileOrder,
                indonesian: indonesian,
                foreign: foreign,
                reading: reading,
                example: example,
                exampleMeaning: exampleMeaning,
                mnemonic: mnemonic,
                note: note,
                category: category,
                starred: starred,
                memorized: memorized,
                level: level,
                memorizedAt: memorizedAt,
                lastReviewedAt: lastReviewedAt,
                nextReviewAt: nextReviewAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WordsTable, Word>(table),
                  $$WordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                courseId = false,
                answerLogsRefs = false,
                statusLogsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (answerLogsRefs) db.answerLogs,
                    if (statusLogsRefs) db.statusLogs,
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
                        if (courseId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.courseId,
                            referencedTable: $$WordsTableReferences
                                ._courseIdTable(db),
                            referencedColumn: $$WordsTableReferences
                                ._courseIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (answerLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          Word,
                          $WordsTable,
                          AnswerLog,
                          $AnswerLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WordsTableReferences
                              ._answerLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WordsTableReferences(
                                db,
                                table,
                                p0,
                              ).answerLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'word_id',
                          typedResults: items,
                        ),
                      if (statusLogsRefs)
                        await $_getPrefetchedDataByColumns<
                          Word,
                          $WordsTable,
                          StatusLog,
                          $StatusLogsTable
                        >(
                          currentTable: table,
                          referencedTable: $$WordsTableReferences
                              ._statusLogsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$WordsTableReferences(
                                db,
                                table,
                                p0,
                              ).statusLogsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'word_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$WordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WordsTable,
      Word,
      $$WordsTableFilterComposer,
      $$WordsTableOrderingComposer,
      $$WordsTableAnnotationComposer,
      $$WordsTableCreateCompanionBuilder,
      $$WordsTableUpdateCompanionBuilder,
      (Word, $$WordsTableReferences),
      Word,
      PrefetchHooks Function({
        bool courseId,
        bool answerLogsRefs,
        bool statusLogsRefs,
      })
    >;
typedef $$StudySessionsTableCreateCompanionBuilder =
    StudySessionsCompanion Function({
      Value<int> id,
      Value<int?> courseId,
      required String kind,
      required String mode,
      required String direction,
      Value<String> options,
      required String state,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
      Value<int> activeMs,
      Value<String> status,
    });
typedef $$StudySessionsTableUpdateCompanionBuilder =
    StudySessionsCompanion Function({
      Value<int> id,
      Value<int?> courseId,
      Value<String> kind,
      Value<String> mode,
      Value<String> direction,
      Value<String> options,
      Value<String> state,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<int> activeMs,
      Value<String> status,
    });

final class $$StudySessionsTableReferences
    extends BaseReferences<_$AppDatabase, $StudySessionsTable, StudySession> {
  $$StudySessionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('study_sessions__course_id__courses__id');

  $$CoursesTableProcessedTableManager? get courseId {
    final $_column = $_itemColumn<int>('course_id');
    if ($_column == null) return null;
    final manager = $$CoursesTableTableManager(
      $_db,
      $_db.courses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_courseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$AnswerLogsTable, List<AnswerLog>>
  _answerLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.answerLogs,
    aliasName: 'study_sessions__id__answer_logs__session_id',
  );

  $$AnswerLogsTableProcessedTableManager get answerLogsRefs {
    final manager = $$AnswerLogsTableTableManager(
      $_db,
      $_db.answerLogs,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_answerLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$StudySessionsTableFilterComposer
    extends Composer<_$AppDatabase, $StudySessionsTable> {
  $$StudySessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get options => $composableBuilder(
    column: $table.options,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get activeMs => $composableBuilder(
    column: $table.activeMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  $$CoursesTableFilterComposer get courseId {
    final $$CoursesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableFilterComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> answerLogsRefs(
    Expression<bool> Function($$AnswerLogsTableFilterComposer f) f,
  ) {
    final $$AnswerLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.answerLogs,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnswerLogsTableFilterComposer(
            $db: $db,
            $table: $db.answerLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StudySessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $StudySessionsTable> {
  $$StudySessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get options => $composableBuilder(
    column: $table.options,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get activeMs => $composableBuilder(
    column: $table.activeMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  $$CoursesTableOrderingComposer get courseId {
    final $$CoursesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableOrderingComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StudySessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StudySessionsTable> {
  $$StudySessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<String> get options =>
      $composableBuilder(column: $table.options, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<int> get activeMs =>
      $composableBuilder(column: $table.activeMs, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  $$CoursesTableAnnotationComposer get courseId {
    final $$CoursesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableAnnotationComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> answerLogsRefs<T extends Object>(
    Expression<T> Function($$AnswerLogsTableAnnotationComposer a) f,
  ) {
    final $$AnswerLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.answerLogs,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AnswerLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.answerLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$StudySessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StudySessionsTable,
          StudySession,
          $$StudySessionsTableFilterComposer,
          $$StudySessionsTableOrderingComposer,
          $$StudySessionsTableAnnotationComposer,
          $$StudySessionsTableCreateCompanionBuilder,
          $$StudySessionsTableUpdateCompanionBuilder,
          (StudySession, $$StudySessionsTableReferences),
          StudySession,
          PrefetchHooks Function({bool courseId, bool answerLogsRefs})
        > {
  $$StudySessionsTableTableManager(_$AppDatabase db, $StudySessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudySessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudySessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudySessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> courseId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<String> options = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> activeMs = const Value.absent(),
                Value<String> status = const Value.absent(),
              }) => StudySessionsCompanion(
                id: id,
                courseId: courseId,
                kind: kind,
                mode: mode,
                direction: direction,
                options: options,
                state: state,
                startedAt: startedAt,
                endedAt: endedAt,
                activeMs: activeMs,
                status: status,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> courseId = const Value.absent(),
                required String kind,
                required String mode,
                required String direction,
                Value<String> options = const Value.absent(),
                required String state,
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                Value<int> activeMs = const Value.absent(),
                Value<String> status = const Value.absent(),
              }) => StudySessionsCompanion.insert(
                id: id,
                courseId: courseId,
                kind: kind,
                mode: mode,
                direction: direction,
                options: options,
                state: state,
                startedAt: startedAt,
                endedAt: endedAt,
                activeMs: activeMs,
                status: status,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StudySessionsTable, StudySession>(table),
                  $$StudySessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({courseId = false, answerLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (answerLogsRefs) db.answerLogs],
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
                    if (courseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.courseId,
                        referencedTable: $$StudySessionsTableReferences
                            ._courseIdTable(db),
                        referencedColumn: $$StudySessionsTableReferences
                            ._courseIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (answerLogsRefs)
                    await $_getPrefetchedDataByColumns<
                      StudySession,
                      $StudySessionsTable,
                      AnswerLog,
                      $AnswerLogsTable
                    >(
                      currentTable: table,
                      referencedTable: $$StudySessionsTableReferences
                          ._answerLogsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$StudySessionsTableReferences(
                            db,
                            table,
                            p0,
                          ).answerLogsRefs,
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

typedef $$StudySessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StudySessionsTable,
      StudySession,
      $$StudySessionsTableFilterComposer,
      $$StudySessionsTableOrderingComposer,
      $$StudySessionsTableAnnotationComposer,
      $$StudySessionsTableCreateCompanionBuilder,
      $$StudySessionsTableUpdateCompanionBuilder,
      (StudySession, $$StudySessionsTableReferences),
      StudySession,
      PrefetchHooks Function({bool courseId, bool answerLogsRefs})
    >;
typedef $$AnswerLogsTableCreateCompanionBuilder = AnswerLogsCompanion Function({
  Value<int> id,
  required int wordId,
  required int courseId,
  Value<int?> sessionId,
  required DateTime at,
  required String context,
  required String mode,
  required String direction,
  required bool firstAttempt,
  required String result,
  required bool usedHint,
  Value<bool> wasDue,
  Value<int?> confusedWith,
  Value<int> activeMs,
});
typedef $$AnswerLogsTableUpdateCompanionBuilder = AnswerLogsCompanion Function({
  Value<int> id,
  Value<int> wordId,
  Value<int> courseId,
  Value<int?> sessionId,
  Value<DateTime> at,
  Value<String> context,
  Value<String> mode,
  Value<String> direction,
  Value<bool> firstAttempt,
  Value<String> result,
  Value<bool> usedHint,
  Value<bool> wasDue,
  Value<int?> confusedWith,
  Value<int> activeMs,
});

final class $$AnswerLogsTableReferences
    extends BaseReferences<_$AppDatabase, $AnswerLogsTable, AnswerLog> {
  $$AnswerLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WordsTable _wordIdTable(_$AppDatabase db) =>
      db.words.createAlias('answer_logs__word_id__words__id');

  $$WordsTableProcessedTableManager get wordId {
    final $_column = $_itemColumn<int>('word_id')!;

    final manager = $$WordsTableTableManager(
      $_db,
      $_db.words,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_wordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('answer_logs__course_id__courses__id');

  $$CoursesTableProcessedTableManager get courseId {
    final $_column = $_itemColumn<int>('course_id')!;

    final manager = $$CoursesTableTableManager(
      $_db,
      $_db.courses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_courseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $StudySessionsTable _sessionIdTable(_$AppDatabase db) => db
      .studySessions
      .createAlias('answer_logs__session_id__study_sessions__id');

  $$StudySessionsTableProcessedTableManager? get sessionId {
    final $_column = $_itemColumn<int>('session_id');
    if ($_column == null) return null;
    final manager = $$StudySessionsTableTableManager(
      $_db,
      $_db.studySessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AnswerLogsTableFilterComposer
    extends Composer<_$AppDatabase, $AnswerLogsTable> {
  $$AnswerLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get context => $composableBuilder(
    column: $table.context,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get firstAttempt => $composableBuilder(
    column: $table.firstAttempt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get usedHint => $composableBuilder(
    column: $table.usedHint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get wasDue => $composableBuilder(
    column: $table.wasDue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confusedWith => $composableBuilder(
    column: $table.confusedWith,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get activeMs => $composableBuilder(
    column: $table.activeMs,
    builder: (column) => ColumnFilters(column),
  );

  $$WordsTableFilterComposer get wordId {
    final $$WordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.wordId,
      referencedTable: $db.words,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WordsTableFilterComposer(
            $db: $db,
            $table: $db.words,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CoursesTableFilterComposer get courseId {
    final $$CoursesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableFilterComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StudySessionsTableFilterComposer get sessionId {
    final $$StudySessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.studySessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudySessionsTableFilterComposer(
            $db: $db,
            $table: $db.studySessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnswerLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $AnswerLogsTable> {
  $$AnswerLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get context => $composableBuilder(
    column: $table.context,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get firstAttempt => $composableBuilder(
    column: $table.firstAttempt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get usedHint => $composableBuilder(
    column: $table.usedHint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get wasDue => $composableBuilder(
    column: $table.wasDue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confusedWith => $composableBuilder(
    column: $table.confusedWith,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get activeMs => $composableBuilder(
    column: $table.activeMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$WordsTableOrderingComposer get wordId {
    final $$WordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.wordId,
      referencedTable: $db.words,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WordsTableOrderingComposer(
            $db: $db,
            $table: $db.words,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CoursesTableOrderingComposer get courseId {
    final $$CoursesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableOrderingComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StudySessionsTableOrderingComposer get sessionId {
    final $$StudySessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.studySessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudySessionsTableOrderingComposer(
            $db: $db,
            $table: $db.studySessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnswerLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AnswerLogsTable> {
  $$AnswerLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get context =>
      $composableBuilder(column: $table.context, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<bool> get firstAttempt => $composableBuilder(
    column: $table.firstAttempt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get result =>
      $composableBuilder(column: $table.result, builder: (column) => column);

  GeneratedColumn<bool> get usedHint =>
      $composableBuilder(column: $table.usedHint, builder: (column) => column);

  GeneratedColumn<bool> get wasDue =>
      $composableBuilder(column: $table.wasDue, builder: (column) => column);

  GeneratedColumn<int> get confusedWith => $composableBuilder(
    column: $table.confusedWith,
    builder: (column) => column,
  );

  GeneratedColumn<int> get activeMs =>
      $composableBuilder(column: $table.activeMs, builder: (column) => column);

  $$WordsTableAnnotationComposer get wordId {
    final $$WordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.wordId,
      referencedTable: $db.words,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WordsTableAnnotationComposer(
            $db: $db,
            $table: $db.words,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CoursesTableAnnotationComposer get courseId {
    final $$CoursesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableAnnotationComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$StudySessionsTableAnnotationComposer get sessionId {
    final $$StudySessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.studySessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$StudySessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.studySessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AnswerLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AnswerLogsTable,
          AnswerLog,
          $$AnswerLogsTableFilterComposer,
          $$AnswerLogsTableOrderingComposer,
          $$AnswerLogsTableAnnotationComposer,
          $$AnswerLogsTableCreateCompanionBuilder,
          $$AnswerLogsTableUpdateCompanionBuilder,
          (AnswerLog, $$AnswerLogsTableReferences),
          AnswerLog,
          PrefetchHooks Function({bool wordId, bool courseId, bool sessionId})
        > {
  $$AnswerLogsTableTableManager(_$AppDatabase db, $AnswerLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AnswerLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AnswerLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AnswerLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> wordId = const Value.absent(),
                Value<int> courseId = const Value.absent(),
                Value<int?> sessionId = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<String> context = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> direction = const Value.absent(),
                Value<bool> firstAttempt = const Value.absent(),
                Value<String> result = const Value.absent(),
                Value<bool> usedHint = const Value.absent(),
                Value<bool> wasDue = const Value.absent(),
                Value<int?> confusedWith = const Value.absent(),
                Value<int> activeMs = const Value.absent(),
              }) => AnswerLogsCompanion(
                id: id,
                wordId: wordId,
                courseId: courseId,
                sessionId: sessionId,
                at: at,
                context: context,
                mode: mode,
                direction: direction,
                firstAttempt: firstAttempt,
                result: result,
                usedHint: usedHint,
                wasDue: wasDue,
                confusedWith: confusedWith,
                activeMs: activeMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int wordId,
                required int courseId,
                Value<int?> sessionId = const Value.absent(),
                required DateTime at,
                required String context,
                required String mode,
                required String direction,
                required bool firstAttempt,
                required String result,
                required bool usedHint,
                Value<bool> wasDue = const Value.absent(),
                Value<int?> confusedWith = const Value.absent(),
                Value<int> activeMs = const Value.absent(),
              }) => AnswerLogsCompanion.insert(
                id: id,
                wordId: wordId,
                courseId: courseId,
                sessionId: sessionId,
                at: at,
                context: context,
                mode: mode,
                direction: direction,
                firstAttempt: firstAttempt,
                result: result,
                usedHint: usedHint,
                wasDue: wasDue,
                confusedWith: confusedWith,
                activeMs: activeMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AnswerLogsTable, AnswerLog>(table),
                  $$AnswerLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({wordId = false, courseId = false, sessionId = false}) {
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
                        if (wordId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.wordId,
                            referencedTable: $$AnswerLogsTableReferences
                                ._wordIdTable(db),
                            referencedColumn: $$AnswerLogsTableReferences
                                ._wordIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (courseId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.courseId,
                            referencedTable: $$AnswerLogsTableReferences
                                ._courseIdTable(db),
                            referencedColumn: $$AnswerLogsTableReferences
                                ._courseIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (sessionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.sessionId,
                            referencedTable: $$AnswerLogsTableReferences
                                ._sessionIdTable(db),
                            referencedColumn: $$AnswerLogsTableReferences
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

typedef $$AnswerLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AnswerLogsTable,
      AnswerLog,
      $$AnswerLogsTableFilterComposer,
      $$AnswerLogsTableOrderingComposer,
      $$AnswerLogsTableAnnotationComposer,
      $$AnswerLogsTableCreateCompanionBuilder,
      $$AnswerLogsTableUpdateCompanionBuilder,
      (AnswerLog, $$AnswerLogsTableReferences),
      AnswerLog,
      PrefetchHooks Function({bool wordId, bool courseId, bool sessionId})
    >;
typedef $$StatusLogsTableCreateCompanionBuilder = StatusLogsCompanion Function({
  Value<int> id,
  required int wordId,
  required int courseId,
  required DateTime at,
  required bool up,
});
typedef $$StatusLogsTableUpdateCompanionBuilder = StatusLogsCompanion Function({
  Value<int> id,
  Value<int> wordId,
  Value<int> courseId,
  Value<DateTime> at,
  Value<bool> up,
});

final class $$StatusLogsTableReferences
    extends BaseReferences<_$AppDatabase, $StatusLogsTable, StatusLog> {
  $$StatusLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $WordsTable _wordIdTable(_$AppDatabase db) =>
      db.words.createAlias('status_logs__word_id__words__id');

  $$WordsTableProcessedTableManager get wordId {
    final $_column = $_itemColumn<int>('word_id')!;

    final manager = $$WordsTableTableManager(
      $_db,
      $_db.words,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_wordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('status_logs__course_id__courses__id');

  $$CoursesTableProcessedTableManager get courseId {
    final $_column = $_itemColumn<int>('course_id')!;

    final manager = $$CoursesTableTableManager(
      $_db,
      $_db.courses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_courseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$StatusLogsTableFilterComposer
    extends Composer<_$AppDatabase, $StatusLogsTable> {
  $$StatusLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get up => $composableBuilder(
    column: $table.up,
    builder: (column) => ColumnFilters(column),
  );

  $$WordsTableFilterComposer get wordId {
    final $$WordsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.wordId,
      referencedTable: $db.words,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WordsTableFilterComposer(
            $db: $db,
            $table: $db.words,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CoursesTableFilterComposer get courseId {
    final $$CoursesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableFilterComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StatusLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $StatusLogsTable> {
  $$StatusLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get up => $composableBuilder(
    column: $table.up,
    builder: (column) => ColumnOrderings(column),
  );

  $$WordsTableOrderingComposer get wordId {
    final $$WordsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.wordId,
      referencedTable: $db.words,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WordsTableOrderingComposer(
            $db: $db,
            $table: $db.words,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CoursesTableOrderingComposer get courseId {
    final $$CoursesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableOrderingComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StatusLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StatusLogsTable> {
  $$StatusLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<bool> get up =>
      $composableBuilder(column: $table.up, builder: (column) => column);

  $$WordsTableAnnotationComposer get wordId {
    final $$WordsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.wordId,
      referencedTable: $db.words,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WordsTableAnnotationComposer(
            $db: $db,
            $table: $db.words,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CoursesTableAnnotationComposer get courseId {
    final $$CoursesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableAnnotationComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$StatusLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StatusLogsTable,
          StatusLog,
          $$StatusLogsTableFilterComposer,
          $$StatusLogsTableOrderingComposer,
          $$StatusLogsTableAnnotationComposer,
          $$StatusLogsTableCreateCompanionBuilder,
          $$StatusLogsTableUpdateCompanionBuilder,
          (StatusLog, $$StatusLogsTableReferences),
          StatusLog,
          PrefetchHooks Function({bool wordId, bool courseId})
        > {
  $$StatusLogsTableTableManager(_$AppDatabase db, $StatusLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StatusLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StatusLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StatusLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> wordId = const Value.absent(),
                Value<int> courseId = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<bool> up = const Value.absent(),
              }) => StatusLogsCompanion(
                id: id,
                wordId: wordId,
                courseId: courseId,
                at: at,
                up: up,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int wordId,
                required int courseId,
                required DateTime at,
                required bool up,
              }) => StatusLogsCompanion.insert(
                id: id,
                wordId: wordId,
                courseId: courseId,
                at: at,
                up: up,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StatusLogsTable, StatusLog>(table),
                  $$StatusLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({wordId = false, courseId = false}) {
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
                    if (wordId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.wordId,
                        referencedTable: $$StatusLogsTableReferences
                            ._wordIdTable(db),
                        referencedColumn: $$StatusLogsTableReferences
                            ._wordIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (courseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.courseId,
                        referencedTable: $$StatusLogsTableReferences
                            ._courseIdTable(db),
                        referencedColumn: $$StatusLogsTableReferences
                            ._courseIdTable(db)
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

typedef $$StatusLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StatusLogsTable,
      StatusLog,
      $$StatusLogsTableFilterComposer,
      $$StatusLogsTableOrderingComposer,
      $$StatusLogsTableAnnotationComposer,
      $$StatusLogsTableCreateCompanionBuilder,
      $$StatusLogsTableUpdateCompanionBuilder,
      (StatusLog, $$StatusLogsTableReferences),
      StatusLog,
      PrefetchHooks Function({bool wordId, bool courseId})
    >;
typedef $$KilatRecordsTableCreateCompanionBuilder =
    KilatRecordsCompanion Function({
      Value<int> courseId,
      required int bestScore,
      required DateTime achievedAt,
    });
typedef $$KilatRecordsTableUpdateCompanionBuilder =
    KilatRecordsCompanion Function({
      Value<int> courseId,
      Value<int> bestScore,
      Value<DateTime> achievedAt,
    });

final class $$KilatRecordsTableReferences
    extends BaseReferences<_$AppDatabase, $KilatRecordsTable, KilatRecord> {
  $$KilatRecordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('kilat_records__course_id__courses__id');

  $$CoursesTableProcessedTableManager get courseId {
    final $_column = $_itemColumn<int>('course_id')!;

    final manager = $$CoursesTableTableManager(
      $_db,
      $_db.courses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_courseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$KilatRecordsTableFilterComposer
    extends Composer<_$AppDatabase, $KilatRecordsTable> {
  $$KilatRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get bestScore => $composableBuilder(
    column: $table.bestScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get achievedAt => $composableBuilder(
    column: $table.achievedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CoursesTableFilterComposer get courseId {
    final $$CoursesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableFilterComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KilatRecordsTableOrderingComposer
    extends Composer<_$AppDatabase, $KilatRecordsTable> {
  $$KilatRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get bestScore => $composableBuilder(
    column: $table.bestScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get achievedAt => $composableBuilder(
    column: $table.achievedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CoursesTableOrderingComposer get courseId {
    final $$CoursesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableOrderingComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KilatRecordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $KilatRecordsTable> {
  $$KilatRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get bestScore =>
      $composableBuilder(column: $table.bestScore, builder: (column) => column);

  GeneratedColumn<DateTime> get achievedAt => $composableBuilder(
    column: $table.achievedAt,
    builder: (column) => column,
  );

  $$CoursesTableAnnotationComposer get courseId {
    final $$CoursesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableAnnotationComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$KilatRecordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KilatRecordsTable,
          KilatRecord,
          $$KilatRecordsTableFilterComposer,
          $$KilatRecordsTableOrderingComposer,
          $$KilatRecordsTableAnnotationComposer,
          $$KilatRecordsTableCreateCompanionBuilder,
          $$KilatRecordsTableUpdateCompanionBuilder,
          (KilatRecord, $$KilatRecordsTableReferences),
          KilatRecord,
          PrefetchHooks Function({bool courseId})
        > {
  $$KilatRecordsTableTableManager(_$AppDatabase db, $KilatRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KilatRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KilatRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KilatRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> courseId = const Value.absent(),
                Value<int> bestScore = const Value.absent(),
                Value<DateTime> achievedAt = const Value.absent(),
              }) => KilatRecordsCompanion(
                courseId: courseId,
                bestScore: bestScore,
                achievedAt: achievedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> courseId = const Value.absent(),
                required int bestScore,
                required DateTime achievedAt,
              }) => KilatRecordsCompanion.insert(
                courseId: courseId,
                bestScore: bestScore,
                achievedAt: achievedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KilatRecordsTable, KilatRecord>(table),
                  $$KilatRecordsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({courseId = false}) {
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
                    if (courseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.courseId,
                        referencedTable: $$KilatRecordsTableReferences
                            ._courseIdTable(db),
                        referencedColumn: $$KilatRecordsTableReferences
                            ._courseIdTable(db)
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

typedef $$KilatRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KilatRecordsTable,
      KilatRecord,
      $$KilatRecordsTableFilterComposer,
      $$KilatRecordsTableOrderingComposer,
      $$KilatRecordsTableAnnotationComposer,
      $$KilatRecordsTableCreateCompanionBuilder,
      $$KilatRecordsTableUpdateCompanionBuilder,
      (KilatRecord, $$KilatRecordsTableReferences),
      KilatRecord,
      PrefetchHooks Function({bool courseId})
    >;
typedef $$GrammarTopicsTableCreateCompanionBuilder =
    GrammarTopicsCompanion Function({
      Value<int> id,
      required int courseId,
      required int fileOrder,
      required String title,
      Value<String> explanation,
      Value<String> examples,
      Value<String> level,
      Value<String> category,
      Value<String> questions,
    });
typedef $$GrammarTopicsTableUpdateCompanionBuilder =
    GrammarTopicsCompanion Function({
      Value<int> id,
      Value<int> courseId,
      Value<int> fileOrder,
      Value<String> title,
      Value<String> explanation,
      Value<String> examples,
      Value<String> level,
      Value<String> category,
      Value<String> questions,
    });

final class $$GrammarTopicsTableReferences
    extends BaseReferences<_$AppDatabase, $GrammarTopicsTable, GrammarTopic> {
  $$GrammarTopicsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('grammar_topics__course_id__courses__id');

  $$CoursesTableProcessedTableManager get courseId {
    final $_column = $_itemColumn<int>('course_id')!;

    final manager = $$CoursesTableTableManager(
      $_db,
      $_db.courses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_courseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GrammarTopicsTableFilterComposer
    extends Composer<_$AppDatabase, $GrammarTopicsTable> {
  $$GrammarTopicsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileOrder => $composableBuilder(
    column: $table.fileOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get examples => $composableBuilder(
    column: $table.examples,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get questions => $composableBuilder(
    column: $table.questions,
    builder: (column) => ColumnFilters(column),
  );

  $$CoursesTableFilterComposer get courseId {
    final $$CoursesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableFilterComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrammarTopicsTableOrderingComposer
    extends Composer<_$AppDatabase, $GrammarTopicsTable> {
  $$GrammarTopicsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileOrder => $composableBuilder(
    column: $table.fileOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get examples => $composableBuilder(
    column: $table.examples,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get questions => $composableBuilder(
    column: $table.questions,
    builder: (column) => ColumnOrderings(column),
  );

  $$CoursesTableOrderingComposer get courseId {
    final $$CoursesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableOrderingComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrammarTopicsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GrammarTopicsTable> {
  $$GrammarTopicsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get fileOrder =>
      $composableBuilder(column: $table.fileOrder, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get examples =>
      $composableBuilder(column: $table.examples, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get questions =>
      $composableBuilder(column: $table.questions, builder: (column) => column);

  $$CoursesTableAnnotationComposer get courseId {
    final $$CoursesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableAnnotationComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GrammarTopicsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GrammarTopicsTable,
          GrammarTopic,
          $$GrammarTopicsTableFilterComposer,
          $$GrammarTopicsTableOrderingComposer,
          $$GrammarTopicsTableAnnotationComposer,
          $$GrammarTopicsTableCreateCompanionBuilder,
          $$GrammarTopicsTableUpdateCompanionBuilder,
          (GrammarTopic, $$GrammarTopicsTableReferences),
          GrammarTopic,
          PrefetchHooks Function({bool courseId})
        > {
  $$GrammarTopicsTableTableManager(_$AppDatabase db, $GrammarTopicsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GrammarTopicsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GrammarTopicsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GrammarTopicsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> courseId = const Value.absent(),
                Value<int> fileOrder = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> explanation = const Value.absent(),
                Value<String> examples = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> questions = const Value.absent(),
              }) => GrammarTopicsCompanion(
                id: id,
                courseId: courseId,
                fileOrder: fileOrder,
                title: title,
                explanation: explanation,
                examples: examples,
                level: level,
                category: category,
                questions: questions,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int courseId,
                required int fileOrder,
                required String title,
                Value<String> explanation = const Value.absent(),
                Value<String> examples = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> questions = const Value.absent(),
              }) => GrammarTopicsCompanion.insert(
                id: id,
                courseId: courseId,
                fileOrder: fileOrder,
                title: title,
                explanation: explanation,
                examples: examples,
                level: level,
                category: category,
                questions: questions,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GrammarTopicsTable, GrammarTopic>(table),
                  $$GrammarTopicsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({courseId = false}) {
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
                    if (courseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.courseId,
                        referencedTable: $$GrammarTopicsTableReferences
                            ._courseIdTable(db),
                        referencedColumn: $$GrammarTopicsTableReferences
                            ._courseIdTable(db)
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

typedef $$GrammarTopicsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GrammarTopicsTable,
      GrammarTopic,
      $$GrammarTopicsTableFilterComposer,
      $$GrammarTopicsTableOrderingComposer,
      $$GrammarTopicsTableAnnotationComposer,
      $$GrammarTopicsTableCreateCompanionBuilder,
      $$GrammarTopicsTableUpdateCompanionBuilder,
      (GrammarTopic, $$GrammarTopicsTableReferences),
      GrammarTopic,
      PrefetchHooks Function({bool courseId})
    >;
typedef $$ConversationsTableCreateCompanionBuilder =
    ConversationsCompanion Function({
      Value<int> id,
      required int courseId,
      required int fileOrder,
      required String title,
      Value<String> situation,
      Value<String> level,
      Value<String> category,
      Value<String> lines,
    });
typedef $$ConversationsTableUpdateCompanionBuilder =
    ConversationsCompanion Function({
      Value<int> id,
      Value<int> courseId,
      Value<int> fileOrder,
      Value<String> title,
      Value<String> situation,
      Value<String> level,
      Value<String> category,
      Value<String> lines,
    });

final class $$ConversationsTableReferences
    extends BaseReferences<_$AppDatabase, $ConversationsTable, Conversation> {
  $$ConversationsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('conversations__course_id__courses__id');

  $$CoursesTableProcessedTableManager get courseId {
    final $_column = $_itemColumn<int>('course_id')!;

    final manager = $$CoursesTableTableManager(
      $_db,
      $_db.courses,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_courseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ConversationsTableFilterComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileOrder => $composableBuilder(
    column: $table.fileOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get situation => $composableBuilder(
    column: $table.situation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lines => $composableBuilder(
    column: $table.lines,
    builder: (column) => ColumnFilters(column),
  );

  $$CoursesTableFilterComposer get courseId {
    final $$CoursesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableFilterComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileOrder => $composableBuilder(
    column: $table.fileOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get situation => $composableBuilder(
    column: $table.situation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lines => $composableBuilder(
    column: $table.lines,
    builder: (column) => ColumnOrderings(column),
  );

  $$CoursesTableOrderingComposer get courseId {
    final $$CoursesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableOrderingComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConversationsTable> {
  $$ConversationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get fileOrder =>
      $composableBuilder(column: $table.fileOrder, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get situation =>
      $composableBuilder(column: $table.situation, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get lines =>
      $composableBuilder(column: $table.lines, builder: (column) => column);

  $$CoursesTableAnnotationComposer get courseId {
    final $$CoursesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.courseId,
      referencedTable: $db.courses,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CoursesTableAnnotationComposer(
            $db: $db,
            $table: $db.courses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ConversationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ConversationsTable,
          Conversation,
          $$ConversationsTableFilterComposer,
          $$ConversationsTableOrderingComposer,
          $$ConversationsTableAnnotationComposer,
          $$ConversationsTableCreateCompanionBuilder,
          $$ConversationsTableUpdateCompanionBuilder,
          (Conversation, $$ConversationsTableReferences),
          Conversation,
          PrefetchHooks Function({bool courseId})
        > {
  $$ConversationsTableTableManager(_$AppDatabase db, $ConversationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConversationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> courseId = const Value.absent(),
                Value<int> fileOrder = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> situation = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> lines = const Value.absent(),
              }) => ConversationsCompanion(
                id: id,
                courseId: courseId,
                fileOrder: fileOrder,
                title: title,
                situation: situation,
                level: level,
                category: category,
                lines: lines,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int courseId,
                required int fileOrder,
                required String title,
                Value<String> situation = const Value.absent(),
                Value<String> level = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> lines = const Value.absent(),
              }) => ConversationsCompanion.insert(
                id: id,
                courseId: courseId,
                fileOrder: fileOrder,
                title: title,
                situation: situation,
                level: level,
                category: category,
                lines: lines,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ConversationsTable, Conversation>(table),
                  $$ConversationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({courseId = false}) {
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
                    if (courseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.courseId,
                        referencedTable: $$ConversationsTableReferences
                            ._courseIdTable(db),
                        referencedColumn: $$ConversationsTableReferences
                            ._courseIdTable(db)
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

typedef $$ConversationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ConversationsTable,
      Conversation,
      $$ConversationsTableFilterComposer,
      $$ConversationsTableOrderingComposer,
      $$ConversationsTableAnnotationComposer,
      $$ConversationsTableCreateCompanionBuilder,
      $$ConversationsTableUpdateCompanionBuilder,
      (Conversation, $$ConversationsTableReferences),
      Conversation,
      PrefetchHooks Function({bool courseId})
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => AppSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppSettingsTable, AppSetting>(table),
                  BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>(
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

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CoursesTableTableManager get courses =>
      $$CoursesTableTableManager(_db, _db.courses);
  $$WordsTableTableManager get words =>
      $$WordsTableTableManager(_db, _db.words);
  $$StudySessionsTableTableManager get studySessions =>
      $$StudySessionsTableTableManager(_db, _db.studySessions);
  $$AnswerLogsTableTableManager get answerLogs =>
      $$AnswerLogsTableTableManager(_db, _db.answerLogs);
  $$StatusLogsTableTableManager get statusLogs =>
      $$StatusLogsTableTableManager(_db, _db.statusLogs);
  $$KilatRecordsTableTableManager get kilatRecords =>
      $$KilatRecordsTableTableManager(_db, _db.kilatRecords);
  $$GrammarTopicsTableTableManager get grammarTopics =>
      $$GrammarTopicsTableTableManager(_db, _db.grammarTopics);
  $$ConversationsTableTableManager get conversations =>
      $$ConversationsTableTableManager(_db, _db.conversations);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
}
