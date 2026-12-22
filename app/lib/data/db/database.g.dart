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
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<String> remoteId = GeneratedColumn<String>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _semesterMeta = const VerificationMeta(
    'semester',
  );
  @override
  late final GeneratedColumn<String> semester = GeneratedColumn<String>(
    'semester',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> lastSeenAt =
      GeneratedColumn<DateTime>(
        'last_seen_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($CoursesTable.$converterlastSeenAtn);
  @override
  late final GeneratedColumnWithTypeConverter<TaskLevel?, String> importance =
      GeneratedColumn<String>(
        'importance',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<TaskLevel?>($CoursesTable.$converterimportancen);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    semester,
    name,
    color,
    lastSeenAt,
    importance,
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
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('semester')) {
      context.handle(
        _semesterMeta,
        semester.isAcceptableOrUnknown(data['semester']!, _semesterMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {remoteId, semester},
  ];
  @override
  Course map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Course(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_id'],
      ),
      semester: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}semester'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      ),
      lastSeenAt: $CoursesTable.$converterlastSeenAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}last_seen_at'],
        ),
      ),
      importance: $CoursesTable.$converterimportancen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}importance'],
        ),
      ),
    );
  }

  @override
  $CoursesTable createAlias(String alias) {
    return $CoursesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, DateTime> $converterlastSeenAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converterlastSeenAtn =
      NullAwareTypeConverter.wrap($converterlastSeenAt);
  static TypeConverter<TaskLevel, String> $converterimportance =
      const EnumConverter(TaskLevel.values, fallback: TaskLevel.normal);
  static TypeConverter<TaskLevel?, String?> $converterimportancen =
      NullAwareTypeConverter.wrap($converterimportance);
}

class CoursesCompanion extends UpdateCompanion<Course> {
  final Value<int> id;
  final Value<String?> remoteId;
  final Value<String?> semester;
  final Value<String> name;
  final Value<int?> color;
  final Value<DateTime?> lastSeenAt;
  final Value<TaskLevel?> importance;
  const CoursesCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.semester = const Value.absent(),
    this.name = const Value.absent(),
    this.color = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.importance = const Value.absent(),
  });
  CoursesCompanion.insert({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.semester = const Value.absent(),
    required String name,
    this.color = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.importance = const Value.absent(),
  }) : name = Value(name);
  static Insertable<Course> custom({
    Expression<int>? id,
    Expression<String>? remoteId,
    Expression<String>? semester,
    Expression<String>? name,
    Expression<int>? color,
    Expression<DateTime>? lastSeenAt,
    Expression<String>? importance,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (semester != null) 'semester': semester,
      if (name != null) 'name': name,
      if (color != null) 'color': color,
      if (lastSeenAt != null) 'last_seen_at': lastSeenAt,
      if (importance != null) 'importance': importance,
    });
  }

  CoursesCompanion copyWith({
    Value<int>? id,
    Value<String?>? remoteId,
    Value<String?>? semester,
    Value<String>? name,
    Value<int?>? color,
    Value<DateTime?>? lastSeenAt,
    Value<TaskLevel?>? importance,
  }) {
    return CoursesCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      semester: semester ?? this.semester,
      name: name ?? this.name,
      color: color ?? this.color,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      importance: importance ?? this.importance,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<String>(remoteId.value);
    }
    if (semester.present) {
      map['semester'] = Variable<String>(semester.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (lastSeenAt.present) {
      map['last_seen_at'] = Variable<DateTime>(
        $CoursesTable.$converterlastSeenAtn.toSql(lastSeenAt.value),
      );
    }
    if (importance.present) {
      map['importance'] = Variable<String>(
        $CoursesTable.$converterimportancen.toSql(importance.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CoursesCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('semester: $semester, ')
          ..write('name: $name, ')
          ..write('color: $color, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('importance: $importance')
          ..write(')'))
        .toString();
  }
}

class $ClassSlotsTable extends ClassSlots
    with TableInfo<$ClassSlotsTable, ClassSlot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClassSlotsTable(this.attachedDatabase, [this._alias]);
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
      'REFERENCES courses (id)',
    ),
  );
  static const VerificationMeta _weekdayMeta = const VerificationMeta(
    'weekday',
  );
  @override
  late final GeneratedColumn<int> weekday = GeneratedColumn<int>(
    'weekday',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMinMeta = const VerificationMeta(
    'startMin',
  );
  @override
  late final GeneratedColumn<int> startMin = GeneratedColumn<int>(
    'start_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMinMeta = const VerificationMeta('endMin');
  @override
  late final GeneratedColumn<int> endMin = GeneratedColumn<int>(
    'end_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _placeMeta = const VerificationMeta('place');
  @override
  late final GeneratedColumn<String> place = GeneratedColumn<String>(
    'place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _onlineMeta = const VerificationMeta('online');
  @override
  late final GeneratedColumn<bool> online = GeneratedColumn<bool>(
    'online',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("online" IN (0, 1))',
    ),
  );
  static const VerificationMeta _repeatRuleMeta = const VerificationMeta(
    'repeatRule',
  );
  @override
  late final GeneratedColumn<String> repeatRule = GeneratedColumn<String>(
    'repeat_rule',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SlotSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SlotSource>($ClassSlotsTable.$convertersource);
  static const VerificationMeta _importedWeekdayMeta = const VerificationMeta(
    'importedWeekday',
  );
  @override
  late final GeneratedColumn<int> importedWeekday = GeneratedColumn<int>(
    'imported_weekday',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _importedStartMinMeta = const VerificationMeta(
    'importedStartMin',
  );
  @override
  late final GeneratedColumn<int> importedStartMin = GeneratedColumn<int>(
    'imported_start_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _importedEndMinMeta = const VerificationMeta(
    'importedEndMin',
  );
  @override
  late final GeneratedColumn<int> importedEndMin = GeneratedColumn<int>(
    'imported_end_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _importedPlaceMeta = const VerificationMeta(
    'importedPlace',
  );
  @override
  late final GeneratedColumn<String> importedPlace = GeneratedColumn<String>(
    'imported_place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _placeEditedMeta = const VerificationMeta(
    'placeEdited',
  );
  @override
  late final GeneratedColumn<bool> placeEdited = GeneratedColumn<bool>(
    'place_edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("place_edited" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _onlineEditedMeta = const VerificationMeta(
    'onlineEdited',
  );
  @override
  late final GeneratedColumn<bool> onlineEdited = GeneratedColumn<bool>(
    'online_edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("online_edited" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _recordedMeta = const VerificationMeta(
    'recorded',
  );
  @override
  late final GeneratedColumn<bool> recorded = GeneratedColumn<bool>(
    'recorded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("recorded" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    courseId,
    weekday,
    startMin,
    endMin,
    place,
    online,
    repeatRule,
    source,
    importedWeekday,
    importedStartMin,
    importedEndMin,
    importedPlace,
    placeEdited,
    onlineEdited,
    hidden,
    recorded,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'class_slots';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClassSlot> instance, {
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
    if (data.containsKey('weekday')) {
      context.handle(
        _weekdayMeta,
        weekday.isAcceptableOrUnknown(data['weekday']!, _weekdayMeta),
      );
    } else if (isInserting) {
      context.missing(_weekdayMeta);
    }
    if (data.containsKey('start_min')) {
      context.handle(
        _startMinMeta,
        startMin.isAcceptableOrUnknown(data['start_min']!, _startMinMeta),
      );
    } else if (isInserting) {
      context.missing(_startMinMeta);
    }
    if (data.containsKey('end_min')) {
      context.handle(
        _endMinMeta,
        endMin.isAcceptableOrUnknown(data['end_min']!, _endMinMeta),
      );
    } else if (isInserting) {
      context.missing(_endMinMeta);
    }
    if (data.containsKey('place')) {
      context.handle(
        _placeMeta,
        place.isAcceptableOrUnknown(data['place']!, _placeMeta),
      );
    }
    if (data.containsKey('online')) {
      context.handle(
        _onlineMeta,
        online.isAcceptableOrUnknown(data['online']!, _onlineMeta),
      );
    } else if (isInserting) {
      context.missing(_onlineMeta);
    }
    if (data.containsKey('repeat_rule')) {
      context.handle(
        _repeatRuleMeta,
        repeatRule.isAcceptableOrUnknown(data['repeat_rule']!, _repeatRuleMeta),
      );
    }
    if (data.containsKey('imported_weekday')) {
      context.handle(
        _importedWeekdayMeta,
        importedWeekday.isAcceptableOrUnknown(
          data['imported_weekday']!,
          _importedWeekdayMeta,
        ),
      );
    }
    if (data.containsKey('imported_start_min')) {
      context.handle(
        _importedStartMinMeta,
        importedStartMin.isAcceptableOrUnknown(
          data['imported_start_min']!,
          _importedStartMinMeta,
        ),
      );
    }
    if (data.containsKey('imported_end_min')) {
      context.handle(
        _importedEndMinMeta,
        importedEndMin.isAcceptableOrUnknown(
          data['imported_end_min']!,
          _importedEndMinMeta,
        ),
      );
    }
    if (data.containsKey('imported_place')) {
      context.handle(
        _importedPlaceMeta,
        importedPlace.isAcceptableOrUnknown(
          data['imported_place']!,
          _importedPlaceMeta,
        ),
      );
    }
    if (data.containsKey('place_edited')) {
      context.handle(
        _placeEditedMeta,
        placeEdited.isAcceptableOrUnknown(
          data['place_edited']!,
          _placeEditedMeta,
        ),
      );
    }
    if (data.containsKey('online_edited')) {
      context.handle(
        _onlineEditedMeta,
        onlineEdited.isAcceptableOrUnknown(
          data['online_edited']!,
          _onlineEditedMeta,
        ),
      );
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('recorded')) {
      context.handle(
        _recordedMeta,
        recorded.isAcceptableOrUnknown(data['recorded']!, _recordedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ClassSlot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClassSlot(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      weekday: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekday'],
      )!,
      startMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_min'],
      )!,
      endMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_min'],
      )!,
      place: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place'],
      ),
      online: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}online'],
      )!,
      repeatRule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repeat_rule'],
      ),
      source: $ClassSlotsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      importedWeekday: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}imported_weekday'],
      ),
      importedStartMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}imported_start_min'],
      ),
      importedEndMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}imported_end_min'],
      ),
      importedPlace: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}imported_place'],
      ),
      placeEdited: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}place_edited'],
      )!,
      onlineEdited: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}online_edited'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      recorded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}recorded'],
      )!,
    );
  }

  @override
  $ClassSlotsTable createAlias(String alias) {
    return $ClassSlotsTable(attachedDatabase, alias);
  }

  static TypeConverter<SlotSource, String> $convertersource =
      const EnumConverter(SlotSource.values, fallback: SlotSource.manual);
}

class ClassSlotsCompanion extends UpdateCompanion<ClassSlot> {
  final Value<int> id;
  final Value<int> courseId;
  final Value<int> weekday;
  final Value<int> startMin;
  final Value<int> endMin;
  final Value<String?> place;
  final Value<bool> online;
  final Value<String?> repeatRule;
  final Value<SlotSource> source;
  final Value<int?> importedWeekday;
  final Value<int?> importedStartMin;
  final Value<int?> importedEndMin;
  final Value<String?> importedPlace;
  final Value<bool> placeEdited;
  final Value<bool> onlineEdited;
  final Value<bool> hidden;
  final Value<bool> recorded;
  const ClassSlotsCompanion({
    this.id = const Value.absent(),
    this.courseId = const Value.absent(),
    this.weekday = const Value.absent(),
    this.startMin = const Value.absent(),
    this.endMin = const Value.absent(),
    this.place = const Value.absent(),
    this.online = const Value.absent(),
    this.repeatRule = const Value.absent(),
    this.source = const Value.absent(),
    this.importedWeekday = const Value.absent(),
    this.importedStartMin = const Value.absent(),
    this.importedEndMin = const Value.absent(),
    this.importedPlace = const Value.absent(),
    this.placeEdited = const Value.absent(),
    this.onlineEdited = const Value.absent(),
    this.hidden = const Value.absent(),
    this.recorded = const Value.absent(),
  });
  ClassSlotsCompanion.insert({
    this.id = const Value.absent(),
    required int courseId,
    required int weekday,
    required int startMin,
    required int endMin,
    this.place = const Value.absent(),
    required bool online,
    this.repeatRule = const Value.absent(),
    required SlotSource source,
    this.importedWeekday = const Value.absent(),
    this.importedStartMin = const Value.absent(),
    this.importedEndMin = const Value.absent(),
    this.importedPlace = const Value.absent(),
    this.placeEdited = const Value.absent(),
    this.onlineEdited = const Value.absent(),
    this.hidden = const Value.absent(),
    this.recorded = const Value.absent(),
  }) : courseId = Value(courseId),
       weekday = Value(weekday),
       startMin = Value(startMin),
       endMin = Value(endMin),
       online = Value(online),
       source = Value(source);
  static Insertable<ClassSlot> custom({
    Expression<int>? id,
    Expression<int>? courseId,
    Expression<int>? weekday,
    Expression<int>? startMin,
    Expression<int>? endMin,
    Expression<String>? place,
    Expression<bool>? online,
    Expression<String>? repeatRule,
    Expression<String>? source,
    Expression<int>? importedWeekday,
    Expression<int>? importedStartMin,
    Expression<int>? importedEndMin,
    Expression<String>? importedPlace,
    Expression<bool>? placeEdited,
    Expression<bool>? onlineEdited,
    Expression<bool>? hidden,
    Expression<bool>? recorded,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (courseId != null) 'course_id': courseId,
      if (weekday != null) 'weekday': weekday,
      if (startMin != null) 'start_min': startMin,
      if (endMin != null) 'end_min': endMin,
      if (place != null) 'place': place,
      if (online != null) 'online': online,
      if (repeatRule != null) 'repeat_rule': repeatRule,
      if (source != null) 'source': source,
      if (importedWeekday != null) 'imported_weekday': importedWeekday,
      if (importedStartMin != null) 'imported_start_min': importedStartMin,
      if (importedEndMin != null) 'imported_end_min': importedEndMin,
      if (importedPlace != null) 'imported_place': importedPlace,
      if (placeEdited != null) 'place_edited': placeEdited,
      if (onlineEdited != null) 'online_edited': onlineEdited,
      if (hidden != null) 'hidden': hidden,
      if (recorded != null) 'recorded': recorded,
    });
  }

  ClassSlotsCompanion copyWith({
    Value<int>? id,
    Value<int>? courseId,
    Value<int>? weekday,
    Value<int>? startMin,
    Value<int>? endMin,
    Value<String?>? place,
    Value<bool>? online,
    Value<String?>? repeatRule,
    Value<SlotSource>? source,
    Value<int?>? importedWeekday,
    Value<int?>? importedStartMin,
    Value<int?>? importedEndMin,
    Value<String?>? importedPlace,
    Value<bool>? placeEdited,
    Value<bool>? onlineEdited,
    Value<bool>? hidden,
    Value<bool>? recorded,
  }) {
    return ClassSlotsCompanion(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      weekday: weekday ?? this.weekday,
      startMin: startMin ?? this.startMin,
      endMin: endMin ?? this.endMin,
      place: place ?? this.place,
      online: online ?? this.online,
      repeatRule: repeatRule ?? this.repeatRule,
      source: source ?? this.source,
      importedWeekday: importedWeekday ?? this.importedWeekday,
      importedStartMin: importedStartMin ?? this.importedStartMin,
      importedEndMin: importedEndMin ?? this.importedEndMin,
      importedPlace: importedPlace ?? this.importedPlace,
      placeEdited: placeEdited ?? this.placeEdited,
      onlineEdited: onlineEdited ?? this.onlineEdited,
      hidden: hidden ?? this.hidden,
      recorded: recorded ?? this.recorded,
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
    if (weekday.present) {
      map['weekday'] = Variable<int>(weekday.value);
    }
    if (startMin.present) {
      map['start_min'] = Variable<int>(startMin.value);
    }
    if (endMin.present) {
      map['end_min'] = Variable<int>(endMin.value);
    }
    if (place.present) {
      map['place'] = Variable<String>(place.value);
    }
    if (online.present) {
      map['online'] = Variable<bool>(online.value);
    }
    if (repeatRule.present) {
      map['repeat_rule'] = Variable<String>(repeatRule.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $ClassSlotsTable.$convertersource.toSql(source.value),
      );
    }
    if (importedWeekday.present) {
      map['imported_weekday'] = Variable<int>(importedWeekday.value);
    }
    if (importedStartMin.present) {
      map['imported_start_min'] = Variable<int>(importedStartMin.value);
    }
    if (importedEndMin.present) {
      map['imported_end_min'] = Variable<int>(importedEndMin.value);
    }
    if (importedPlace.present) {
      map['imported_place'] = Variable<String>(importedPlace.value);
    }
    if (placeEdited.present) {
      map['place_edited'] = Variable<bool>(placeEdited.value);
    }
    if (onlineEdited.present) {
      map['online_edited'] = Variable<bool>(onlineEdited.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (recorded.present) {
      map['recorded'] = Variable<bool>(recorded.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClassSlotsCompanion(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('weekday: $weekday, ')
          ..write('startMin: $startMin, ')
          ..write('endMin: $endMin, ')
          ..write('place: $place, ')
          ..write('online: $online, ')
          ..write('repeatRule: $repeatRule, ')
          ..write('source: $source, ')
          ..write('importedWeekday: $importedWeekday, ')
          ..write('importedStartMin: $importedStartMin, ')
          ..write('importedEndMin: $importedEndMin, ')
          ..write('importedPlace: $importedPlace, ')
          ..write('placeEdited: $placeEdited, ')
          ..write('onlineEdited: $onlineEdited, ')
          ..write('hidden: $hidden, ')
          ..write('recorded: $recorded')
          ..write(')'))
        .toString();
  }
}

class $ClassExceptionsTable extends ClassExceptions
    with TableInfo<$ClassExceptionsTable, ClassException> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ClassExceptionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _classSlotIdMeta = const VerificationMeta(
    'classSlotId',
  );
  @override
  late final GeneratedColumn<int> classSlotId = GeneratedColumn<int>(
    'class_slot_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES class_slots (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ClassExceptionKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ClassExceptionKind>($ClassExceptionsTable.$converterkind);
  static const VerificationMeta _placeMeta = const VerificationMeta('place');
  @override
  late final GeneratedColumn<String> place = GeneratedColumn<String>(
    'place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntrySource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntrySource>($ClassExceptionsTable.$convertersource);
  static const VerificationMeta _startMinMeta = const VerificationMeta(
    'startMin',
  );
  @override
  late final GeneratedColumn<int> startMin = GeneratedColumn<int>(
    'start_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _endMinMeta = const VerificationMeta('endMin');
  @override
  late final GeneratedColumn<int> endMin = GeneratedColumn<int>(
    'end_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    date,
    classSlotId,
    kind,
    place,
    source,
    startMin,
    endMin,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'class_exceptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ClassException> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('class_slot_id')) {
      context.handle(
        _classSlotIdMeta,
        classSlotId.isAcceptableOrUnknown(
          data['class_slot_id']!,
          _classSlotIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_classSlotIdMeta);
    }
    if (data.containsKey('place')) {
      context.handle(
        _placeMeta,
        place.isAcceptableOrUnknown(data['place']!, _placeMeta),
      );
    }
    if (data.containsKey('start_min')) {
      context.handle(
        _startMinMeta,
        startMin.isAcceptableOrUnknown(data['start_min']!, _startMinMeta),
      );
    }
    if (data.containsKey('end_min')) {
      context.handle(
        _endMinMeta,
        endMin.isAcceptableOrUnknown(data['end_min']!, _endMinMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ClassException map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ClassException(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      classSlotId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}class_slot_id'],
      )!,
      kind: $ClassExceptionsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      place: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place'],
      ),
      source: $ClassExceptionsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      startMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_min'],
      ),
      endMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_min'],
      ),
    );
  }

  @override
  $ClassExceptionsTable createAlias(String alias) {
    return $ClassExceptionsTable(attachedDatabase, alias);
  }

  static TypeConverter<ClassExceptionKind, String> $converterkind =
      const EnumConverter(ClassExceptionKind.values);
  static TypeConverter<EntrySource, String> $convertersource =
      const EnumConverter(EntrySource.values, fallback: EntrySource.manual);
}

class ClassExceptionsCompanion extends UpdateCompanion<ClassException> {
  final Value<int> id;
  final Value<String> date;
  final Value<int> classSlotId;
  final Value<ClassExceptionKind> kind;
  final Value<String?> place;
  final Value<EntrySource> source;
  final Value<int?> startMin;
  final Value<int?> endMin;
  const ClassExceptionsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.classSlotId = const Value.absent(),
    this.kind = const Value.absent(),
    this.place = const Value.absent(),
    this.source = const Value.absent(),
    this.startMin = const Value.absent(),
    this.endMin = const Value.absent(),
  });
  ClassExceptionsCompanion.insert({
    this.id = const Value.absent(),
    required String date,
    required int classSlotId,
    required ClassExceptionKind kind,
    this.place = const Value.absent(),
    required EntrySource source,
    this.startMin = const Value.absent(),
    this.endMin = const Value.absent(),
  }) : date = Value(date),
       classSlotId = Value(classSlotId),
       kind = Value(kind),
       source = Value(source);
  static Insertable<ClassException> custom({
    Expression<int>? id,
    Expression<String>? date,
    Expression<int>? classSlotId,
    Expression<String>? kind,
    Expression<String>? place,
    Expression<String>? source,
    Expression<int>? startMin,
    Expression<int>? endMin,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (classSlotId != null) 'class_slot_id': classSlotId,
      if (kind != null) 'kind': kind,
      if (place != null) 'place': place,
      if (source != null) 'source': source,
      if (startMin != null) 'start_min': startMin,
      if (endMin != null) 'end_min': endMin,
    });
  }

  ClassExceptionsCompanion copyWith({
    Value<int>? id,
    Value<String>? date,
    Value<int>? classSlotId,
    Value<ClassExceptionKind>? kind,
    Value<String?>? place,
    Value<EntrySource>? source,
    Value<int?>? startMin,
    Value<int?>? endMin,
  }) {
    return ClassExceptionsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      classSlotId: classSlotId ?? this.classSlotId,
      kind: kind ?? this.kind,
      place: place ?? this.place,
      source: source ?? this.source,
      startMin: startMin ?? this.startMin,
      endMin: endMin ?? this.endMin,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (classSlotId.present) {
      map['class_slot_id'] = Variable<int>(classSlotId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $ClassExceptionsTable.$converterkind.toSql(kind.value),
      );
    }
    if (place.present) {
      map['place'] = Variable<String>(place.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $ClassExceptionsTable.$convertersource.toSql(source.value),
      );
    }
    if (startMin.present) {
      map['start_min'] = Variable<int>(startMin.value);
    }
    if (endMin.present) {
      map['end_min'] = Variable<int>(endMin.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ClassExceptionsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('classSlotId: $classSlotId, ')
          ..write('kind: $kind, ')
          ..write('place: $place, ')
          ..write('source: $source, ')
          ..write('startMin: $startMin, ')
          ..write('endMin: $endMin')
          ..write(')'))
        .toString();
  }
}

class $FixedBlocksTable extends FixedBlocks
    with TableInfo<$FixedBlocksTable, FixedBlock> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FixedBlocksTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<List<int>, String> weekdays =
      GeneratedColumn<String>(
        'weekdays',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<List<int>>($FixedBlocksTable.$converterweekdays);
  static const VerificationMeta _startMinMeta = const VerificationMeta(
    'startMin',
  );
  @override
  late final GeneratedColumn<int> startMin = GeneratedColumn<int>(
    'start_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endMinMeta = const VerificationMeta('endMin');
  @override
  late final GeneratedColumn<int> endMin = GeneratedColumn<int>(
    'end_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bufferMinMeta = const VerificationMeta(
    'bufferMin',
  );
  @override
  late final GeneratedColumn<int> bufferMin = GeneratedColumn<int>(
    'buffer_min',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FixedBlockKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FixedBlockKind>($FixedBlocksTable.$converterkind);
  static const VerificationMeta _prepMeta = const VerificationMeta('prep');
  @override
  late final GeneratedColumn<String> prep = GeneratedColumn<String>(
    'prep',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntrySource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntrySource>($FixedBlocksTable.$convertersource);
  static const VerificationMeta _placeMeta = const VerificationMeta('place');
  @override
  late final GeneratedColumn<String> place = GeneratedColumn<String>(
    'place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    weekdays,
    startMin,
    endMin,
    bufferMin,
    kind,
    prep,
    source,
    place,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fixed_blocks';
  @override
  VerificationContext validateIntegrity(
    Insertable<FixedBlock> instance, {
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
    if (data.containsKey('start_min')) {
      context.handle(
        _startMinMeta,
        startMin.isAcceptableOrUnknown(data['start_min']!, _startMinMeta),
      );
    } else if (isInserting) {
      context.missing(_startMinMeta);
    }
    if (data.containsKey('end_min')) {
      context.handle(
        _endMinMeta,
        endMin.isAcceptableOrUnknown(data['end_min']!, _endMinMeta),
      );
    } else if (isInserting) {
      context.missing(_endMinMeta);
    }
    if (data.containsKey('buffer_min')) {
      context.handle(
        _bufferMinMeta,
        bufferMin.isAcceptableOrUnknown(data['buffer_min']!, _bufferMinMeta),
      );
    } else if (isInserting) {
      context.missing(_bufferMinMeta);
    }
    if (data.containsKey('prep')) {
      context.handle(
        _prepMeta,
        prep.isAcceptableOrUnknown(data['prep']!, _prepMeta),
      );
    }
    if (data.containsKey('place')) {
      context.handle(
        _placeMeta,
        place.isAcceptableOrUnknown(data['place']!, _placeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FixedBlock map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FixedBlock(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      weekdays: $FixedBlocksTable.$converterweekdays.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}weekdays'],
        )!,
      ),
      startMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_min'],
      )!,
      endMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_min'],
      )!,
      bufferMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}buffer_min'],
      )!,
      kind: $FixedBlocksTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      prep: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prep'],
      ),
      source: $FixedBlocksTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      place: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place'],
      ),
    );
  }

  @override
  $FixedBlocksTable createAlias(String alias) {
    return $FixedBlocksTable(attachedDatabase, alias);
  }

  static TypeConverter<List<int>, String> $converterweekdays =
      const IntListConverter();
  static TypeConverter<FixedBlockKind, String> $converterkind =
      const EnumConverter(
        FixedBlockKind.values,
        fallback: FixedBlockKind.other,
      );
  static TypeConverter<EntrySource, String> $convertersource =
      const EnumConverter(EntrySource.values, fallback: EntrySource.manual);
}

class FixedBlocksCompanion extends UpdateCompanion<FixedBlock> {
  final Value<int> id;
  final Value<String> name;
  final Value<List<int>> weekdays;
  final Value<int> startMin;
  final Value<int> endMin;
  final Value<int> bufferMin;
  final Value<FixedBlockKind> kind;
  final Value<String?> prep;
  final Value<EntrySource> source;
  final Value<String?> place;
  const FixedBlocksCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.startMin = const Value.absent(),
    this.endMin = const Value.absent(),
    this.bufferMin = const Value.absent(),
    this.kind = const Value.absent(),
    this.prep = const Value.absent(),
    this.source = const Value.absent(),
    this.place = const Value.absent(),
  });
  FixedBlocksCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required List<int> weekdays,
    required int startMin,
    required int endMin,
    required int bufferMin,
    required FixedBlockKind kind,
    this.prep = const Value.absent(),
    required EntrySource source,
    this.place = const Value.absent(),
  }) : name = Value(name),
       weekdays = Value(weekdays),
       startMin = Value(startMin),
       endMin = Value(endMin),
       bufferMin = Value(bufferMin),
       kind = Value(kind),
       source = Value(source);
  static Insertable<FixedBlock> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? weekdays,
    Expression<int>? startMin,
    Expression<int>? endMin,
    Expression<int>? bufferMin,
    Expression<String>? kind,
    Expression<String>? prep,
    Expression<String>? source,
    Expression<String>? place,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (weekdays != null) 'weekdays': weekdays,
      if (startMin != null) 'start_min': startMin,
      if (endMin != null) 'end_min': endMin,
      if (bufferMin != null) 'buffer_min': bufferMin,
      if (kind != null) 'kind': kind,
      if (prep != null) 'prep': prep,
      if (source != null) 'source': source,
      if (place != null) 'place': place,
    });
  }

  FixedBlocksCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<List<int>>? weekdays,
    Value<int>? startMin,
    Value<int>? endMin,
    Value<int>? bufferMin,
    Value<FixedBlockKind>? kind,
    Value<String?>? prep,
    Value<EntrySource>? source,
    Value<String?>? place,
  }) {
    return FixedBlocksCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      weekdays: weekdays ?? this.weekdays,
      startMin: startMin ?? this.startMin,
      endMin: endMin ?? this.endMin,
      bufferMin: bufferMin ?? this.bufferMin,
      kind: kind ?? this.kind,
      prep: prep ?? this.prep,
      source: source ?? this.source,
      place: place ?? this.place,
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
    if (weekdays.present) {
      map['weekdays'] = Variable<String>(
        $FixedBlocksTable.$converterweekdays.toSql(weekdays.value),
      );
    }
    if (startMin.present) {
      map['start_min'] = Variable<int>(startMin.value);
    }
    if (endMin.present) {
      map['end_min'] = Variable<int>(endMin.value);
    }
    if (bufferMin.present) {
      map['buffer_min'] = Variable<int>(bufferMin.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $FixedBlocksTable.$converterkind.toSql(kind.value),
      );
    }
    if (prep.present) {
      map['prep'] = Variable<String>(prep.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $FixedBlocksTable.$convertersource.toSql(source.value),
      );
    }
    if (place.present) {
      map['place'] = Variable<String>(place.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FixedBlocksCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('weekdays: $weekdays, ')
          ..write('startMin: $startMin, ')
          ..write('endMin: $endMin, ')
          ..write('bufferMin: $bufferMin, ')
          ..write('kind: $kind, ')
          ..write('prep: $prep, ')
          ..write('source: $source, ')
          ..write('place: $place')
          ..write(')'))
        .toString();
  }
}

class $EventsTable extends Events with TableInfo<$EventsTable, Event> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EventsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> startAt =
      GeneratedColumn<DateTime>(
        'start_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($EventsTable.$converterstartAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> endAt =
      GeneratedColumn<DateTime>(
        'end_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($EventsTable.$converterendAt);
  static const VerificationMeta _allDayMeta = const VerificationMeta('allDay');
  @override
  late final GeneratedColumn<bool> allDay = GeneratedColumn<bool>(
    'all_day',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("all_day" IN (0, 1))',
    ),
  );
  static const VerificationMeta _placeMeta = const VerificationMeta('place');
  @override
  late final GeneratedColumn<String> place = GeneratedColumn<String>(
    'place',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _prepMeta = const VerificationMeta('prep');
  @override
  late final GeneratedColumn<String> prep = GeneratedColumn<String>(
    'prep',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reminderMinutesMeta = const VerificationMeta(
    'reminderMinutes',
  );
  @override
  late final GeneratedColumn<int> reminderMinutes = GeneratedColumn<int>(
    'reminder_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EventSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EventSource>($EventsTable.$convertersource);
  static const VerificationMeta _leisureMeta = const VerificationMeta(
    'leisure',
  );
  @override
  late final GeneratedColumn<bool> leisure = GeneratedColumn<bool>(
    'leisure',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("leisure" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    startAt,
    endAt,
    allDay,
    place,
    prep,
    reminderMinutes,
    source,
    leisure,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'events';
  @override
  VerificationContext validateIntegrity(
    Insertable<Event> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('all_day')) {
      context.handle(
        _allDayMeta,
        allDay.isAcceptableOrUnknown(data['all_day']!, _allDayMeta),
      );
    } else if (isInserting) {
      context.missing(_allDayMeta);
    }
    if (data.containsKey('place')) {
      context.handle(
        _placeMeta,
        place.isAcceptableOrUnknown(data['place']!, _placeMeta),
      );
    }
    if (data.containsKey('prep')) {
      context.handle(
        _prepMeta,
        prep.isAcceptableOrUnknown(data['prep']!, _prepMeta),
      );
    }
    if (data.containsKey('reminder_minutes')) {
      context.handle(
        _reminderMinutesMeta,
        reminderMinutes.isAcceptableOrUnknown(
          data['reminder_minutes']!,
          _reminderMinutesMeta,
        ),
      );
    }
    if (data.containsKey('leisure')) {
      context.handle(
        _leisureMeta,
        leisure.isAcceptableOrUnknown(data['leisure']!, _leisureMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Event map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Event(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      startAt: $EventsTable.$converterstartAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}start_at'],
        )!,
      ),
      endAt: $EventsTable.$converterendAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}end_at'],
        )!,
      ),
      allDay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}all_day'],
      )!,
      place: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}place'],
      ),
      prep: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prep'],
      ),
      reminderMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_minutes'],
      ),
      source: $EventsTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      leisure: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}leisure'],
      ),
    );
  }

  @override
  $EventsTable createAlias(String alias) {
    return $EventsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, DateTime> $converterstartAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $converterendAt =
      const KstDateTimeConverter();
  static TypeConverter<EventSource, String> $convertersource =
      const EnumConverter(EventSource.values, fallback: EventSource.manual);
}

class EventsCompanion extends UpdateCompanion<Event> {
  final Value<int> id;
  final Value<String> title;
  final Value<DateTime> startAt;
  final Value<DateTime> endAt;
  final Value<bool> allDay;
  final Value<String?> place;
  final Value<String?> prep;
  final Value<int?> reminderMinutes;
  final Value<EventSource> source;
  final Value<bool?> leisure;
  const EventsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.allDay = const Value.absent(),
    this.place = const Value.absent(),
    this.prep = const Value.absent(),
    this.reminderMinutes = const Value.absent(),
    this.source = const Value.absent(),
    this.leisure = const Value.absent(),
  });
  EventsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required DateTime startAt,
    required DateTime endAt,
    required bool allDay,
    this.place = const Value.absent(),
    this.prep = const Value.absent(),
    this.reminderMinutes = const Value.absent(),
    required EventSource source,
    this.leisure = const Value.absent(),
  }) : title = Value(title),
       startAt = Value(startAt),
       endAt = Value(endAt),
       allDay = Value(allDay),
       source = Value(source);
  static Insertable<Event> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<DateTime>? startAt,
    Expression<DateTime>? endAt,
    Expression<bool>? allDay,
    Expression<String>? place,
    Expression<String>? prep,
    Expression<int>? reminderMinutes,
    Expression<String>? source,
    Expression<bool>? leisure,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (allDay != null) 'all_day': allDay,
      if (place != null) 'place': place,
      if (prep != null) 'prep': prep,
      if (reminderMinutes != null) 'reminder_minutes': reminderMinutes,
      if (source != null) 'source': source,
      if (leisure != null) 'leisure': leisure,
    });
  }

  EventsCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<DateTime>? startAt,
    Value<DateTime>? endAt,
    Value<bool>? allDay,
    Value<String?>? place,
    Value<String?>? prep,
    Value<int?>? reminderMinutes,
    Value<EventSource>? source,
    Value<bool?>? leisure,
  }) {
    return EventsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      allDay: allDay ?? this.allDay,
      place: place ?? this.place,
      prep: prep ?? this.prep,
      reminderMinutes: reminderMinutes ?? this.reminderMinutes,
      source: source ?? this.source,
      leisure: leisure ?? this.leisure,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<DateTime>(
        $EventsTable.$converterstartAt.toSql(startAt.value),
      );
    }
    if (endAt.present) {
      map['end_at'] = Variable<DateTime>(
        $EventsTable.$converterendAt.toSql(endAt.value),
      );
    }
    if (allDay.present) {
      map['all_day'] = Variable<bool>(allDay.value);
    }
    if (place.present) {
      map['place'] = Variable<String>(place.value);
    }
    if (prep.present) {
      map['prep'] = Variable<String>(prep.value);
    }
    if (reminderMinutes.present) {
      map['reminder_minutes'] = Variable<int>(reminderMinutes.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $EventsTable.$convertersource.toSql(source.value),
      );
    }
    if (leisure.present) {
      map['leisure'] = Variable<bool>(leisure.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EventsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('allDay: $allDay, ')
          ..write('place: $place, ')
          ..write('prep: $prep, ')
          ..write('reminderMinutes: $reminderMinutes, ')
          ..write('source: $source, ')
          ..write('leisure: $leisure')
          ..write(')'))
        .toString();
  }
}

class $LmsItemsTable extends LmsItems with TableInfo<$LmsItemsTable, LmsItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LmsItemsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _remoteKeyMeta = const VerificationMeta(
    'remoteKey',
  );
  @override
  late final GeneratedColumn<String> remoteKey = GeneratedColumn<String>(
    'remote_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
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
      'REFERENCES courses (id)',
    ),
  );
  static const VerificationMeta _courseNameMeta = const VerificationMeta(
    'courseName',
  );
  @override
  late final GeneratedColumn<String> courseName = GeneratedColumn<String>(
    'course_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  late final GeneratedColumnWithTypeConverter<LmsItemKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LmsItemKind>($LmsItemsTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> dueAt =
      GeneratedColumn<DateTime>(
        'due_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($LmsItemsTable.$converterdueAtn);
  static const VerificationMeta _dueTimeUnknownMeta = const VerificationMeta(
    'dueTimeUnknown',
  );
  @override
  late final GeneratedColumn<bool> dueTimeUnknown = GeneratedColumn<bool>(
    'due_time_unknown',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("due_time_unknown" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> openAt =
      GeneratedColumn<DateTime>(
        'open_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($LmsItemsTable.$converteropenAtn);
  static const VerificationMeta _videoMinMeta = const VerificationMeta(
    'videoMin',
  );
  @override
  late final GeneratedColumn<int> videoMin = GeneratedColumn<int>(
    'video_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _requiredMinMeta = const VerificationMeta(
    'requiredMin',
  );
  @override
  late final GeneratedColumn<int> requiredMin = GeneratedColumn<int>(
    'required_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _watchedMinMeta = const VerificationMeta(
    'watchedMin',
  );
  @override
  late final GeneratedColumn<int> watchedMin = GeneratedColumn<int>(
    'watched_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _officiallyDoneMeta = const VerificationMeta(
    'officiallyDone',
  );
  @override
  late final GeneratedColumn<bool> officiallyDone = GeneratedColumn<bool>(
    'officially_done',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("officially_done" IN (0, 1))',
    ),
  );
  static const VerificationMeta _submittedMeta = const VerificationMeta(
    'submitted',
  );
  @override
  late final GeneratedColumn<bool> submitted = GeneratedColumn<bool>(
    'submitted',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("submitted" IN (0, 1))',
    ),
  );
  static const VerificationMeta _linkMeta = const VerificationMeta('link');
  @override
  late final GeneratedColumn<String> link = GeneratedColumn<String>(
    'link',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> firstSeenAt =
      GeneratedColumn<DateTime>(
        'first_seen_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($LmsItemsTable.$converterfirstSeenAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> lastSeenAt =
      GeneratedColumn<DateTime>(
        'last_seen_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($LmsItemsTable.$converterlastSeenAt);
  static const VerificationMeta _missCountMeta = const VerificationMeta(
    'missCount',
  );
  @override
  late final GeneratedColumn<int> missCount = GeneratedColumn<int>(
    'miss_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> goneAt =
      GeneratedColumn<DateTime>(
        'gone_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($LmsItemsTable.$convertergoneAtn);
  static const VerificationMeta _contentHashMeta = const VerificationMeta(
    'contentHash',
  );
  @override
  late final GeneratedColumn<String> contentHash = GeneratedColumn<String>(
    'content_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteKey,
    courseId,
    courseName,
    title,
    kind,
    dueAt,
    dueTimeUnknown,
    openAt,
    videoMin,
    requiredMin,
    watchedMin,
    officiallyDone,
    submitted,
    link,
    firstSeenAt,
    lastSeenAt,
    missCount,
    goneAt,
    contentHash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lms_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LmsItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('remote_key')) {
      context.handle(
        _remoteKeyMeta,
        remoteKey.isAcceptableOrUnknown(data['remote_key']!, _remoteKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteKeyMeta);
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_courseIdMeta);
    }
    if (data.containsKey('course_name')) {
      context.handle(
        _courseNameMeta,
        courseName.isAcceptableOrUnknown(data['course_name']!, _courseNameMeta),
      );
    } else if (isInserting) {
      context.missing(_courseNameMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('due_time_unknown')) {
      context.handle(
        _dueTimeUnknownMeta,
        dueTimeUnknown.isAcceptableOrUnknown(
          data['due_time_unknown']!,
          _dueTimeUnknownMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dueTimeUnknownMeta);
    }
    if (data.containsKey('video_min')) {
      context.handle(
        _videoMinMeta,
        videoMin.isAcceptableOrUnknown(data['video_min']!, _videoMinMeta),
      );
    }
    if (data.containsKey('required_min')) {
      context.handle(
        _requiredMinMeta,
        requiredMin.isAcceptableOrUnknown(
          data['required_min']!,
          _requiredMinMeta,
        ),
      );
    }
    if (data.containsKey('watched_min')) {
      context.handle(
        _watchedMinMeta,
        watchedMin.isAcceptableOrUnknown(data['watched_min']!, _watchedMinMeta),
      );
    }
    if (data.containsKey('officially_done')) {
      context.handle(
        _officiallyDoneMeta,
        officiallyDone.isAcceptableOrUnknown(
          data['officially_done']!,
          _officiallyDoneMeta,
        ),
      );
    }
    if (data.containsKey('submitted')) {
      context.handle(
        _submittedMeta,
        submitted.isAcceptableOrUnknown(data['submitted']!, _submittedMeta),
      );
    }
    if (data.containsKey('link')) {
      context.handle(
        _linkMeta,
        link.isAcceptableOrUnknown(data['link']!, _linkMeta),
      );
    }
    if (data.containsKey('miss_count')) {
      context.handle(
        _missCountMeta,
        missCount.isAcceptableOrUnknown(data['miss_count']!, _missCountMeta),
      );
    } else if (isInserting) {
      context.missing(_missCountMeta);
    }
    if (data.containsKey('content_hash')) {
      context.handle(
        _contentHashMeta,
        contentHash.isAcceptableOrUnknown(
          data['content_hash']!,
          _contentHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_contentHashMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LmsItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LmsItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      remoteKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_key'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      courseName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}course_name'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      kind: $LmsItemsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      dueAt: $LmsItemsTable.$converterdueAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}due_at'],
        ),
      ),
      dueTimeUnknown: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}due_time_unknown'],
      )!,
      openAt: $LmsItemsTable.$converteropenAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}open_at'],
        ),
      ),
      videoMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}video_min'],
      ),
      requiredMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}required_min'],
      ),
      watchedMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}watched_min'],
      ),
      officiallyDone: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}officially_done'],
      ),
      submitted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}submitted'],
      ),
      link: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}link'],
      ),
      firstSeenAt: $LmsItemsTable.$converterfirstSeenAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}first_seen_at'],
        )!,
      ),
      lastSeenAt: $LmsItemsTable.$converterlastSeenAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}last_seen_at'],
        )!,
      ),
      missCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}miss_count'],
      )!,
      goneAt: $LmsItemsTable.$convertergoneAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}gone_at'],
        ),
      ),
      contentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content_hash'],
      )!,
    );
  }

  @override
  $LmsItemsTable createAlias(String alias) {
    return $LmsItemsTable(attachedDatabase, alias);
  }

  static TypeConverter<LmsItemKind, String> $converterkind =
      const EnumConverter(LmsItemKind.values, fallback: LmsItemKind.material);
  static TypeConverter<DateTime, DateTime> $converterdueAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converterdueAtn =
      NullAwareTypeConverter.wrap($converterdueAt);
  static TypeConverter<DateTime, DateTime> $converteropenAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converteropenAtn =
      NullAwareTypeConverter.wrap($converteropenAt);
  static TypeConverter<DateTime, DateTime> $converterfirstSeenAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $converterlastSeenAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $convertergoneAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $convertergoneAtn =
      NullAwareTypeConverter.wrap($convertergoneAt);
}

class LmsItemsCompanion extends UpdateCompanion<LmsItem> {
  final Value<int> id;
  final Value<String> remoteKey;
  final Value<int> courseId;
  final Value<String> courseName;
  final Value<String> title;
  final Value<LmsItemKind> kind;
  final Value<DateTime?> dueAt;
  final Value<bool> dueTimeUnknown;
  final Value<DateTime?> openAt;
  final Value<int?> videoMin;
  final Value<int?> requiredMin;
  final Value<int?> watchedMin;
  final Value<bool?> officiallyDone;
  final Value<bool?> submitted;
  final Value<String?> link;
  final Value<DateTime> firstSeenAt;
  final Value<DateTime> lastSeenAt;
  final Value<int> missCount;
  final Value<DateTime?> goneAt;
  final Value<String> contentHash;
  const LmsItemsCompanion({
    this.id = const Value.absent(),
    this.remoteKey = const Value.absent(),
    this.courseId = const Value.absent(),
    this.courseName = const Value.absent(),
    this.title = const Value.absent(),
    this.kind = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.dueTimeUnknown = const Value.absent(),
    this.openAt = const Value.absent(),
    this.videoMin = const Value.absent(),
    this.requiredMin = const Value.absent(),
    this.watchedMin = const Value.absent(),
    this.officiallyDone = const Value.absent(),
    this.submitted = const Value.absent(),
    this.link = const Value.absent(),
    this.firstSeenAt = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.missCount = const Value.absent(),
    this.goneAt = const Value.absent(),
    this.contentHash = const Value.absent(),
  });
  LmsItemsCompanion.insert({
    this.id = const Value.absent(),
    required String remoteKey,
    required int courseId,
    required String courseName,
    required String title,
    required LmsItemKind kind,
    this.dueAt = const Value.absent(),
    required bool dueTimeUnknown,
    this.openAt = const Value.absent(),
    this.videoMin = const Value.absent(),
    this.requiredMin = const Value.absent(),
    this.watchedMin = const Value.absent(),
    this.officiallyDone = const Value.absent(),
    this.submitted = const Value.absent(),
    this.link = const Value.absent(),
    required DateTime firstSeenAt,
    required DateTime lastSeenAt,
    required int missCount,
    this.goneAt = const Value.absent(),
    required String contentHash,
  }) : remoteKey = Value(remoteKey),
       courseId = Value(courseId),
       courseName = Value(courseName),
       title = Value(title),
       kind = Value(kind),
       dueTimeUnknown = Value(dueTimeUnknown),
       firstSeenAt = Value(firstSeenAt),
       lastSeenAt = Value(lastSeenAt),
       missCount = Value(missCount),
       contentHash = Value(contentHash);
  static Insertable<LmsItem> custom({
    Expression<int>? id,
    Expression<String>? remoteKey,
    Expression<int>? courseId,
    Expression<String>? courseName,
    Expression<String>? title,
    Expression<String>? kind,
    Expression<DateTime>? dueAt,
    Expression<bool>? dueTimeUnknown,
    Expression<DateTime>? openAt,
    Expression<int>? videoMin,
    Expression<int>? requiredMin,
    Expression<int>? watchedMin,
    Expression<bool>? officiallyDone,
    Expression<bool>? submitted,
    Expression<String>? link,
    Expression<DateTime>? firstSeenAt,
    Expression<DateTime>? lastSeenAt,
    Expression<int>? missCount,
    Expression<DateTime>? goneAt,
    Expression<String>? contentHash,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteKey != null) 'remote_key': remoteKey,
      if (courseId != null) 'course_id': courseId,
      if (courseName != null) 'course_name': courseName,
      if (title != null) 'title': title,
      if (kind != null) 'kind': kind,
      if (dueAt != null) 'due_at': dueAt,
      if (dueTimeUnknown != null) 'due_time_unknown': dueTimeUnknown,
      if (openAt != null) 'open_at': openAt,
      if (videoMin != null) 'video_min': videoMin,
      if (requiredMin != null) 'required_min': requiredMin,
      if (watchedMin != null) 'watched_min': watchedMin,
      if (officiallyDone != null) 'officially_done': officiallyDone,
      if (submitted != null) 'submitted': submitted,
      if (link != null) 'link': link,
      if (firstSeenAt != null) 'first_seen_at': firstSeenAt,
      if (lastSeenAt != null) 'last_seen_at': lastSeenAt,
      if (missCount != null) 'miss_count': missCount,
      if (goneAt != null) 'gone_at': goneAt,
      if (contentHash != null) 'content_hash': contentHash,
    });
  }

  LmsItemsCompanion copyWith({
    Value<int>? id,
    Value<String>? remoteKey,
    Value<int>? courseId,
    Value<String>? courseName,
    Value<String>? title,
    Value<LmsItemKind>? kind,
    Value<DateTime?>? dueAt,
    Value<bool>? dueTimeUnknown,
    Value<DateTime?>? openAt,
    Value<int?>? videoMin,
    Value<int?>? requiredMin,
    Value<int?>? watchedMin,
    Value<bool?>? officiallyDone,
    Value<bool?>? submitted,
    Value<String?>? link,
    Value<DateTime>? firstSeenAt,
    Value<DateTime>? lastSeenAt,
    Value<int>? missCount,
    Value<DateTime?>? goneAt,
    Value<String>? contentHash,
  }) {
    return LmsItemsCompanion(
      id: id ?? this.id,
      remoteKey: remoteKey ?? this.remoteKey,
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      dueAt: dueAt ?? this.dueAt,
      dueTimeUnknown: dueTimeUnknown ?? this.dueTimeUnknown,
      openAt: openAt ?? this.openAt,
      videoMin: videoMin ?? this.videoMin,
      requiredMin: requiredMin ?? this.requiredMin,
      watchedMin: watchedMin ?? this.watchedMin,
      officiallyDone: officiallyDone ?? this.officiallyDone,
      submitted: submitted ?? this.submitted,
      link: link ?? this.link,
      firstSeenAt: firstSeenAt ?? this.firstSeenAt,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      missCount: missCount ?? this.missCount,
      goneAt: goneAt ?? this.goneAt,
      contentHash: contentHash ?? this.contentHash,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (remoteKey.present) {
      map['remote_key'] = Variable<String>(remoteKey.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (courseName.present) {
      map['course_name'] = Variable<String>(courseName.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $LmsItemsTable.$converterkind.toSql(kind.value),
      );
    }
    if (dueAt.present) {
      map['due_at'] = Variable<DateTime>(
        $LmsItemsTable.$converterdueAtn.toSql(dueAt.value),
      );
    }
    if (dueTimeUnknown.present) {
      map['due_time_unknown'] = Variable<bool>(dueTimeUnknown.value);
    }
    if (openAt.present) {
      map['open_at'] = Variable<DateTime>(
        $LmsItemsTable.$converteropenAtn.toSql(openAt.value),
      );
    }
    if (videoMin.present) {
      map['video_min'] = Variable<int>(videoMin.value);
    }
    if (requiredMin.present) {
      map['required_min'] = Variable<int>(requiredMin.value);
    }
    if (watchedMin.present) {
      map['watched_min'] = Variable<int>(watchedMin.value);
    }
    if (officiallyDone.present) {
      map['officially_done'] = Variable<bool>(officiallyDone.value);
    }
    if (submitted.present) {
      map['submitted'] = Variable<bool>(submitted.value);
    }
    if (link.present) {
      map['link'] = Variable<String>(link.value);
    }
    if (firstSeenAt.present) {
      map['first_seen_at'] = Variable<DateTime>(
        $LmsItemsTable.$converterfirstSeenAt.toSql(firstSeenAt.value),
      );
    }
    if (lastSeenAt.present) {
      map['last_seen_at'] = Variable<DateTime>(
        $LmsItemsTable.$converterlastSeenAt.toSql(lastSeenAt.value),
      );
    }
    if (missCount.present) {
      map['miss_count'] = Variable<int>(missCount.value);
    }
    if (goneAt.present) {
      map['gone_at'] = Variable<DateTime>(
        $LmsItemsTable.$convertergoneAtn.toSql(goneAt.value),
      );
    }
    if (contentHash.present) {
      map['content_hash'] = Variable<String>(contentHash.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LmsItemsCompanion(')
          ..write('id: $id, ')
          ..write('remoteKey: $remoteKey, ')
          ..write('courseId: $courseId, ')
          ..write('courseName: $courseName, ')
          ..write('title: $title, ')
          ..write('kind: $kind, ')
          ..write('dueAt: $dueAt, ')
          ..write('dueTimeUnknown: $dueTimeUnknown, ')
          ..write('openAt: $openAt, ')
          ..write('videoMin: $videoMin, ')
          ..write('requiredMin: $requiredMin, ')
          ..write('watchedMin: $watchedMin, ')
          ..write('officiallyDone: $officiallyDone, ')
          ..write('submitted: $submitted, ')
          ..write('link: $link, ')
          ..write('firstSeenAt: $firstSeenAt, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('missCount: $missCount, ')
          ..write('goneAt: $goneAt, ')
          ..write('contentHash: $contentHash')
          ..write(')'))
        .toString();
  }
}

class $TasksTable extends Tasks with TableInfo<$TasksTable, Task> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TaskKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TaskKind>($TasksTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> dueAt =
      GeneratedColumn<DateTime>(
        'due_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TasksTable.$converterdueAtn);
  static const VerificationMeta _dueTimeUnknownMeta = const VerificationMeta(
    'dueTimeUnknown',
  );
  @override
  late final GeneratedColumn<bool> dueTimeUnknown = GeneratedColumn<bool>(
    'due_time_unknown',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("due_time_unknown" IN (0, 1))',
    ),
  );
  static const VerificationMeta _estimateMinMeta = const VerificationMeta(
    'estimateMin',
  );
  @override
  late final GeneratedColumn<int> estimateMin = GeneratedColumn<int>(
    'estimate_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spentMinMeta = const VerificationMeta(
    'spentMin',
  );
  @override
  late final GeneratedColumn<int> spentMin = GeneratedColumn<int>(
    'spent_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TaskStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TaskStatus>($TasksTable.$converterstatus);
  static const VerificationMeta _lmsKeyMeta = const VerificationMeta('lmsKey');
  @override
  late final GeneratedColumn<String> lmsKey = GeneratedColumn<String>(
    'lms_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'UNIQUE REFERENCES lms_items (remote_key)',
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
      'REFERENCES courses (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntrySource?, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<EntrySource?>($TasksTable.$convertersourcen);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> completedAt =
      GeneratedColumn<DateTime>(
        'completed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TasksTable.$convertercompletedAtn);
  static const VerificationMeta _actualMinMeta = const VerificationMeta(
    'actualMin',
  );
  @override
  late final GeneratedColumn<int> actualMin = GeneratedColumn<int>(
    'actual_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _partialGoalMinMeta = const VerificationMeta(
    'partialGoalMin',
  );
  @override
  late final GeneratedColumn<int> partialGoalMin = GeneratedColumn<int>(
    'partial_goal_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nightWindowFromMeta = const VerificationMeta(
    'nightWindowFrom',
  );
  @override
  late final GeneratedColumn<String> nightWindowFrom = GeneratedColumn<String>(
    'night_window_from',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deferredUntilMeta = const VerificationMeta(
    'deferredUntil',
  );
  @override
  late final GeneratedColumn<String> deferredUntil = GeneratedColumn<String>(
    'deferred_until',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TaskLevel?, String> importance =
      GeneratedColumn<String>(
        'importance',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<TaskLevel?>($TasksTable.$converterimportancen);
  @override
  late final GeneratedColumnWithTypeConverter<TaskLevel?, String> difficulty =
      GeneratedColumn<String>(
        'difficulty',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<TaskLevel?>($TasksTable.$converterdifficultyn);
  static const VerificationMeta _estimateExactMeta = const VerificationMeta(
    'estimateExact',
  );
  @override
  late final GeneratedColumn<bool> estimateExact = GeneratedColumn<bool>(
    'estimate_exact',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("estimate_exact" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _extraMinMeta = const VerificationMeta(
    'extraMin',
  );
  @override
  late final GeneratedColumn<int> extraMin = GeneratedColumn<int>(
    'extra_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _urgentMeta = const VerificationMeta('urgent');
  @override
  late final GeneratedColumn<bool> urgent = GeneratedColumn<bool>(
    'urgent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("urgent" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> actualAt =
      GeneratedColumn<DateTime>(
        'actual_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TasksTable.$converteractualAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    kind,
    dueAt,
    dueTimeUnknown,
    estimateMin,
    spentMin,
    status,
    lmsKey,
    courseId,
    source,
    completedAt,
    actualMin,
    partialGoalMin,
    nightWindowFrom,
    deferredUntil,
    importance,
    difficulty,
    estimateExact,
    extraMin,
    urgent,
    actualAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Task> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('due_time_unknown')) {
      context.handle(
        _dueTimeUnknownMeta,
        dueTimeUnknown.isAcceptableOrUnknown(
          data['due_time_unknown']!,
          _dueTimeUnknownMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dueTimeUnknownMeta);
    }
    if (data.containsKey('estimate_min')) {
      context.handle(
        _estimateMinMeta,
        estimateMin.isAcceptableOrUnknown(
          data['estimate_min']!,
          _estimateMinMeta,
        ),
      );
    }
    if (data.containsKey('spent_min')) {
      context.handle(
        _spentMinMeta,
        spentMin.isAcceptableOrUnknown(data['spent_min']!, _spentMinMeta),
      );
    }
    if (data.containsKey('lms_key')) {
      context.handle(
        _lmsKeyMeta,
        lmsKey.isAcceptableOrUnknown(data['lms_key']!, _lmsKeyMeta),
      );
    }
    if (data.containsKey('course_id')) {
      context.handle(
        _courseIdMeta,
        courseId.isAcceptableOrUnknown(data['course_id']!, _courseIdMeta),
      );
    }
    if (data.containsKey('actual_min')) {
      context.handle(
        _actualMinMeta,
        actualMin.isAcceptableOrUnknown(data['actual_min']!, _actualMinMeta),
      );
    }
    if (data.containsKey('partial_goal_min')) {
      context.handle(
        _partialGoalMinMeta,
        partialGoalMin.isAcceptableOrUnknown(
          data['partial_goal_min']!,
          _partialGoalMinMeta,
        ),
      );
    }
    if (data.containsKey('night_window_from')) {
      context.handle(
        _nightWindowFromMeta,
        nightWindowFrom.isAcceptableOrUnknown(
          data['night_window_from']!,
          _nightWindowFromMeta,
        ),
      );
    }
    if (data.containsKey('deferred_until')) {
      context.handle(
        _deferredUntilMeta,
        deferredUntil.isAcceptableOrUnknown(
          data['deferred_until']!,
          _deferredUntilMeta,
        ),
      );
    }
    if (data.containsKey('estimate_exact')) {
      context.handle(
        _estimateExactMeta,
        estimateExact.isAcceptableOrUnknown(
          data['estimate_exact']!,
          _estimateExactMeta,
        ),
      );
    }
    if (data.containsKey('extra_min')) {
      context.handle(
        _extraMinMeta,
        extraMin.isAcceptableOrUnknown(data['extra_min']!, _extraMinMeta),
      );
    }
    if (data.containsKey('urgent')) {
      context.handle(
        _urgentMeta,
        urgent.isAcceptableOrUnknown(data['urgent']!, _urgentMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Task map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Task(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      kind: $TasksTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      dueAt: $TasksTable.$converterdueAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}due_at'],
        ),
      ),
      dueTimeUnknown: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}due_time_unknown'],
      )!,
      estimateMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimate_min'],
      ),
      spentMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}spent_min'],
      ),
      status: $TasksTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      lmsKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lms_key'],
      ),
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      ),
      source: $TasksTable.$convertersourcen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        ),
      ),
      completedAt: $TasksTable.$convertercompletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}completed_at'],
        ),
      ),
      actualMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_min'],
      ),
      partialGoalMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}partial_goal_min'],
      ),
      nightWindowFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}night_window_from'],
      ),
      deferredUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}deferred_until'],
      ),
      importance: $TasksTable.$converterimportancen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}importance'],
        ),
      ),
      difficulty: $TasksTable.$converterdifficultyn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}difficulty'],
        ),
      ),
      estimateExact: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}estimate_exact'],
      )!,
      extraMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}extra_min'],
      ),
      urgent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}urgent'],
      )!,
      actualAt: $TasksTable.$converteractualAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}actual_at'],
        ),
      ),
    );
  }

  @override
  $TasksTable createAlias(String alias) {
    return $TasksTable(attachedDatabase, alias);
  }

  static TypeConverter<TaskKind, String> $converterkind = const EnumConverter(
    TaskKind.values,
  );
  static TypeConverter<DateTime, DateTime> $converterdueAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converterdueAtn =
      NullAwareTypeConverter.wrap($converterdueAt);
  static TypeConverter<TaskStatus, String> $converterstatus =
      const EnumConverter(TaskStatus.values);
  static TypeConverter<EntrySource, String> $convertersource =
      const EnumConverter(EntrySource.values, fallback: EntrySource.manual);
  static TypeConverter<EntrySource?, String?> $convertersourcen =
      NullAwareTypeConverter.wrap($convertersource);
  static TypeConverter<DateTime, DateTime> $convertercompletedAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $convertercompletedAtn =
      NullAwareTypeConverter.wrap($convertercompletedAt);
  static TypeConverter<TaskLevel, String> $converterimportance =
      const EnumConverter(TaskLevel.values, fallback: TaskLevel.normal);
  static TypeConverter<TaskLevel?, String?> $converterimportancen =
      NullAwareTypeConverter.wrap($converterimportance);
  static TypeConverter<TaskLevel, String> $converterdifficulty =
      const EnumConverter(TaskLevel.values, fallback: TaskLevel.normal);
  static TypeConverter<TaskLevel?, String?> $converterdifficultyn =
      NullAwareTypeConverter.wrap($converterdifficulty);
  static TypeConverter<DateTime, DateTime> $converteractualAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converteractualAtn =
      NullAwareTypeConverter.wrap($converteractualAt);
}

class TasksCompanion extends UpdateCompanion<Task> {
  final Value<int> id;
  final Value<String> title;
  final Value<TaskKind> kind;
  final Value<DateTime?> dueAt;
  final Value<bool> dueTimeUnknown;
  final Value<int?> estimateMin;
  final Value<int?> spentMin;
  final Value<TaskStatus> status;
  final Value<String?> lmsKey;
  final Value<int?> courseId;
  final Value<EntrySource?> source;
  final Value<DateTime?> completedAt;
  final Value<int?> actualMin;
  final Value<int?> partialGoalMin;
  final Value<String?> nightWindowFrom;
  final Value<String?> deferredUntil;
  final Value<TaskLevel?> importance;
  final Value<TaskLevel?> difficulty;
  final Value<bool> estimateExact;
  final Value<int?> extraMin;
  final Value<bool> urgent;
  final Value<DateTime?> actualAt;
  const TasksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.kind = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.dueTimeUnknown = const Value.absent(),
    this.estimateMin = const Value.absent(),
    this.spentMin = const Value.absent(),
    this.status = const Value.absent(),
    this.lmsKey = const Value.absent(),
    this.courseId = const Value.absent(),
    this.source = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.actualMin = const Value.absent(),
    this.partialGoalMin = const Value.absent(),
    this.nightWindowFrom = const Value.absent(),
    this.deferredUntil = const Value.absent(),
    this.importance = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.estimateExact = const Value.absent(),
    this.extraMin = const Value.absent(),
    this.urgent = const Value.absent(),
    this.actualAt = const Value.absent(),
  });
  TasksCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required TaskKind kind,
    this.dueAt = const Value.absent(),
    required bool dueTimeUnknown,
    this.estimateMin = const Value.absent(),
    this.spentMin = const Value.absent(),
    required TaskStatus status,
    this.lmsKey = const Value.absent(),
    this.courseId = const Value.absent(),
    this.source = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.actualMin = const Value.absent(),
    this.partialGoalMin = const Value.absent(),
    this.nightWindowFrom = const Value.absent(),
    this.deferredUntil = const Value.absent(),
    this.importance = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.estimateExact = const Value.absent(),
    this.extraMin = const Value.absent(),
    this.urgent = const Value.absent(),
    this.actualAt = const Value.absent(),
  }) : title = Value(title),
       kind = Value(kind),
       dueTimeUnknown = Value(dueTimeUnknown),
       status = Value(status);
  static Insertable<Task> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? kind,
    Expression<DateTime>? dueAt,
    Expression<bool>? dueTimeUnknown,
    Expression<int>? estimateMin,
    Expression<int>? spentMin,
    Expression<String>? status,
    Expression<String>? lmsKey,
    Expression<int>? courseId,
    Expression<String>? source,
    Expression<DateTime>? completedAt,
    Expression<int>? actualMin,
    Expression<int>? partialGoalMin,
    Expression<String>? nightWindowFrom,
    Expression<String>? deferredUntil,
    Expression<String>? importance,
    Expression<String>? difficulty,
    Expression<bool>? estimateExact,
    Expression<int>? extraMin,
    Expression<bool>? urgent,
    Expression<DateTime>? actualAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (kind != null) 'kind': kind,
      if (dueAt != null) 'due_at': dueAt,
      if (dueTimeUnknown != null) 'due_time_unknown': dueTimeUnknown,
      if (estimateMin != null) 'estimate_min': estimateMin,
      if (spentMin != null) 'spent_min': spentMin,
      if (status != null) 'status': status,
      if (lmsKey != null) 'lms_key': lmsKey,
      if (courseId != null) 'course_id': courseId,
      if (source != null) 'source': source,
      if (completedAt != null) 'completed_at': completedAt,
      if (actualMin != null) 'actual_min': actualMin,
      if (partialGoalMin != null) 'partial_goal_min': partialGoalMin,
      if (nightWindowFrom != null) 'night_window_from': nightWindowFrom,
      if (deferredUntil != null) 'deferred_until': deferredUntil,
      if (importance != null) 'importance': importance,
      if (difficulty != null) 'difficulty': difficulty,
      if (estimateExact != null) 'estimate_exact': estimateExact,
      if (extraMin != null) 'extra_min': extraMin,
      if (urgent != null) 'urgent': urgent,
      if (actualAt != null) 'actual_at': actualAt,
    });
  }

  TasksCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<TaskKind>? kind,
    Value<DateTime?>? dueAt,
    Value<bool>? dueTimeUnknown,
    Value<int?>? estimateMin,
    Value<int?>? spentMin,
    Value<TaskStatus>? status,
    Value<String?>? lmsKey,
    Value<int?>? courseId,
    Value<EntrySource?>? source,
    Value<DateTime?>? completedAt,
    Value<int?>? actualMin,
    Value<int?>? partialGoalMin,
    Value<String?>? nightWindowFrom,
    Value<String?>? deferredUntil,
    Value<TaskLevel?>? importance,
    Value<TaskLevel?>? difficulty,
    Value<bool>? estimateExact,
    Value<int?>? extraMin,
    Value<bool>? urgent,
    Value<DateTime?>? actualAt,
  }) {
    return TasksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      dueAt: dueAt ?? this.dueAt,
      dueTimeUnknown: dueTimeUnknown ?? this.dueTimeUnknown,
      estimateMin: estimateMin ?? this.estimateMin,
      spentMin: spentMin ?? this.spentMin,
      status: status ?? this.status,
      lmsKey: lmsKey ?? this.lmsKey,
      courseId: courseId ?? this.courseId,
      source: source ?? this.source,
      completedAt: completedAt ?? this.completedAt,
      actualMin: actualMin ?? this.actualMin,
      partialGoalMin: partialGoalMin ?? this.partialGoalMin,
      nightWindowFrom: nightWindowFrom ?? this.nightWindowFrom,
      deferredUntil: deferredUntil ?? this.deferredUntil,
      importance: importance ?? this.importance,
      difficulty: difficulty ?? this.difficulty,
      estimateExact: estimateExact ?? this.estimateExact,
      extraMin: extraMin ?? this.extraMin,
      urgent: urgent ?? this.urgent,
      actualAt: actualAt ?? this.actualAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $TasksTable.$converterkind.toSql(kind.value),
      );
    }
    if (dueAt.present) {
      map['due_at'] = Variable<DateTime>(
        $TasksTable.$converterdueAtn.toSql(dueAt.value),
      );
    }
    if (dueTimeUnknown.present) {
      map['due_time_unknown'] = Variable<bool>(dueTimeUnknown.value);
    }
    if (estimateMin.present) {
      map['estimate_min'] = Variable<int>(estimateMin.value);
    }
    if (spentMin.present) {
      map['spent_min'] = Variable<int>(spentMin.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $TasksTable.$converterstatus.toSql(status.value),
      );
    }
    if (lmsKey.present) {
      map['lms_key'] = Variable<String>(lmsKey.value);
    }
    if (courseId.present) {
      map['course_id'] = Variable<int>(courseId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $TasksTable.$convertersourcen.toSql(source.value),
      );
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(
        $TasksTable.$convertercompletedAtn.toSql(completedAt.value),
      );
    }
    if (actualMin.present) {
      map['actual_min'] = Variable<int>(actualMin.value);
    }
    if (partialGoalMin.present) {
      map['partial_goal_min'] = Variable<int>(partialGoalMin.value);
    }
    if (nightWindowFrom.present) {
      map['night_window_from'] = Variable<String>(nightWindowFrom.value);
    }
    if (deferredUntil.present) {
      map['deferred_until'] = Variable<String>(deferredUntil.value);
    }
    if (importance.present) {
      map['importance'] = Variable<String>(
        $TasksTable.$converterimportancen.toSql(importance.value),
      );
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<String>(
        $TasksTable.$converterdifficultyn.toSql(difficulty.value),
      );
    }
    if (estimateExact.present) {
      map['estimate_exact'] = Variable<bool>(estimateExact.value);
    }
    if (extraMin.present) {
      map['extra_min'] = Variable<int>(extraMin.value);
    }
    if (urgent.present) {
      map['urgent'] = Variable<bool>(urgent.value);
    }
    if (actualAt.present) {
      map['actual_at'] = Variable<DateTime>(
        $TasksTable.$converteractualAtn.toSql(actualAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('kind: $kind, ')
          ..write('dueAt: $dueAt, ')
          ..write('dueTimeUnknown: $dueTimeUnknown, ')
          ..write('estimateMin: $estimateMin, ')
          ..write('spentMin: $spentMin, ')
          ..write('status: $status, ')
          ..write('lmsKey: $lmsKey, ')
          ..write('courseId: $courseId, ')
          ..write('source: $source, ')
          ..write('completedAt: $completedAt, ')
          ..write('actualMin: $actualMin, ')
          ..write('partialGoalMin: $partialGoalMin, ')
          ..write('nightWindowFrom: $nightWindowFrom, ')
          ..write('deferredUntil: $deferredUntil, ')
          ..write('importance: $importance, ')
          ..write('difficulty: $difficulty, ')
          ..write('estimateExact: $estimateExact, ')
          ..write('extraMin: $extraMin, ')
          ..write('urgent: $urgent, ')
          ..write('actualAt: $actualAt')
          ..write(')'))
        .toString();
  }
}

class $PlanBlocksTable extends PlanBlocks
    with TableInfo<$PlanBlocksTable, PlanBlock> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlanBlocksTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<int> taskId = GeneratedColumn<int>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tasks (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> startAt =
      GeneratedColumn<DateTime>(
        'start_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PlanBlocksTable.$converterstartAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> endAt =
      GeneratedColumn<DateTime>(
        'end_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PlanBlocksTable.$converterendAt);
  @override
  late final GeneratedColumnWithTypeConverter<PlanBlockStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PlanBlockStatus>($PlanBlocksTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<BlockSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BlockSource>($PlanBlocksTable.$convertersource);
  @override
  late final GeneratedColumnWithTypeConverter<BlockReason?, String> reason =
      GeneratedColumn<String>(
        'reason',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<BlockReason?>($PlanBlocksTable.$converterreason);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> answeredAt =
      GeneratedColumn<DateTime>(
        'answered_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PlanBlocksTable.$converteransweredAtn);
  static const VerificationMeta _fromBriefingMeta = const VerificationMeta(
    'fromBriefing',
  );
  @override
  late final GeneratedColumn<bool> fromBriefing = GeneratedColumn<bool>(
    'from_briefing',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("from_briefing" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    taskId,
    startAt,
    endAt,
    status,
    source,
    reason,
    answeredAt,
    fromBriefing,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'plan_blocks';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlanBlock> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('from_briefing')) {
      context.handle(
        _fromBriefingMeta,
        fromBriefing.isAcceptableOrUnknown(
          data['from_briefing']!,
          _fromBriefingMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlanBlock map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlanBlock(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}task_id'],
      )!,
      startAt: $PlanBlocksTable.$converterstartAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}start_at'],
        )!,
      ),
      endAt: $PlanBlocksTable.$converterendAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}end_at'],
        )!,
      ),
      status: $PlanBlocksTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      source: $PlanBlocksTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      reason: $PlanBlocksTable.$converterreason.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reason'],
        ),
      ),
      answeredAt: $PlanBlocksTable.$converteransweredAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}answered_at'],
        ),
      ),
      fromBriefing: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}from_briefing'],
      )!,
    );
  }

  @override
  $PlanBlocksTable createAlias(String alias) {
    return $PlanBlocksTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, DateTime> $converterstartAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $converterendAt =
      const KstDateTimeConverter();
  static TypeConverter<PlanBlockStatus, String> $converterstatus =
      const EnumConverter(
        PlanBlockStatus.values,
        fallback: PlanBlockStatus.dismissed,
      );
  static TypeConverter<BlockSource, String> $convertersource =
      const EnumConverter(BlockSource.values, fallback: BlockSource.manual);
  static TypeConverter<BlockReason?, String?> $converterreason =
      const BlockReasonConverter();
  static TypeConverter<DateTime, DateTime> $converteransweredAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converteransweredAtn =
      NullAwareTypeConverter.wrap($converteransweredAt);
}

class PlanBlocksCompanion extends UpdateCompanion<PlanBlock> {
  final Value<int> id;
  final Value<int> taskId;
  final Value<DateTime> startAt;
  final Value<DateTime> endAt;
  final Value<PlanBlockStatus> status;
  final Value<BlockSource> source;
  final Value<BlockReason?> reason;
  final Value<DateTime?> answeredAt;
  final Value<bool> fromBriefing;
  const PlanBlocksCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.reason = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.fromBriefing = const Value.absent(),
  });
  PlanBlocksCompanion.insert({
    this.id = const Value.absent(),
    required int taskId,
    required DateTime startAt,
    required DateTime endAt,
    required PlanBlockStatus status,
    required BlockSource source,
    this.reason = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.fromBriefing = const Value.absent(),
  }) : taskId = Value(taskId),
       startAt = Value(startAt),
       endAt = Value(endAt),
       status = Value(status),
       source = Value(source);
  static Insertable<PlanBlock> custom({
    Expression<int>? id,
    Expression<int>? taskId,
    Expression<DateTime>? startAt,
    Expression<DateTime>? endAt,
    Expression<String>? status,
    Expression<String>? source,
    Expression<String>? reason,
    Expression<DateTime>? answeredAt,
    Expression<bool>? fromBriefing,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (status != null) 'status': status,
      if (source != null) 'source': source,
      if (reason != null) 'reason': reason,
      if (answeredAt != null) 'answered_at': answeredAt,
      if (fromBriefing != null) 'from_briefing': fromBriefing,
    });
  }

  PlanBlocksCompanion copyWith({
    Value<int>? id,
    Value<int>? taskId,
    Value<DateTime>? startAt,
    Value<DateTime>? endAt,
    Value<PlanBlockStatus>? status,
    Value<BlockSource>? source,
    Value<BlockReason?>? reason,
    Value<DateTime?>? answeredAt,
    Value<bool>? fromBriefing,
  }) {
    return PlanBlocksCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      status: status ?? this.status,
      source: source ?? this.source,
      reason: reason ?? this.reason,
      answeredAt: answeredAt ?? this.answeredAt,
      fromBriefing: fromBriefing ?? this.fromBriefing,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<int>(taskId.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<DateTime>(
        $PlanBlocksTable.$converterstartAt.toSql(startAt.value),
      );
    }
    if (endAt.present) {
      map['end_at'] = Variable<DateTime>(
        $PlanBlocksTable.$converterendAt.toSql(endAt.value),
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $PlanBlocksTable.$converterstatus.toSql(status.value),
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $PlanBlocksTable.$convertersource.toSql(source.value),
      );
    }
    if (reason.present) {
      map['reason'] = Variable<String>(
        $PlanBlocksTable.$converterreason.toSql(reason.value),
      );
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<DateTime>(
        $PlanBlocksTable.$converteransweredAtn.toSql(answeredAt.value),
      );
    }
    if (fromBriefing.present) {
      map['from_briefing'] = Variable<bool>(fromBriefing.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlanBlocksCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('reason: $reason, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('fromBriefing: $fromBriefing')
          ..write(')'))
        .toString();
  }
}

class $RulesTable extends Rules with TableInfo<$RulesTable, Rule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RulesTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<RuleKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RuleKind>($RulesTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<RuleParams, String> params =
      GeneratedColumn<String>(
        'params',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RuleParams>($RulesTable.$converterparams);
  @override
  late final GeneratedColumnWithTypeConverter<List<int>?, String> weekdays =
      GeneratedColumn<String>(
        'weekdays',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<List<int>?>($RulesTable.$converterweekdaysn);
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("active" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntrySource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntrySource>($RulesTable.$convertersource);
  static const VerificationMeta _sentenceMeta = const VerificationMeta(
    'sentence',
  );
  @override
  late final GeneratedColumn<String> sentence = GeneratedColumn<String>(
    'sentence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> createdAt =
      GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RulesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> updatedAt =
      GeneratedColumn<DateTime>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RulesTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    params,
    weekdays,
    active,
    source,
    sentence,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<Rule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('active')) {
      context.handle(
        _activeMeta,
        active.isAcceptableOrUnknown(data['active']!, _activeMeta),
      );
    } else if (isInserting) {
      context.missing(_activeMeta);
    }
    if (data.containsKey('sentence')) {
      context.handle(
        _sentenceMeta,
        sentence.isAcceptableOrUnknown(data['sentence']!, _sentenceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Rule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Rule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: $RulesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      params: $RulesTable.$converterparams.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}params'],
        )!,
      ),
      weekdays: $RulesTable.$converterweekdaysn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}weekdays'],
        ),
      ),
      active: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}active'],
      )!,
      source: $RulesTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      sentence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sentence'],
      ),
      createdAt: $RulesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $RulesTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
    );
  }

  @override
  $RulesTable createAlias(String alias) {
    return $RulesTable(attachedDatabase, alias);
  }

  static TypeConverter<RuleKind, String> $converterkind = const EnumConverter(
    RuleKind.values,
  );
  static TypeConverter<RuleParams, String> $converterparams =
      const RuleParamsConverter();
  static TypeConverter<List<int>, String> $converterweekdays =
      const IntListConverter();
  static TypeConverter<List<int>?, String?> $converterweekdaysn =
      NullAwareTypeConverter.wrap($converterweekdays);
  static TypeConverter<EntrySource, String> $convertersource =
      const EnumConverter(EntrySource.values, fallback: EntrySource.manual);
  static TypeConverter<DateTime, DateTime> $convertercreatedAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $converterupdatedAt =
      const KstDateTimeConverter();
}

class RulesCompanion extends UpdateCompanion<Rule> {
  final Value<int> id;
  final Value<RuleKind> kind;
  final Value<RuleParams> params;
  final Value<List<int>?> weekdays;
  final Value<bool> active;
  final Value<EntrySource> source;
  final Value<String?> sentence;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  const RulesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.params = const Value.absent(),
    this.weekdays = const Value.absent(),
    this.active = const Value.absent(),
    this.source = const Value.absent(),
    this.sentence = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  RulesCompanion.insert({
    this.id = const Value.absent(),
    required RuleKind kind,
    required RuleParams params,
    this.weekdays = const Value.absent(),
    required bool active,
    required EntrySource source,
    this.sentence = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : kind = Value(kind),
       params = Value(params),
       active = Value(active),
       source = Value(source),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Rule> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? params,
    Expression<String>? weekdays,
    Expression<bool>? active,
    Expression<String>? source,
    Expression<String>? sentence,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (params != null) 'params': params,
      if (weekdays != null) 'weekdays': weekdays,
      if (active != null) 'active': active,
      if (source != null) 'source': source,
      if (sentence != null) 'sentence': sentence,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  RulesCompanion copyWith({
    Value<int>? id,
    Value<RuleKind>? kind,
    Value<RuleParams>? params,
    Value<List<int>?>? weekdays,
    Value<bool>? active,
    Value<EntrySource>? source,
    Value<String?>? sentence,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
  }) {
    return RulesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      params: params ?? this.params,
      weekdays: weekdays ?? this.weekdays,
      active: active ?? this.active,
      source: source ?? this.source,
      sentence: sentence ?? this.sentence,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $RulesTable.$converterkind.toSql(kind.value),
      );
    }
    if (params.present) {
      map['params'] = Variable<String>(
        $RulesTable.$converterparams.toSql(params.value),
      );
    }
    if (weekdays.present) {
      map['weekdays'] = Variable<String>(
        $RulesTable.$converterweekdaysn.toSql(weekdays.value),
      );
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $RulesTable.$convertersource.toSql(source.value),
      );
    }
    if (sentence.present) {
      map['sentence'] = Variable<String>(sentence.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(
        $RulesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(
        $RulesTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RulesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('params: $params, ')
          ..write('weekdays: $weekdays, ')
          ..write('active: $active, ')
          ..write('source: $source, ')
          ..write('sentence: $sentence, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $LmsItemChangesTable extends LmsItemChanges
    with TableInfo<$LmsItemChangesTable, LmsItemChange> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LmsItemChangesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _remoteKeyMeta = const VerificationMeta(
    'remoteKey',
  );
  @override
  late final GeneratedColumn<String> remoteKey = GeneratedColumn<String>(
    'remote_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fieldMeta = const VerificationMeta('field');
  @override
  late final GeneratedColumn<String> field = GeneratedColumn<String>(
    'field',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _oldValueMeta = const VerificationMeta(
    'oldValue',
  );
  @override
  late final GeneratedColumn<String> oldValue = GeneratedColumn<String>(
    'old_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _newValueMeta = const VerificationMeta(
    'newValue',
  );
  @override
  late final GeneratedColumn<String> newValue = GeneratedColumn<String>(
    'new_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> changedAt =
      GeneratedColumn<DateTime>(
        'changed_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($LmsItemChangesTable.$converterchangedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteKey,
    field,
    oldValue,
    newValue,
    changedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lms_item_changes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LmsItemChange> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('remote_key')) {
      context.handle(
        _remoteKeyMeta,
        remoteKey.isAcceptableOrUnknown(data['remote_key']!, _remoteKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteKeyMeta);
    }
    if (data.containsKey('field')) {
      context.handle(
        _fieldMeta,
        field.isAcceptableOrUnknown(data['field']!, _fieldMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldMeta);
    }
    if (data.containsKey('old_value')) {
      context.handle(
        _oldValueMeta,
        oldValue.isAcceptableOrUnknown(data['old_value']!, _oldValueMeta),
      );
    }
    if (data.containsKey('new_value')) {
      context.handle(
        _newValueMeta,
        newValue.isAcceptableOrUnknown(data['new_value']!, _newValueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LmsItemChange map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LmsItemChange(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      remoteKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_key'],
      )!,
      field: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field'],
      )!,
      oldValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}old_value'],
      ),
      newValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}new_value'],
      ),
      changedAt: $LmsItemChangesTable.$converterchangedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}changed_at'],
        )!,
      ),
    );
  }

  @override
  $LmsItemChangesTable createAlias(String alias) {
    return $LmsItemChangesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, DateTime> $converterchangedAt =
      const KstDateTimeConverter();
}

class LmsItemChangesCompanion extends UpdateCompanion<LmsItemChange> {
  final Value<int> id;
  final Value<String> remoteKey;
  final Value<String> field;
  final Value<String?> oldValue;
  final Value<String?> newValue;
  final Value<DateTime> changedAt;
  const LmsItemChangesCompanion({
    this.id = const Value.absent(),
    this.remoteKey = const Value.absent(),
    this.field = const Value.absent(),
    this.oldValue = const Value.absent(),
    this.newValue = const Value.absent(),
    this.changedAt = const Value.absent(),
  });
  LmsItemChangesCompanion.insert({
    this.id = const Value.absent(),
    required String remoteKey,
    required String field,
    this.oldValue = const Value.absent(),
    this.newValue = const Value.absent(),
    required DateTime changedAt,
  }) : remoteKey = Value(remoteKey),
       field = Value(field),
       changedAt = Value(changedAt);
  static Insertable<LmsItemChange> custom({
    Expression<int>? id,
    Expression<String>? remoteKey,
    Expression<String>? field,
    Expression<String>? oldValue,
    Expression<String>? newValue,
    Expression<DateTime>? changedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteKey != null) 'remote_key': remoteKey,
      if (field != null) 'field': field,
      if (oldValue != null) 'old_value': oldValue,
      if (newValue != null) 'new_value': newValue,
      if (changedAt != null) 'changed_at': changedAt,
    });
  }

  LmsItemChangesCompanion copyWith({
    Value<int>? id,
    Value<String>? remoteKey,
    Value<String>? field,
    Value<String?>? oldValue,
    Value<String?>? newValue,
    Value<DateTime>? changedAt,
  }) {
    return LmsItemChangesCompanion(
      id: id ?? this.id,
      remoteKey: remoteKey ?? this.remoteKey,
      field: field ?? this.field,
      oldValue: oldValue ?? this.oldValue,
      newValue: newValue ?? this.newValue,
      changedAt: changedAt ?? this.changedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (remoteKey.present) {
      map['remote_key'] = Variable<String>(remoteKey.value);
    }
    if (field.present) {
      map['field'] = Variable<String>(field.value);
    }
    if (oldValue.present) {
      map['old_value'] = Variable<String>(oldValue.value);
    }
    if (newValue.present) {
      map['new_value'] = Variable<String>(newValue.value);
    }
    if (changedAt.present) {
      map['changed_at'] = Variable<DateTime>(
        $LmsItemChangesTable.$converterchangedAt.toSql(changedAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LmsItemChangesCompanion(')
          ..write('id: $id, ')
          ..write('remoteKey: $remoteKey, ')
          ..write('field: $field, ')
          ..write('oldValue: $oldValue, ')
          ..write('newValue: $newValue, ')
          ..write('changedAt: $changedAt')
          ..write(')'))
        .toString();
  }
}

class $BriefingsTable extends Briefings
    with TableInfo<$BriefingsTable, Briefing> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BriefingsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> createdAt =
      GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($BriefingsTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> openedAt =
      GeneratedColumn<DateTime>(
        'opened_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($BriefingsTable.$converteropenedAtn);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> confirmedAt =
      GeneratedColumn<DateTime>(
        'confirmed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($BriefingsTable.$converterconfirmedAtn);
  static const VerificationMeta _editCountMeta = const VerificationMeta(
    'editCount',
  );
  @override
  late final GeneratedColumn<int> editCount = GeneratedColumn<int>(
    'edit_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    date,
    createdAt,
    openedAt,
    confirmedAt,
    editCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'briefings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Briefing> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('edit_count')) {
      context.handle(
        _editCountMeta,
        editCount.isAcceptableOrUnknown(data['edit_count']!, _editCountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Briefing map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Briefing(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      createdAt: $BriefingsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      openedAt: $BriefingsTable.$converteropenedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}opened_at'],
        ),
      ),
      confirmedAt: $BriefingsTable.$converterconfirmedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}confirmed_at'],
        ),
      ),
      editCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}edit_count'],
      )!,
    );
  }

  @override
  $BriefingsTable createAlias(String alias) {
    return $BriefingsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, DateTime> $convertercreatedAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $converteropenedAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converteropenedAtn =
      NullAwareTypeConverter.wrap($converteropenedAt);
  static TypeConverter<DateTime, DateTime> $converterconfirmedAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converterconfirmedAtn =
      NullAwareTypeConverter.wrap($converterconfirmedAt);
}

class BriefingsCompanion extends UpdateCompanion<Briefing> {
  final Value<int> id;
  final Value<String> date;
  final Value<DateTime> createdAt;
  final Value<DateTime?> openedAt;
  final Value<DateTime?> confirmedAt;
  final Value<int> editCount;
  const BriefingsCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    this.editCount = const Value.absent(),
  });
  BriefingsCompanion.insert({
    this.id = const Value.absent(),
    required String date,
    required DateTime createdAt,
    this.openedAt = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    this.editCount = const Value.absent(),
  }) : date = Value(date),
       createdAt = Value(createdAt);
  static Insertable<Briefing> custom({
    Expression<int>? id,
    Expression<String>? date,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? openedAt,
    Expression<DateTime>? confirmedAt,
    Expression<int>? editCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (createdAt != null) 'created_at': createdAt,
      if (openedAt != null) 'opened_at': openedAt,
      if (confirmedAt != null) 'confirmed_at': confirmedAt,
      if (editCount != null) 'edit_count': editCount,
    });
  }

  BriefingsCompanion copyWith({
    Value<int>? id,
    Value<String>? date,
    Value<DateTime>? createdAt,
    Value<DateTime?>? openedAt,
    Value<DateTime?>? confirmedAt,
    Value<int>? editCount,
  }) {
    return BriefingsCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      openedAt: openedAt ?? this.openedAt,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      editCount: editCount ?? this.editCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(
        $BriefingsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<DateTime>(
        $BriefingsTable.$converteropenedAtn.toSql(openedAt.value),
      );
    }
    if (confirmedAt.present) {
      map['confirmed_at'] = Variable<DateTime>(
        $BriefingsTable.$converterconfirmedAtn.toSql(confirmedAt.value),
      );
    }
    if (editCount.present) {
      map['edit_count'] = Variable<int>(editCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BriefingsCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('createdAt: $createdAt, ')
          ..write('openedAt: $openedAt, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('editCount: $editCount')
          ..write(')'))
        .toString();
  }
}

class $SyncRunsTable extends SyncRuns with TableInfo<$SyncRunsTable, SyncRun> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncRunsTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> startedAt =
      GeneratedColumn<DateTime>(
        'started_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SyncRunsTable.$converterstartedAt);
  @override
  late final GeneratedColumnWithTypeConverter<SyncTrigger, String> trigger =
      GeneratedColumn<String>(
        'trigger',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SyncTrigger>($SyncRunsTable.$convertertrigger);
  @override
  late final GeneratedColumnWithTypeConverter<SyncScope, String> scope =
      GeneratedColumn<String>(
        'scope',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SyncScope>($SyncRunsTable.$converterscope);
  @override
  late final GeneratedColumnWithTypeConverter<SyncResultKind, String> result =
      GeneratedColumn<String>(
        'result',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SyncResultKind>($SyncRunsTable.$converterresult);
  static const VerificationMeta _changedCountMeta = const VerificationMeta(
    'changedCount',
  );
  @override
  late final GeneratedColumn<int> changedCount = GeneratedColumn<int>(
    'changed_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<int>?, String>
  failedCourseIds = GeneratedColumn<String>(
    'failed_course_ids',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<List<int>?>($SyncRunsTable.$converterfailedCourseIdsn);
  static const VerificationMeta _elapsedMsMeta = const VerificationMeta(
    'elapsedMs',
  );
  @override
  late final GeneratedColumn<int> elapsedMs = GeneratedColumn<int>(
    'elapsed_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailMeta = const VerificationMeta('detail');
  @override
  late final GeneratedColumn<String> detail = GeneratedColumn<String>(
    'detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startedAt,
    trigger,
    scope,
    result,
    changedCount,
    failedCourseIds,
    elapsedMs,
    detail,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_runs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncRun> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('changed_count')) {
      context.handle(
        _changedCountMeta,
        changedCount.isAcceptableOrUnknown(
          data['changed_count']!,
          _changedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_changedCountMeta);
    }
    if (data.containsKey('elapsed_ms')) {
      context.handle(
        _elapsedMsMeta,
        elapsedMs.isAcceptableOrUnknown(data['elapsed_ms']!, _elapsedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_elapsedMsMeta);
    }
    if (data.containsKey('detail')) {
      context.handle(
        _detailMeta,
        detail.isAcceptableOrUnknown(data['detail']!, _detailMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncRun map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncRun(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startedAt: $SyncRunsTable.$converterstartedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}started_at'],
        )!,
      ),
      trigger: $SyncRunsTable.$convertertrigger.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}trigger'],
        )!,
      ),
      scope: $SyncRunsTable.$converterscope.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}scope'],
        )!,
      ),
      result: $SyncRunsTable.$converterresult.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}result'],
        )!,
      ),
      changedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}changed_count'],
      )!,
      failedCourseIds: $SyncRunsTable.$converterfailedCourseIdsn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}failed_course_ids'],
        ),
      ),
      elapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}elapsed_ms'],
      )!,
      detail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail'],
      ),
    );
  }

  @override
  $SyncRunsTable createAlias(String alias) {
    return $SyncRunsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, DateTime> $converterstartedAt =
      const KstDateTimeConverter();
  static TypeConverter<SyncTrigger, String> $convertertrigger =
      const EnumConverter(SyncTrigger.values);
  static TypeConverter<SyncScope, String> $converterscope = const EnumConverter(
    SyncScope.values,
  );
  static TypeConverter<SyncResultKind, String> $converterresult =
      const EnumConverter(
        SyncResultKind.values,
        fallback: SyncResultKind.parseFailure,
      );
  static TypeConverter<List<int>, String> $converterfailedCourseIds =
      const IntListConverter();
  static TypeConverter<List<int>?, String?> $converterfailedCourseIdsn =
      NullAwareTypeConverter.wrap($converterfailedCourseIds);
}

class SyncRunsCompanion extends UpdateCompanion<SyncRun> {
  final Value<int> id;
  final Value<DateTime> startedAt;
  final Value<SyncTrigger> trigger;
  final Value<SyncScope> scope;
  final Value<SyncResultKind> result;
  final Value<int> changedCount;
  final Value<List<int>?> failedCourseIds;
  final Value<int> elapsedMs;
  final Value<String?> detail;
  const SyncRunsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.trigger = const Value.absent(),
    this.scope = const Value.absent(),
    this.result = const Value.absent(),
    this.changedCount = const Value.absent(),
    this.failedCourseIds = const Value.absent(),
    this.elapsedMs = const Value.absent(),
    this.detail = const Value.absent(),
  });
  SyncRunsCompanion.insert({
    this.id = const Value.absent(),
    required DateTime startedAt,
    required SyncTrigger trigger,
    required SyncScope scope,
    required SyncResultKind result,
    required int changedCount,
    this.failedCourseIds = const Value.absent(),
    required int elapsedMs,
    this.detail = const Value.absent(),
  }) : startedAt = Value(startedAt),
       trigger = Value(trigger),
       scope = Value(scope),
       result = Value(result),
       changedCount = Value(changedCount),
       elapsedMs = Value(elapsedMs);
  static Insertable<SyncRun> custom({
    Expression<int>? id,
    Expression<DateTime>? startedAt,
    Expression<String>? trigger,
    Expression<String>? scope,
    Expression<String>? result,
    Expression<int>? changedCount,
    Expression<String>? failedCourseIds,
    Expression<int>? elapsedMs,
    Expression<String>? detail,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (trigger != null) 'trigger': trigger,
      if (scope != null) 'scope': scope,
      if (result != null) 'result': result,
      if (changedCount != null) 'changed_count': changedCount,
      if (failedCourseIds != null) 'failed_course_ids': failedCourseIds,
      if (elapsedMs != null) 'elapsed_ms': elapsedMs,
      if (detail != null) 'detail': detail,
    });
  }

  SyncRunsCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? startedAt,
    Value<SyncTrigger>? trigger,
    Value<SyncScope>? scope,
    Value<SyncResultKind>? result,
    Value<int>? changedCount,
    Value<List<int>?>? failedCourseIds,
    Value<int>? elapsedMs,
    Value<String?>? detail,
  }) {
    return SyncRunsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      trigger: trigger ?? this.trigger,
      scope: scope ?? this.scope,
      result: result ?? this.result,
      changedCount: changedCount ?? this.changedCount,
      failedCourseIds: failedCourseIds ?? this.failedCourseIds,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      detail: detail ?? this.detail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(
        $SyncRunsTable.$converterstartedAt.toSql(startedAt.value),
      );
    }
    if (trigger.present) {
      map['trigger'] = Variable<String>(
        $SyncRunsTable.$convertertrigger.toSql(trigger.value),
      );
    }
    if (scope.present) {
      map['scope'] = Variable<String>(
        $SyncRunsTable.$converterscope.toSql(scope.value),
      );
    }
    if (result.present) {
      map['result'] = Variable<String>(
        $SyncRunsTable.$converterresult.toSql(result.value),
      );
    }
    if (changedCount.present) {
      map['changed_count'] = Variable<int>(changedCount.value);
    }
    if (failedCourseIds.present) {
      map['failed_course_ids'] = Variable<String>(
        $SyncRunsTable.$converterfailedCourseIdsn.toSql(failedCourseIds.value),
      );
    }
    if (elapsedMs.present) {
      map['elapsed_ms'] = Variable<int>(elapsedMs.value);
    }
    if (detail.present) {
      map['detail'] = Variable<String>(detail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncRunsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('trigger: $trigger, ')
          ..write('scope: $scope, ')
          ..write('result: $result, ')
          ..write('changedCount: $changedCount, ')
          ..write('failedCourseIds: $failedCourseIds, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('detail: $detail')
          ..write(')'))
        .toString();
  }
}

class $SyncLeasesTable extends SyncLeases
    with TableInfo<$SyncLeasesTable, SyncLease> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncLeasesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<LeaseHolder, String> holder =
      GeneratedColumn<String>(
        'holder',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LeaseHolder>($SyncLeasesTable.$converterholder);
  static const VerificationMeta _tokenMeta = const VerificationMeta('token');
  @override
  late final GeneratedColumn<String> token = GeneratedColumn<String>(
    'token',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> expiresAt =
      GeneratedColumn<DateTime>(
        'expires_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SyncLeasesTable.$converterexpiresAt);
  @override
  List<GeneratedColumn> get $columns => [id, holder, token, expiresAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_lease';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncLease> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('token')) {
      context.handle(
        _tokenMeta,
        token.isAcceptableOrUnknown(data['token']!, _tokenMeta),
      );
    } else if (isInserting) {
      context.missing(_tokenMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncLease map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncLease(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      holder: $SyncLeasesTable.$converterholder.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}holder'],
        )!,
      ),
      token: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}token'],
      )!,
      expiresAt: $SyncLeasesTable.$converterexpiresAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}expires_at'],
        )!,
      ),
    );
  }

  @override
  $SyncLeasesTable createAlias(String alias) {
    return $SyncLeasesTable(attachedDatabase, alias);
  }

  static TypeConverter<LeaseHolder, String> $converterholder =
      const EnumConverter(LeaseHolder.values);
  static TypeConverter<DateTime, DateTime> $converterexpiresAt =
      const KstDateTimeConverter();
  @override
  bool get withoutRowId => true;
}

class SyncLeasesCompanion extends UpdateCompanion<SyncLease> {
  final Value<int> id;
  final Value<LeaseHolder> holder;
  final Value<String> token;
  final Value<DateTime> expiresAt;
  const SyncLeasesCompanion({
    this.id = const Value.absent(),
    this.holder = const Value.absent(),
    this.token = const Value.absent(),
    this.expiresAt = const Value.absent(),
  });
  SyncLeasesCompanion.insert({
    this.id = const Value.absent(),
    required LeaseHolder holder,
    required String token,
    required DateTime expiresAt,
  }) : holder = Value(holder),
       token = Value(token),
       expiresAt = Value(expiresAt);
  static Insertable<SyncLease> custom({
    Expression<int>? id,
    Expression<String>? holder,
    Expression<String>? token,
    Expression<DateTime>? expiresAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (holder != null) 'holder': holder,
      if (token != null) 'token': token,
      if (expiresAt != null) 'expires_at': expiresAt,
    });
  }

  SyncLeasesCompanion copyWith({
    Value<int>? id,
    Value<LeaseHolder>? holder,
    Value<String>? token,
    Value<DateTime>? expiresAt,
  }) {
    return SyncLeasesCompanion(
      id: id ?? this.id,
      holder: holder ?? this.holder,
      token: token ?? this.token,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (holder.present) {
      map['holder'] = Variable<String>(
        $SyncLeasesTable.$converterholder.toSql(holder.value),
      );
    }
    if (token.present) {
      map['token'] = Variable<String>(token.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(
        $SyncLeasesTable.$converterexpiresAt.toSql(expiresAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncLeasesCompanion(')
          ..write('id: $id, ')
          ..write('holder: $holder, ')
          ..write('token: $token, ')
          ..write('expiresAt: $expiresAt')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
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
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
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
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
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

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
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
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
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

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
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
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UndoLogTable extends UndoLog
    with TableInfo<$UndoLogTable, UndoLogEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UndoLogTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _targetTableMeta = const VerificationMeta(
    'targetTable',
  );
  @override
  late final GeneratedColumn<String> targetTable = GeneratedColumn<String>(
    'table_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<UndoAction, String> action =
      GeneratedColumn<String>(
        'action',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<UndoAction>($UndoLogTable.$converteraction);
  static const VerificationMeta _rowIdMeta = const VerificationMeta('rowId');
  @override
  late final GeneratedColumn<int> rowId = GeneratedColumn<int>(
    'row_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _beforeJsonMeta = const VerificationMeta(
    'beforeJson',
  );
  @override
  late final GeneratedColumn<String> beforeJson = GeneratedColumn<String>(
    'before_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> createdAt =
      GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($UndoLogTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    targetTable,
    action,
    rowId,
    beforeJson,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'undo_log';
  @override
  VerificationContext validateIntegrity(
    Insertable<UndoLogEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('table_name')) {
      context.handle(
        _targetTableMeta,
        targetTable.isAcceptableOrUnknown(
          data['table_name']!,
          _targetTableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetTableMeta);
    }
    if (data.containsKey('row_id')) {
      context.handle(
        _rowIdMeta,
        rowId.isAcceptableOrUnknown(data['row_id']!, _rowIdMeta),
      );
    }
    if (data.containsKey('before_json')) {
      context.handle(
        _beforeJsonMeta,
        beforeJson.isAcceptableOrUnknown(data['before_json']!, _beforeJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UndoLogEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UndoLogEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      targetTable: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}table_name'],
      )!,
      action: $UndoLogTable.$converteraction.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}action'],
        )!,
      ),
      rowId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_id'],
      ),
      beforeJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}before_json'],
      ),
      createdAt: $UndoLogTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  $UndoLogTable createAlias(String alias) {
    return $UndoLogTable(attachedDatabase, alias);
  }

  static TypeConverter<UndoAction, String> $converteraction =
      const EnumConverter(UndoAction.values);
  static TypeConverter<DateTime, DateTime> $convertercreatedAt =
      const KstDateTimeConverter();
  @override
  bool get withoutRowId => true;
}

class UndoLogCompanion extends UpdateCompanion<UndoLogEntry> {
  final Value<int> id;
  final Value<String> targetTable;
  final Value<UndoAction> action;
  final Value<int?> rowId;
  final Value<String?> beforeJson;
  final Value<DateTime> createdAt;
  const UndoLogCompanion({
    this.id = const Value.absent(),
    this.targetTable = const Value.absent(),
    this.action = const Value.absent(),
    this.rowId = const Value.absent(),
    this.beforeJson = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  UndoLogCompanion.insert({
    this.id = const Value.absent(),
    required String targetTable,
    required UndoAction action,
    this.rowId = const Value.absent(),
    this.beforeJson = const Value.absent(),
    required DateTime createdAt,
  }) : targetTable = Value(targetTable),
       action = Value(action),
       createdAt = Value(createdAt);
  static Insertable<UndoLogEntry> custom({
    Expression<int>? id,
    Expression<String>? targetTable,
    Expression<String>? action,
    Expression<int>? rowId,
    Expression<String>? beforeJson,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (targetTable != null) 'table_name': targetTable,
      if (action != null) 'action': action,
      if (rowId != null) 'row_id': rowId,
      if (beforeJson != null) 'before_json': beforeJson,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  UndoLogCompanion copyWith({
    Value<int>? id,
    Value<String>? targetTable,
    Value<UndoAction>? action,
    Value<int?>? rowId,
    Value<String?>? beforeJson,
    Value<DateTime>? createdAt,
  }) {
    return UndoLogCompanion(
      id: id ?? this.id,
      targetTable: targetTable ?? this.targetTable,
      action: action ?? this.action,
      rowId: rowId ?? this.rowId,
      beforeJson: beforeJson ?? this.beforeJson,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (targetTable.present) {
      map['table_name'] = Variable<String>(targetTable.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(
        $UndoLogTable.$converteraction.toSql(action.value),
      );
    }
    if (rowId.present) {
      map['row_id'] = Variable<int>(rowId.value);
    }
    if (beforeJson.present) {
      map['before_json'] = Variable<String>(beforeJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(
        $UndoLogTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UndoLogCompanion(')
          ..write('id: $id, ')
          ..write('targetTable: $targetTable, ')
          ..write('action: $action, ')
          ..write('rowId: $rowId, ')
          ..write('beforeJson: $beforeJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $TaskLevelDefaultsTable extends TaskLevelDefaults
    with TableInfo<$TaskLevelDefaultsTable, TaskLevelDefault> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TaskLevelDefaultsTable(this.attachedDatabase, [this._alias]);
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
      'REFERENCES courses (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<TaskKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TaskKind>($TaskLevelDefaultsTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<TaskLevel?, String> importance =
      GeneratedColumn<String>(
        'importance',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<TaskLevel?>(
        $TaskLevelDefaultsTable.$converterimportancen,
      );
  @override
  late final GeneratedColumnWithTypeConverter<TaskLevel?, String> difficulty =
      GeneratedColumn<String>(
        'difficulty',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<TaskLevel?>(
        $TaskLevelDefaultsTable.$converterdifficultyn,
      );
  static const VerificationMeta _sinceTaskIdMeta = const VerificationMeta(
    'sinceTaskId',
  );
  @override
  late final GeneratedColumn<int> sinceTaskId = GeneratedColumn<int>(
    'since_task_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> updatedAt =
      GeneratedColumn<DateTime>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TaskLevelDefaultsTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    courseId,
    kind,
    importance,
    difficulty,
    sinceTaskId,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'task_level_defaults';
  @override
  VerificationContext validateIntegrity(
    Insertable<TaskLevelDefault> instance, {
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
    if (data.containsKey('since_task_id')) {
      context.handle(
        _sinceTaskIdMeta,
        sinceTaskId.isAcceptableOrUnknown(
          data['since_task_id']!,
          _sinceTaskIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sinceTaskIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {courseId, kind},
  ];
  @override
  TaskLevelDefault map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TaskLevelDefault(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      courseId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}course_id'],
      )!,
      kind: $TaskLevelDefaultsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      importance: $TaskLevelDefaultsTable.$converterimportancen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}importance'],
        ),
      ),
      difficulty: $TaskLevelDefaultsTable.$converterdifficultyn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}difficulty'],
        ),
      ),
      sinceTaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}since_task_id'],
      )!,
      updatedAt: $TaskLevelDefaultsTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
    );
  }

  @override
  $TaskLevelDefaultsTable createAlias(String alias) {
    return $TaskLevelDefaultsTable(attachedDatabase, alias);
  }

  static TypeConverter<TaskKind, String> $converterkind = const EnumConverter(
    TaskKind.values,
    fallback: TaskKind.material,
  );
  static TypeConverter<TaskLevel, String> $converterimportance =
      const EnumConverter(TaskLevel.values, fallback: TaskLevel.normal);
  static TypeConverter<TaskLevel?, String?> $converterimportancen =
      NullAwareTypeConverter.wrap($converterimportance);
  static TypeConverter<TaskLevel, String> $converterdifficulty =
      const EnumConverter(TaskLevel.values, fallback: TaskLevel.normal);
  static TypeConverter<TaskLevel?, String?> $converterdifficultyn =
      NullAwareTypeConverter.wrap($converterdifficulty);
  static TypeConverter<DateTime, DateTime> $converterupdatedAt =
      const KstDateTimeConverter();
}

class TaskLevelDefaultsCompanion extends UpdateCompanion<TaskLevelDefault> {
  final Value<int> id;
  final Value<int> courseId;
  final Value<TaskKind> kind;
  final Value<TaskLevel?> importance;
  final Value<TaskLevel?> difficulty;
  final Value<int> sinceTaskId;
  final Value<DateTime> updatedAt;
  const TaskLevelDefaultsCompanion({
    this.id = const Value.absent(),
    this.courseId = const Value.absent(),
    this.kind = const Value.absent(),
    this.importance = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.sinceTaskId = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  TaskLevelDefaultsCompanion.insert({
    this.id = const Value.absent(),
    required int courseId,
    required TaskKind kind,
    this.importance = const Value.absent(),
    this.difficulty = const Value.absent(),
    required int sinceTaskId,
    required DateTime updatedAt,
  }) : courseId = Value(courseId),
       kind = Value(kind),
       sinceTaskId = Value(sinceTaskId),
       updatedAt = Value(updatedAt);
  static Insertable<TaskLevelDefault> custom({
    Expression<int>? id,
    Expression<int>? courseId,
    Expression<String>? kind,
    Expression<String>? importance,
    Expression<String>? difficulty,
    Expression<int>? sinceTaskId,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (courseId != null) 'course_id': courseId,
      if (kind != null) 'kind': kind,
      if (importance != null) 'importance': importance,
      if (difficulty != null) 'difficulty': difficulty,
      if (sinceTaskId != null) 'since_task_id': sinceTaskId,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  TaskLevelDefaultsCompanion copyWith({
    Value<int>? id,
    Value<int>? courseId,
    Value<TaskKind>? kind,
    Value<TaskLevel?>? importance,
    Value<TaskLevel?>? difficulty,
    Value<int>? sinceTaskId,
    Value<DateTime>? updatedAt,
  }) {
    return TaskLevelDefaultsCompanion(
      id: id ?? this.id,
      courseId: courseId ?? this.courseId,
      kind: kind ?? this.kind,
      importance: importance ?? this.importance,
      difficulty: difficulty ?? this.difficulty,
      sinceTaskId: sinceTaskId ?? this.sinceTaskId,
      updatedAt: updatedAt ?? this.updatedAt,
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
      map['kind'] = Variable<String>(
        $TaskLevelDefaultsTable.$converterkind.toSql(kind.value),
      );
    }
    if (importance.present) {
      map['importance'] = Variable<String>(
        $TaskLevelDefaultsTable.$converterimportancen.toSql(importance.value),
      );
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<String>(
        $TaskLevelDefaultsTable.$converterdifficultyn.toSql(difficulty.value),
      );
    }
    if (sinceTaskId.present) {
      map['since_task_id'] = Variable<int>(sinceTaskId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(
        $TaskLevelDefaultsTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TaskLevelDefaultsCompanion(')
          ..write('id: $id, ')
          ..write('courseId: $courseId, ')
          ..write('kind: $kind, ')
          ..write('importance: $importance, ')
          ..write('difficulty: $difficulty, ')
          ..write('sinceTaskId: $sinceTaskId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $WeekPinsTable extends WeekPins with TableInfo<$WeekPinsTable, WeekPin> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WeekPinsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _weekStartMeta = const VerificationMeta(
    'weekStart',
  );
  @override
  late final GeneratedColumn<String> weekStart = GeneratedColumn<String>(
    'week_start',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<int> taskId = GeneratedColumn<int>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _includeMeta = const VerificationMeta(
    'include',
  );
  @override
  late final GeneratedColumn<bool> include = GeneratedColumn<bool>(
    'include',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("include" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> createdAt =
      GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($WeekPinsTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    weekStart,
    taskId,
    include,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'week_pins';
  @override
  VerificationContext validateIntegrity(
    Insertable<WeekPin> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('week_start')) {
      context.handle(
        _weekStartMeta,
        weekStart.isAcceptableOrUnknown(data['week_start']!, _weekStartMeta),
      );
    } else if (isInserting) {
      context.missing(_weekStartMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('include')) {
      context.handle(
        _includeMeta,
        include.isAcceptableOrUnknown(data['include']!, _includeMeta),
      );
    } else if (isInserting) {
      context.missing(_includeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {weekStart, taskId},
  ];
  @override
  WeekPin map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WeekPin(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      weekStart: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}week_start'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}task_id'],
      )!,
      include: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}include'],
      )!,
      createdAt: $WeekPinsTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  $WeekPinsTable createAlias(String alias) {
    return $WeekPinsTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, DateTime> $convertercreatedAt =
      const KstDateTimeConverter();
}

class WeekPinsCompanion extends UpdateCompanion<WeekPin> {
  final Value<int> id;
  final Value<String> weekStart;
  final Value<int> taskId;
  final Value<bool> include;
  final Value<DateTime> createdAt;
  const WeekPinsCompanion({
    this.id = const Value.absent(),
    this.weekStart = const Value.absent(),
    this.taskId = const Value.absent(),
    this.include = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  WeekPinsCompanion.insert({
    this.id = const Value.absent(),
    required String weekStart,
    required int taskId,
    required bool include,
    required DateTime createdAt,
  }) : weekStart = Value(weekStart),
       taskId = Value(taskId),
       include = Value(include),
       createdAt = Value(createdAt);
  static Insertable<WeekPin> custom({
    Expression<int>? id,
    Expression<String>? weekStart,
    Expression<int>? taskId,
    Expression<bool>? include,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (weekStart != null) 'week_start': weekStart,
      if (taskId != null) 'task_id': taskId,
      if (include != null) 'include': include,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  WeekPinsCompanion copyWith({
    Value<int>? id,
    Value<String>? weekStart,
    Value<int>? taskId,
    Value<bool>? include,
    Value<DateTime>? createdAt,
  }) {
    return WeekPinsCompanion(
      id: id ?? this.id,
      weekStart: weekStart ?? this.weekStart,
      taskId: taskId ?? this.taskId,
      include: include ?? this.include,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (weekStart.present) {
      map['week_start'] = Variable<String>(weekStart.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<int>(taskId.value);
    }
    if (include.present) {
      map['include'] = Variable<bool>(include.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(
        $WeekPinsTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WeekPinsCompanion(')
          ..write('id: $id, ')
          ..write('weekStart: $weekStart, ')
          ..write('taskId: $taskId, ')
          ..write('include: $include, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $HomeNoticesTable extends HomeNotices
    with TableInfo<$HomeNoticesTable, HomeNotice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HomeNoticesTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<HomeNoticeKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<HomeNoticeKind>($HomeNoticesTable.$converterkind);
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<int> taskId = GeneratedColumn<int>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _blockIdMeta = const VerificationMeta(
    'blockId',
  );
  @override
  late final GeneratedColumn<int> blockId = GeneratedColumn<int>(
    'block_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> startAt =
      GeneratedColumn<DateTime>(
        'start_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($HomeNoticesTable.$converterstartAtn);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> endAt =
      GeneratedColumn<DateTime>(
        'end_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($HomeNoticesTable.$converterendAtn);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> createdAt =
      GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($HomeNoticesTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, DateTime> resolvedAt =
      GeneratedColumn<DateTime>(
        'resolved_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($HomeNoticesTable.$converterresolvedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    key,
    kind,
    taskId,
    blockId,
    startAt,
    endAt,
    title,
    createdAt,
    resolvedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'home_notices';
  @override
  VerificationContext validateIntegrity(
    Insertable<HomeNotice> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('block_id')) {
      context.handle(
        _blockIdMeta,
        blockId.isAcceptableOrUnknown(data['block_id']!, _blockIdMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HomeNotice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HomeNotice(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      kind: $HomeNoticesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}task_id'],
      )!,
      blockId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}block_id'],
      ),
      startAt: $HomeNoticesTable.$converterstartAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}start_at'],
        ),
      ),
      endAt: $HomeNoticesTable.$converterendAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}end_at'],
        ),
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      createdAt: $HomeNoticesTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      resolvedAt: $HomeNoticesTable.$converterresolvedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}resolved_at'],
        ),
      ),
    );
  }

  @override
  $HomeNoticesTable createAlias(String alias) {
    return $HomeNoticesTable(attachedDatabase, alias);
  }

  static TypeConverter<HomeNoticeKind, String> $converterkind =
      const EnumConverter(
        HomeNoticeKind.values,
        fallback: HomeNoticeKind.unknown,
      );
  static TypeConverter<DateTime, DateTime> $converterstartAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converterstartAtn =
      NullAwareTypeConverter.wrap($converterstartAt);
  static TypeConverter<DateTime, DateTime> $converterendAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converterendAtn =
      NullAwareTypeConverter.wrap($converterendAt);
  static TypeConverter<DateTime, DateTime> $convertercreatedAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $converterresolvedAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime?, DateTime?> $converterresolvedAtn =
      NullAwareTypeConverter.wrap($converterresolvedAt);
}

class HomeNoticesCompanion extends UpdateCompanion<HomeNotice> {
  final Value<int> id;
  final Value<String> key;
  final Value<HomeNoticeKind> kind;
  final Value<int> taskId;
  final Value<int?> blockId;
  final Value<DateTime?> startAt;
  final Value<DateTime?> endAt;
  final Value<String?> title;
  final Value<DateTime> createdAt;
  final Value<DateTime?> resolvedAt;
  const HomeNoticesCompanion({
    this.id = const Value.absent(),
    this.key = const Value.absent(),
    this.kind = const Value.absent(),
    this.taskId = const Value.absent(),
    this.blockId = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.title = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.resolvedAt = const Value.absent(),
  });
  HomeNoticesCompanion.insert({
    this.id = const Value.absent(),
    required String key,
    required HomeNoticeKind kind,
    required int taskId,
    this.blockId = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.title = const Value.absent(),
    required DateTime createdAt,
    this.resolvedAt = const Value.absent(),
  }) : key = Value(key),
       kind = Value(kind),
       taskId = Value(taskId),
       createdAt = Value(createdAt);
  static Insertable<HomeNotice> custom({
    Expression<int>? id,
    Expression<String>? key,
    Expression<String>? kind,
    Expression<int>? taskId,
    Expression<int>? blockId,
    Expression<DateTime>? startAt,
    Expression<DateTime>? endAt,
    Expression<String>? title,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? resolvedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (key != null) 'key': key,
      if (kind != null) 'kind': kind,
      if (taskId != null) 'task_id': taskId,
      if (blockId != null) 'block_id': blockId,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (title != null) 'title': title,
      if (createdAt != null) 'created_at': createdAt,
      if (resolvedAt != null) 'resolved_at': resolvedAt,
    });
  }

  HomeNoticesCompanion copyWith({
    Value<int>? id,
    Value<String>? key,
    Value<HomeNoticeKind>? kind,
    Value<int>? taskId,
    Value<int?>? blockId,
    Value<DateTime?>? startAt,
    Value<DateTime?>? endAt,
    Value<String?>? title,
    Value<DateTime>? createdAt,
    Value<DateTime?>? resolvedAt,
  }) {
    return HomeNoticesCompanion(
      id: id ?? this.id,
      key: key ?? this.key,
      kind: kind ?? this.kind,
      taskId: taskId ?? this.taskId,
      blockId: blockId ?? this.blockId,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $HomeNoticesTable.$converterkind.toSql(kind.value),
      );
    }
    if (taskId.present) {
      map['task_id'] = Variable<int>(taskId.value);
    }
    if (blockId.present) {
      map['block_id'] = Variable<int>(blockId.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<DateTime>(
        $HomeNoticesTable.$converterstartAtn.toSql(startAt.value),
      );
    }
    if (endAt.present) {
      map['end_at'] = Variable<DateTime>(
        $HomeNoticesTable.$converterendAtn.toSql(endAt.value),
      );
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(
        $HomeNoticesTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (resolvedAt.present) {
      map['resolved_at'] = Variable<DateTime>(
        $HomeNoticesTable.$converterresolvedAtn.toSql(resolvedAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HomeNoticesCompanion(')
          ..write('id: $id, ')
          ..write('key: $key, ')
          ..write('kind: $kind, ')
          ..write('taskId: $taskId, ')
          ..write('blockId: $blockId, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('resolvedAt: $resolvedAt')
          ..write(')'))
        .toString();
  }
}

class $RestMarksTable extends RestMarks
    with TableInfo<$RestMarksTable, RestMark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RestMarksTable(this.attachedDatabase, [this._alias]);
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
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> startAt =
      GeneratedColumn<DateTime>(
        'start_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RestMarksTable.$converterstartAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> endAt =
      GeneratedColumn<DateTime>(
        'end_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RestMarksTable.$converterendAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, DateTime> createdAt =
      GeneratedColumn<DateTime>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RestMarksTable.$convertercreatedAt);
  @override
  List<GeneratedColumn> get $columns => [id, startAt, endAt, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rest_marks';
  @override
  VerificationContext validateIntegrity(
    Insertable<RestMark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RestMark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RestMark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      startAt: $RestMarksTable.$converterstartAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}start_at'],
        )!,
      ),
      endAt: $RestMarksTable.$converterendAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}end_at'],
        )!,
      ),
      createdAt: $RestMarksTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime,
          data['${effectivePrefix}created_at'],
        )!,
      ),
    );
  }

  @override
  $RestMarksTable createAlias(String alias) {
    return $RestMarksTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, DateTime> $converterstartAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $converterendAt =
      const KstDateTimeConverter();
  static TypeConverter<DateTime, DateTime> $convertercreatedAt =
      const KstDateTimeConverter();
}

class RestMarksCompanion extends UpdateCompanion<RestMark> {
  final Value<int> id;
  final Value<DateTime> startAt;
  final Value<DateTime> endAt;
  final Value<DateTime> createdAt;
  const RestMarksCompanion({
    this.id = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  RestMarksCompanion.insert({
    this.id = const Value.absent(),
    required DateTime startAt,
    required DateTime endAt,
    required DateTime createdAt,
  }) : startAt = Value(startAt),
       endAt = Value(endAt),
       createdAt = Value(createdAt);
  static Insertable<RestMark> custom({
    Expression<int>? id,
    Expression<DateTime>? startAt,
    Expression<DateTime>? endAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  RestMarksCompanion copyWith({
    Value<int>? id,
    Value<DateTime>? startAt,
    Value<DateTime>? endAt,
    Value<DateTime>? createdAt,
  }) {
    return RestMarksCompanion(
      id: id ?? this.id,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<DateTime>(
        $RestMarksTable.$converterstartAt.toSql(startAt.value),
      );
    }
    if (endAt.present) {
      map['end_at'] = Variable<DateTime>(
        $RestMarksTable.$converterendAt.toSql(endAt.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(
        $RestMarksTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RestMarksCompanion(')
          ..write('id: $id, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CoursesTable courses = $CoursesTable(this);
  late final $ClassSlotsTable classSlots = $ClassSlotsTable(this);
  late final $ClassExceptionsTable classExceptions = $ClassExceptionsTable(
    this,
  );
  late final $FixedBlocksTable fixedBlocks = $FixedBlocksTable(this);
  late final $EventsTable events = $EventsTable(this);
  late final $LmsItemsTable lmsItems = $LmsItemsTable(this);
  late final $TasksTable tasks = $TasksTable(this);
  late final $PlanBlocksTable planBlocks = $PlanBlocksTable(this);
  late final $RulesTable rules = $RulesTable(this);
  late final $LmsItemChangesTable lmsItemChanges = $LmsItemChangesTable(this);
  late final $BriefingsTable briefings = $BriefingsTable(this);
  late final $SyncRunsTable syncRuns = $SyncRunsTable(this);
  late final $SyncLeasesTable syncLeases = $SyncLeasesTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $UndoLogTable undoLog = $UndoLogTable(this);
  late final $TaskLevelDefaultsTable taskLevelDefaults =
      $TaskLevelDefaultsTable(this);
  late final $WeekPinsTable weekPins = $WeekPinsTable(this);
  late final $HomeNoticesTable homeNotices = $HomeNoticesTable(this);
  late final $RestMarksTable restMarks = $RestMarksTable(this);
  late final Index classExceptionsSlotDate = Index(
    'class_exceptions_slot_date',
    'CREATE INDEX IF NOT EXISTS class_exceptions_slot_date ON class_exceptions (class_slot_id, date)',
  );
  late final Index planBlocksTaskId = Index(
    'plan_blocks_task_id',
    'CREATE INDEX IF NOT EXISTS plan_blocks_task_id ON plan_blocks (task_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    courses,
    classSlots,
    classExceptions,
    fixedBlocks,
    events,
    lmsItems,
    tasks,
    planBlocks,
    rules,
    lmsItemChanges,
    briefings,
    syncRuns,
    syncLeases,
    settings,
    undoLog,
    taskLevelDefaults,
    weekPins,
    homeNotices,
    restMarks,
    classExceptionsSlotDate,
    planBlocksTaskId,
  ];
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$CoursesTableCreateCompanionBuilder = CoursesCompanion Function({
  Value<int> id,
  Value<String?> remoteId,
  Value<String?> semester,
  required String name,
  Value<int?> color,
  Value<DateTime?> lastSeenAt,
  Value<TaskLevel?> importance,
});
typedef $$CoursesTableUpdateCompanionBuilder = CoursesCompanion Function({
  Value<int> id,
  Value<String?> remoteId,
  Value<String?> semester,
  Value<String> name,
  Value<int?> color,
  Value<DateTime?> lastSeenAt,
  Value<TaskLevel?> importance,
});

final class $$CoursesTableReferences
    extends BaseReferences<_$AppDatabase, $CoursesTable, Course> {
  $$CoursesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ClassSlotsTable, List<ClassSlot>>
  _classSlotsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.classSlots,
    aliasName: 'courses__id__class_slots__course_id',
  );

  $$ClassSlotsTableProcessedTableManager get classSlotsRefs {
    final manager = $$ClassSlotsTableTableManager(
      $_db,
      $_db.classSlots,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_classSlotsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LmsItemsTable, List<LmsItem>> _lmsItemsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.lmsItems,
    aliasName: 'courses__id__lms_items__course_id',
  );

  $$LmsItemsTableProcessedTableManager get lmsItemsRefs {
    final manager = $$LmsItemsTableTableManager(
      $_db,
      $_db.lmsItems,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_lmsItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TasksTable, List<Task>> _tasksRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tasks,
    aliasName: 'courses__id__tasks__course_id',
  );

  $$TasksTableProcessedTableManager get tasksRefs {
    final manager = $$TasksTableTableManager(
      $_db,
      $_db.tasks,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_tasksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TaskLevelDefaultsTable, List<TaskLevelDefault>>
  _taskLevelDefaultsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.taskLevelDefaults,
        aliasName: 'courses__id__task_level_defaults__course_id',
      );

  $$TaskLevelDefaultsTableProcessedTableManager get taskLevelDefaultsRefs {
    final manager = $$TaskLevelDefaultsTableTableManager(
      $_db,
      $_db.taskLevelDefaults,
    ).filter((f) => f.courseId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _taskLevelDefaultsRefsTable($_db),
    );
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

  ColumnFilters<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get semester => $composableBuilder(
    column: $table.semester,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime>
  get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskLevel?, TaskLevel, String>
  get importance => $composableBuilder(
    column: $table.importance,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  Expression<bool> classSlotsRefs(
    Expression<bool> Function($$ClassSlotsTableFilterComposer f) f,
  ) {
    final $$ClassSlotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.classSlots,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassSlotsTableFilterComposer(
            $db: $db,
            $table: $db.classSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> lmsItemsRefs(
    Expression<bool> Function($$LmsItemsTableFilterComposer f) f,
  ) {
    final $$LmsItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lmsItems,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LmsItemsTableFilterComposer(
            $db: $db,
            $table: $db.lmsItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tasksRefs(
    Expression<bool> Function($$TasksTableFilterComposer f) f,
  ) {
    final $$TasksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableFilterComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> taskLevelDefaultsRefs(
    Expression<bool> Function($$TaskLevelDefaultsTableFilterComposer f) f,
  ) {
    final $$TaskLevelDefaultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.taskLevelDefaults,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TaskLevelDefaultsTableFilterComposer(
            $db: $db,
            $table: $db.taskLevelDefaults,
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

  ColumnOrderings<String> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get semester => $composableBuilder(
    column: $table.semester,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get importance => $composableBuilder(
    column: $table.importance,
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

  GeneratedColumn<String> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get semester =>
      $composableBuilder(column: $table.semester, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get lastSeenAt =>
      $composableBuilder(
        column: $table.lastSeenAt,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<TaskLevel?, String> get importance =>
      $composableBuilder(
        column: $table.importance,
        builder: (column) => column,
      );

  Expression<T> classSlotsRefs<T extends Object>(
    Expression<T> Function($$ClassSlotsTableAnnotationComposer a) f,
  ) {
    final $$ClassSlotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.classSlots,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassSlotsTableAnnotationComposer(
            $db: $db,
            $table: $db.classSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> lmsItemsRefs<T extends Object>(
    Expression<T> Function($$LmsItemsTableAnnotationComposer a) f,
  ) {
    final $$LmsItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.lmsItems,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LmsItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.lmsItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tasksRefs<T extends Object>(
    Expression<T> Function($$TasksTableAnnotationComposer a) f,
  ) {
    final $$TasksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.courseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableAnnotationComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> taskLevelDefaultsRefs<T extends Object>(
    Expression<T> Function($$TaskLevelDefaultsTableAnnotationComposer a) f,
  ) {
    final $$TaskLevelDefaultsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.taskLevelDefaults,
          getReferencedColumn: (t) => t.courseId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$TaskLevelDefaultsTableAnnotationComposer(
                $db: $db,
                $table: $db.taskLevelDefaults,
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
            bool classSlotsRefs,
            bool lmsItemsRefs,
            bool tasksRefs,
            bool taskLevelDefaultsRefs,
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
                Value<String?> remoteId = const Value.absent(),
                Value<String?> semester = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int?> color = const Value.absent(),
                Value<DateTime?> lastSeenAt = const Value.absent(),
                Value<TaskLevel?> importance = const Value.absent(),
              }) => CoursesCompanion(
                id: id,
                remoteId: remoteId,
                semester: semester,
                name: name,
                color: color,
                lastSeenAt: lastSeenAt,
                importance: importance,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> remoteId = const Value.absent(),
                Value<String?> semester = const Value.absent(),
                required String name,
                Value<int?> color = const Value.absent(),
                Value<DateTime?> lastSeenAt = const Value.absent(),
                Value<TaskLevel?> importance = const Value.absent(),
              }) => CoursesCompanion.insert(
                id: id,
                remoteId: remoteId,
                semester: semester,
                name: name,
                color: color,
                lastSeenAt: lastSeenAt,
                importance: importance,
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
                classSlotsRefs = false,
                lmsItemsRefs = false,
                tasksRefs = false,
                taskLevelDefaultsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (classSlotsRefs) db.classSlots,
                    if (lmsItemsRefs) db.lmsItems,
                    if (tasksRefs) db.tasks,
                    if (taskLevelDefaultsRefs) db.taskLevelDefaults,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (classSlotsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          ClassSlot,
                          $ClassSlotsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._classSlotsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).classSlotsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (lmsItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          LmsItem,
                          $LmsItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._lmsItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).lmsItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (tasksRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          Task,
                          $TasksTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._tasksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(db, table, p0).tasksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'course_id',
                          typedResults: items,
                        ),
                      if (taskLevelDefaultsRefs)
                        await $_getPrefetchedDataByColumns<
                          Course,
                          $CoursesTable,
                          TaskLevelDefault,
                          $TaskLevelDefaultsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CoursesTableReferences
                              ._taskLevelDefaultsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CoursesTableReferences(
                                db,
                                table,
                                p0,
                              ).taskLevelDefaultsRefs,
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
        bool classSlotsRefs,
        bool lmsItemsRefs,
        bool tasksRefs,
        bool taskLevelDefaultsRefs,
      })
    >;
typedef $$ClassSlotsTableCreateCompanionBuilder = ClassSlotsCompanion Function({
  Value<int> id,
  required int courseId,
  required int weekday,
  required int startMin,
  required int endMin,
  Value<String?> place,
  required bool online,
  Value<String?> repeatRule,
  required SlotSource source,
  Value<int?> importedWeekday,
  Value<int?> importedStartMin,
  Value<int?> importedEndMin,
  Value<String?> importedPlace,
  Value<bool> placeEdited,
  Value<bool> onlineEdited,
  Value<bool> hidden,
  Value<bool> recorded,
});
typedef $$ClassSlotsTableUpdateCompanionBuilder = ClassSlotsCompanion Function({
  Value<int> id,
  Value<int> courseId,
  Value<int> weekday,
  Value<int> startMin,
  Value<int> endMin,
  Value<String?> place,
  Value<bool> online,
  Value<String?> repeatRule,
  Value<SlotSource> source,
  Value<int?> importedWeekday,
  Value<int?> importedStartMin,
  Value<int?> importedEndMin,
  Value<String?> importedPlace,
  Value<bool> placeEdited,
  Value<bool> onlineEdited,
  Value<bool> hidden,
  Value<bool> recorded,
});

final class $$ClassSlotsTableReferences
    extends BaseReferences<_$AppDatabase, $ClassSlotsTable, ClassSlot> {
  $$ClassSlotsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('class_slots__course_id__courses__id');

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

  static MultiTypedResultKey<$ClassExceptionsTable, List<ClassException>>
  _classExceptionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.classExceptions,
    aliasName: 'class_slots__id__class_exceptions__class_slot_id',
  );

  $$ClassExceptionsTableProcessedTableManager get classExceptionsRefs {
    final manager = $$ClassExceptionsTableTableManager(
      $_db,
      $_db.classExceptions,
    ).filter((f) => f.classSlotId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _classExceptionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ClassSlotsTableFilterComposer
    extends Composer<_$AppDatabase, $ClassSlotsTable> {
  $$ClassSlotsTableFilterComposer({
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

  ColumnFilters<int> get weekday => $composableBuilder(
    column: $table.weekday,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startMin => $composableBuilder(
    column: $table.startMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMin => $composableBuilder(
    column: $table.endMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get online => $composableBuilder(
    column: $table.online,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get repeatRule => $composableBuilder(
    column: $table.repeatRule,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SlotSource, SlotSource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get importedWeekday => $composableBuilder(
    column: $table.importedWeekday,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get importedStartMin => $composableBuilder(
    column: $table.importedStartMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get importedEndMin => $composableBuilder(
    column: $table.importedEndMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get importedPlace => $composableBuilder(
    column: $table.importedPlace,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get placeEdited => $composableBuilder(
    column: $table.placeEdited,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get onlineEdited => $composableBuilder(
    column: $table.onlineEdited,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get recorded => $composableBuilder(
    column: $table.recorded,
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

  Expression<bool> classExceptionsRefs(
    Expression<bool> Function($$ClassExceptionsTableFilterComposer f) f,
  ) {
    final $$ClassExceptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.classExceptions,
      getReferencedColumn: (t) => t.classSlotId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassExceptionsTableFilterComposer(
            $db: $db,
            $table: $db.classExceptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClassSlotsTableOrderingComposer
    extends Composer<_$AppDatabase, $ClassSlotsTable> {
  $$ClassSlotsTableOrderingComposer({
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

  ColumnOrderings<int> get weekday => $composableBuilder(
    column: $table.weekday,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMin => $composableBuilder(
    column: $table.startMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMin => $composableBuilder(
    column: $table.endMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get online => $composableBuilder(
    column: $table.online,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get repeatRule => $composableBuilder(
    column: $table.repeatRule,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get importedWeekday => $composableBuilder(
    column: $table.importedWeekday,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get importedStartMin => $composableBuilder(
    column: $table.importedStartMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get importedEndMin => $composableBuilder(
    column: $table.importedEndMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get importedPlace => $composableBuilder(
    column: $table.importedPlace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get placeEdited => $composableBuilder(
    column: $table.placeEdited,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get onlineEdited => $composableBuilder(
    column: $table.onlineEdited,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get recorded => $composableBuilder(
    column: $table.recorded,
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

class $$ClassSlotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClassSlotsTable> {
  $$ClassSlotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get weekday =>
      $composableBuilder(column: $table.weekday, builder: (column) => column);

  GeneratedColumn<int> get startMin =>
      $composableBuilder(column: $table.startMin, builder: (column) => column);

  GeneratedColumn<int> get endMin =>
      $composableBuilder(column: $table.endMin, builder: (column) => column);

  GeneratedColumn<String> get place =>
      $composableBuilder(column: $table.place, builder: (column) => column);

  GeneratedColumn<bool> get online =>
      $composableBuilder(column: $table.online, builder: (column) => column);

  GeneratedColumn<String> get repeatRule => $composableBuilder(
    column: $table.repeatRule,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SlotSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get importedWeekday => $composableBuilder(
    column: $table.importedWeekday,
    builder: (column) => column,
  );

  GeneratedColumn<int> get importedStartMin => $composableBuilder(
    column: $table.importedStartMin,
    builder: (column) => column,
  );

  GeneratedColumn<int> get importedEndMin => $composableBuilder(
    column: $table.importedEndMin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get importedPlace => $composableBuilder(
    column: $table.importedPlace,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get placeEdited => $composableBuilder(
    column: $table.placeEdited,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get onlineEdited => $composableBuilder(
    column: $table.onlineEdited,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<bool> get recorded =>
      $composableBuilder(column: $table.recorded, builder: (column) => column);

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

  Expression<T> classExceptionsRefs<T extends Object>(
    Expression<T> Function($$ClassExceptionsTableAnnotationComposer a) f,
  ) {
    final $$ClassExceptionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.classExceptions,
      getReferencedColumn: (t) => t.classSlotId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassExceptionsTableAnnotationComposer(
            $db: $db,
            $table: $db.classExceptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ClassSlotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClassSlotsTable,
          ClassSlot,
          $$ClassSlotsTableFilterComposer,
          $$ClassSlotsTableOrderingComposer,
          $$ClassSlotsTableAnnotationComposer,
          $$ClassSlotsTableCreateCompanionBuilder,
          $$ClassSlotsTableUpdateCompanionBuilder,
          (ClassSlot, $$ClassSlotsTableReferences),
          ClassSlot,
          PrefetchHooks Function({bool courseId, bool classExceptionsRefs})
        > {
  $$ClassSlotsTableTableManager(_$AppDatabase db, $ClassSlotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClassSlotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClassSlotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClassSlotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> courseId = const Value.absent(),
                Value<int> weekday = const Value.absent(),
                Value<int> startMin = const Value.absent(),
                Value<int> endMin = const Value.absent(),
                Value<String?> place = const Value.absent(),
                Value<bool> online = const Value.absent(),
                Value<String?> repeatRule = const Value.absent(),
                Value<SlotSource> source = const Value.absent(),
                Value<int?> importedWeekday = const Value.absent(),
                Value<int?> importedStartMin = const Value.absent(),
                Value<int?> importedEndMin = const Value.absent(),
                Value<String?> importedPlace = const Value.absent(),
                Value<bool> placeEdited = const Value.absent(),
                Value<bool> onlineEdited = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<bool> recorded = const Value.absent(),
              }) => ClassSlotsCompanion(
                id: id,
                courseId: courseId,
                weekday: weekday,
                startMin: startMin,
                endMin: endMin,
                place: place,
                online: online,
                repeatRule: repeatRule,
                source: source,
                importedWeekday: importedWeekday,
                importedStartMin: importedStartMin,
                importedEndMin: importedEndMin,
                importedPlace: importedPlace,
                placeEdited: placeEdited,
                onlineEdited: onlineEdited,
                hidden: hidden,
                recorded: recorded,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int courseId,
                required int weekday,
                required int startMin,
                required int endMin,
                Value<String?> place = const Value.absent(),
                required bool online,
                Value<String?> repeatRule = const Value.absent(),
                required SlotSource source,
                Value<int?> importedWeekday = const Value.absent(),
                Value<int?> importedStartMin = const Value.absent(),
                Value<int?> importedEndMin = const Value.absent(),
                Value<String?> importedPlace = const Value.absent(),
                Value<bool> placeEdited = const Value.absent(),
                Value<bool> onlineEdited = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<bool> recorded = const Value.absent(),
              }) => ClassSlotsCompanion.insert(
                id: id,
                courseId: courseId,
                weekday: weekday,
                startMin: startMin,
                endMin: endMin,
                place: place,
                online: online,
                repeatRule: repeatRule,
                source: source,
                importedWeekday: importedWeekday,
                importedStartMin: importedStartMin,
                importedEndMin: importedEndMin,
                importedPlace: importedPlace,
                placeEdited: placeEdited,
                onlineEdited: onlineEdited,
                hidden: hidden,
                recorded: recorded,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClassSlotsTable, ClassSlot>(table),
                  $$ClassSlotsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({courseId = false, classExceptionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (classExceptionsRefs) db.classExceptions,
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
                            referencedTable: $$ClassSlotsTableReferences
                                ._courseIdTable(db),
                            referencedColumn: $$ClassSlotsTableReferences
                                ._courseIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (classExceptionsRefs)
                        await $_getPrefetchedDataByColumns<
                          ClassSlot,
                          $ClassSlotsTable,
                          ClassException,
                          $ClassExceptionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ClassSlotsTableReferences
                              ._classExceptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ClassSlotsTableReferences(
                                db,
                                table,
                                p0,
                              ).classExceptionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'class_slot_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ClassSlotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClassSlotsTable,
      ClassSlot,
      $$ClassSlotsTableFilterComposer,
      $$ClassSlotsTableOrderingComposer,
      $$ClassSlotsTableAnnotationComposer,
      $$ClassSlotsTableCreateCompanionBuilder,
      $$ClassSlotsTableUpdateCompanionBuilder,
      (ClassSlot, $$ClassSlotsTableReferences),
      ClassSlot,
      PrefetchHooks Function({bool courseId, bool classExceptionsRefs})
    >;
typedef $$ClassExceptionsTableCreateCompanionBuilder =
    ClassExceptionsCompanion Function({
      Value<int> id,
      required String date,
      required int classSlotId,
      required ClassExceptionKind kind,
      Value<String?> place,
      required EntrySource source,
      Value<int?> startMin,
      Value<int?> endMin,
    });
typedef $$ClassExceptionsTableUpdateCompanionBuilder =
    ClassExceptionsCompanion Function({
      Value<int> id,
      Value<String> date,
      Value<int> classSlotId,
      Value<ClassExceptionKind> kind,
      Value<String?> place,
      Value<EntrySource> source,
      Value<int?> startMin,
      Value<int?> endMin,
    });

final class $$ClassExceptionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ClassExceptionsTable, ClassException> {
  $$ClassExceptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ClassSlotsTable _classSlotIdTable(_$AppDatabase db) => db.classSlots
      .createAlias('class_exceptions__class_slot_id__class_slots__id');

  $$ClassSlotsTableProcessedTableManager get classSlotId {
    final $_column = $_itemColumn<int>('class_slot_id')!;

    final manager = $$ClassSlotsTableTableManager(
      $_db,
      $_db.classSlots,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_classSlotIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ClassExceptionsTableFilterComposer
    extends Composer<_$AppDatabase, $ClassExceptionsTable> {
  $$ClassExceptionsTableFilterComposer({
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

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ClassExceptionKind, ClassExceptionKind, String>
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntrySource, EntrySource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get startMin => $composableBuilder(
    column: $table.startMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMin => $composableBuilder(
    column: $table.endMin,
    builder: (column) => ColumnFilters(column),
  );

  $$ClassSlotsTableFilterComposer get classSlotId {
    final $$ClassSlotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classSlotId,
      referencedTable: $db.classSlots,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassSlotsTableFilterComposer(
            $db: $db,
            $table: $db.classSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ClassExceptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ClassExceptionsTable> {
  $$ClassExceptionsTableOrderingComposer({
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

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMin => $composableBuilder(
    column: $table.startMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMin => $composableBuilder(
    column: $table.endMin,
    builder: (column) => ColumnOrderings(column),
  );

  $$ClassSlotsTableOrderingComposer get classSlotId {
    final $$ClassSlotsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classSlotId,
      referencedTable: $db.classSlots,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassSlotsTableOrderingComposer(
            $db: $db,
            $table: $db.classSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ClassExceptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ClassExceptionsTable> {
  $$ClassExceptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ClassExceptionKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get place =>
      $composableBuilder(column: $table.place, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntrySource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get startMin =>
      $composableBuilder(column: $table.startMin, builder: (column) => column);

  GeneratedColumn<int> get endMin =>
      $composableBuilder(column: $table.endMin, builder: (column) => column);

  $$ClassSlotsTableAnnotationComposer get classSlotId {
    final $$ClassSlotsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.classSlotId,
      referencedTable: $db.classSlots,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ClassSlotsTableAnnotationComposer(
            $db: $db,
            $table: $db.classSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ClassExceptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ClassExceptionsTable,
          ClassException,
          $$ClassExceptionsTableFilterComposer,
          $$ClassExceptionsTableOrderingComposer,
          $$ClassExceptionsTableAnnotationComposer,
          $$ClassExceptionsTableCreateCompanionBuilder,
          $$ClassExceptionsTableUpdateCompanionBuilder,
          (ClassException, $$ClassExceptionsTableReferences),
          ClassException,
          PrefetchHooks Function({bool classSlotId})
        > {
  $$ClassExceptionsTableTableManager(
    _$AppDatabase db,
    $ClassExceptionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ClassExceptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ClassExceptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ClassExceptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> date = const Value.absent(),
                Value<int> classSlotId = const Value.absent(),
                Value<ClassExceptionKind> kind = const Value.absent(),
                Value<String?> place = const Value.absent(),
                Value<EntrySource> source = const Value.absent(),
                Value<int?> startMin = const Value.absent(),
                Value<int?> endMin = const Value.absent(),
              }) => ClassExceptionsCompanion(
                id: id,
                date: date,
                classSlotId: classSlotId,
                kind: kind,
                place: place,
                source: source,
                startMin: startMin,
                endMin: endMin,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String date,
                required int classSlotId,
                required ClassExceptionKind kind,
                Value<String?> place = const Value.absent(),
                required EntrySource source,
                Value<int?> startMin = const Value.absent(),
                Value<int?> endMin = const Value.absent(),
              }) => ClassExceptionsCompanion.insert(
                id: id,
                date: date,
                classSlotId: classSlotId,
                kind: kind,
                place: place,
                source: source,
                startMin: startMin,
                endMin: endMin,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ClassExceptionsTable, ClassException>(table),
                  $$ClassExceptionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({classSlotId = false}) {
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
                    if (classSlotId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.classSlotId,
                        referencedTable: $$ClassExceptionsTableReferences
                            ._classSlotIdTable(db),
                        referencedColumn: $$ClassExceptionsTableReferences
                            ._classSlotIdTable(db)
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

typedef $$ClassExceptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ClassExceptionsTable,
      ClassException,
      $$ClassExceptionsTableFilterComposer,
      $$ClassExceptionsTableOrderingComposer,
      $$ClassExceptionsTableAnnotationComposer,
      $$ClassExceptionsTableCreateCompanionBuilder,
      $$ClassExceptionsTableUpdateCompanionBuilder,
      (ClassException, $$ClassExceptionsTableReferences),
      ClassException,
      PrefetchHooks Function({bool classSlotId})
    >;
typedef $$FixedBlocksTableCreateCompanionBuilder =
    FixedBlocksCompanion Function({
      Value<int> id,
      required String name,
      required List<int> weekdays,
      required int startMin,
      required int endMin,
      required int bufferMin,
      required FixedBlockKind kind,
      Value<String?> prep,
      required EntrySource source,
      Value<String?> place,
    });
typedef $$FixedBlocksTableUpdateCompanionBuilder =
    FixedBlocksCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<List<int>> weekdays,
      Value<int> startMin,
      Value<int> endMin,
      Value<int> bufferMin,
      Value<FixedBlockKind> kind,
      Value<String?> prep,
      Value<EntrySource> source,
      Value<String?> place,
    });

class $$FixedBlocksTableFilterComposer
    extends Composer<_$AppDatabase, $FixedBlocksTable> {
  $$FixedBlocksTableFilterComposer({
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

  ColumnWithTypeConverterFilters<List<int>, List<int>, String> get weekdays =>
      $composableBuilder(
        column: $table.weekdays,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get startMin => $composableBuilder(
    column: $table.startMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endMin => $composableBuilder(
    column: $table.endMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bufferMin => $composableBuilder(
    column: $table.bufferMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FixedBlockKind, FixedBlockKind, String>
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get prep => $composableBuilder(
    column: $table.prep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntrySource, EntrySource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FixedBlocksTableOrderingComposer
    extends Composer<_$AppDatabase, $FixedBlocksTable> {
  $$FixedBlocksTableOrderingComposer({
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

  ColumnOrderings<String> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startMin => $composableBuilder(
    column: $table.startMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endMin => $composableBuilder(
    column: $table.endMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bufferMin => $composableBuilder(
    column: $table.bufferMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prep => $composableBuilder(
    column: $table.prep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FixedBlocksTableAnnotationComposer
    extends Composer<_$AppDatabase, $FixedBlocksTable> {
  $$FixedBlocksTableAnnotationComposer({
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

  GeneratedColumnWithTypeConverter<List<int>, String> get weekdays =>
      $composableBuilder(column: $table.weekdays, builder: (column) => column);

  GeneratedColumn<int> get startMin =>
      $composableBuilder(column: $table.startMin, builder: (column) => column);

  GeneratedColumn<int> get endMin =>
      $composableBuilder(column: $table.endMin, builder: (column) => column);

  GeneratedColumn<int> get bufferMin =>
      $composableBuilder(column: $table.bufferMin, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FixedBlockKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get prep =>
      $composableBuilder(column: $table.prep, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntrySource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get place =>
      $composableBuilder(column: $table.place, builder: (column) => column);
}

class $$FixedBlocksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FixedBlocksTable,
          FixedBlock,
          $$FixedBlocksTableFilterComposer,
          $$FixedBlocksTableOrderingComposer,
          $$FixedBlocksTableAnnotationComposer,
          $$FixedBlocksTableCreateCompanionBuilder,
          $$FixedBlocksTableUpdateCompanionBuilder,
          (
            FixedBlock,
            BaseReferences<_$AppDatabase, $FixedBlocksTable, FixedBlock>,
          ),
          FixedBlock,
          PrefetchHooks Function()
        > {
  $$FixedBlocksTableTableManager(_$AppDatabase db, $FixedBlocksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FixedBlocksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FixedBlocksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FixedBlocksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<List<int>> weekdays = const Value.absent(),
                Value<int> startMin = const Value.absent(),
                Value<int> endMin = const Value.absent(),
                Value<int> bufferMin = const Value.absent(),
                Value<FixedBlockKind> kind = const Value.absent(),
                Value<String?> prep = const Value.absent(),
                Value<EntrySource> source = const Value.absent(),
                Value<String?> place = const Value.absent(),
              }) => FixedBlocksCompanion(
                id: id,
                name: name,
                weekdays: weekdays,
                startMin: startMin,
                endMin: endMin,
                bufferMin: bufferMin,
                kind: kind,
                prep: prep,
                source: source,
                place: place,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required List<int> weekdays,
                required int startMin,
                required int endMin,
                required int bufferMin,
                required FixedBlockKind kind,
                Value<String?> prep = const Value.absent(),
                required EntrySource source,
                Value<String?> place = const Value.absent(),
              }) => FixedBlocksCompanion.insert(
                id: id,
                name: name,
                weekdays: weekdays,
                startMin: startMin,
                endMin: endMin,
                bufferMin: bufferMin,
                kind: kind,
                prep: prep,
                source: source,
                place: place,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FixedBlocksTable, FixedBlock>(table),
                  BaseReferences<_$AppDatabase, $FixedBlocksTable, FixedBlock>(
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

typedef $$FixedBlocksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FixedBlocksTable,
      FixedBlock,
      $$FixedBlocksTableFilterComposer,
      $$FixedBlocksTableOrderingComposer,
      $$FixedBlocksTableAnnotationComposer,
      $$FixedBlocksTableCreateCompanionBuilder,
      $$FixedBlocksTableUpdateCompanionBuilder,
      (
        FixedBlock,
        BaseReferences<_$AppDatabase, $FixedBlocksTable, FixedBlock>,
      ),
      FixedBlock,
      PrefetchHooks Function()
    >;
typedef $$EventsTableCreateCompanionBuilder = EventsCompanion Function({
  Value<int> id,
  required String title,
  required DateTime startAt,
  required DateTime endAt,
  required bool allDay,
  Value<String?> place,
  Value<String?> prep,
  Value<int?> reminderMinutes,
  required EventSource source,
  Value<bool?> leisure,
});
typedef $$EventsTableUpdateCompanionBuilder = EventsCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<DateTime> startAt,
  Value<DateTime> endAt,
  Value<bool> allDay,
  Value<String?> place,
  Value<String?> prep,
  Value<int?> reminderMinutes,
  Value<EventSource> source,
  Value<bool?> leisure,
});

class $$EventsTableFilterComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get startAt =>
      $composableBuilder(
        column: $table.startAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get endAt =>
      $composableBuilder(
        column: $table.endAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get allDay => $composableBuilder(
    column: $table.allDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prep => $composableBuilder(
    column: $table.prep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EventSource, EventSource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get leisure => $composableBuilder(
    column: $table.leisure,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EventsTableOrderingComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allDay => $composableBuilder(
    column: $table.allDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get place => $composableBuilder(
    column: $table.place,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prep => $composableBuilder(
    column: $table.prep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get leisure => $composableBuilder(
    column: $table.leisure,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $EventsTable> {
  $$EventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumn<bool> get allDay =>
      $composableBuilder(column: $table.allDay, builder: (column) => column);

  GeneratedColumn<String> get place =>
      $composableBuilder(column: $table.place, builder: (column) => column);

  GeneratedColumn<String> get prep =>
      $composableBuilder(column: $table.prep, builder: (column) => column);

  GeneratedColumn<int> get reminderMinutes => $composableBuilder(
    column: $table.reminderMinutes,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<EventSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<bool> get leisure =>
      $composableBuilder(column: $table.leisure, builder: (column) => column);
}

class $$EventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EventsTable,
          Event,
          $$EventsTableFilterComposer,
          $$EventsTableOrderingComposer,
          $$EventsTableAnnotationComposer,
          $$EventsTableCreateCompanionBuilder,
          $$EventsTableUpdateCompanionBuilder,
          (Event, BaseReferences<_$AppDatabase, $EventsTable, Event>),
          Event,
          PrefetchHooks Function()
        > {
  $$EventsTableTableManager(_$AppDatabase db, $EventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> startAt = const Value.absent(),
                Value<DateTime> endAt = const Value.absent(),
                Value<bool> allDay = const Value.absent(),
                Value<String?> place = const Value.absent(),
                Value<String?> prep = const Value.absent(),
                Value<int?> reminderMinutes = const Value.absent(),
                Value<EventSource> source = const Value.absent(),
                Value<bool?> leisure = const Value.absent(),
              }) => EventsCompanion(
                id: id,
                title: title,
                startAt: startAt,
                endAt: endAt,
                allDay: allDay,
                place: place,
                prep: prep,
                reminderMinutes: reminderMinutes,
                source: source,
                leisure: leisure,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required DateTime startAt,
                required DateTime endAt,
                required bool allDay,
                Value<String?> place = const Value.absent(),
                Value<String?> prep = const Value.absent(),
                Value<int?> reminderMinutes = const Value.absent(),
                required EventSource source,
                Value<bool?> leisure = const Value.absent(),
              }) => EventsCompanion.insert(
                id: id,
                title: title,
                startAt: startAt,
                endAt: endAt,
                allDay: allDay,
                place: place,
                prep: prep,
                reminderMinutes: reminderMinutes,
                source: source,
                leisure: leisure,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EventsTable, Event>(table),
                  BaseReferences<_$AppDatabase, $EventsTable, Event>(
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

typedef $$EventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EventsTable,
      Event,
      $$EventsTableFilterComposer,
      $$EventsTableOrderingComposer,
      $$EventsTableAnnotationComposer,
      $$EventsTableCreateCompanionBuilder,
      $$EventsTableUpdateCompanionBuilder,
      (Event, BaseReferences<_$AppDatabase, $EventsTable, Event>),
      Event,
      PrefetchHooks Function()
    >;
typedef $$LmsItemsTableCreateCompanionBuilder = LmsItemsCompanion Function({
  Value<int> id,
  required String remoteKey,
  required int courseId,
  required String courseName,
  required String title,
  required LmsItemKind kind,
  Value<DateTime?> dueAt,
  required bool dueTimeUnknown,
  Value<DateTime?> openAt,
  Value<int?> videoMin,
  Value<int?> requiredMin,
  Value<int?> watchedMin,
  Value<bool?> officiallyDone,
  Value<bool?> submitted,
  Value<String?> link,
  required DateTime firstSeenAt,
  required DateTime lastSeenAt,
  required int missCount,
  Value<DateTime?> goneAt,
  required String contentHash,
});
typedef $$LmsItemsTableUpdateCompanionBuilder = LmsItemsCompanion Function({
  Value<int> id,
  Value<String> remoteKey,
  Value<int> courseId,
  Value<String> courseName,
  Value<String> title,
  Value<LmsItemKind> kind,
  Value<DateTime?> dueAt,
  Value<bool> dueTimeUnknown,
  Value<DateTime?> openAt,
  Value<int?> videoMin,
  Value<int?> requiredMin,
  Value<int?> watchedMin,
  Value<bool?> officiallyDone,
  Value<bool?> submitted,
  Value<String?> link,
  Value<DateTime> firstSeenAt,
  Value<DateTime> lastSeenAt,
  Value<int> missCount,
  Value<DateTime?> goneAt,
  Value<String> contentHash,
});

final class $$LmsItemsTableReferences
    extends BaseReferences<_$AppDatabase, $LmsItemsTable, LmsItem> {
  $$LmsItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('lms_items__course_id__courses__id');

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

  static MultiTypedResultKey<$TasksTable, List<Task>> _tasksRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.tasks,
    aliasName: 'lms_items__remote_key__tasks__lms_key',
  );

  $$TasksTableProcessedTableManager get tasksRefs {
    final manager = $$TasksTableTableManager($_db, $_db.tasks).filter(
      (f) => f.lmsKey.remoteKey.sqlEquals($_itemColumn<String>('remote_key')!),
    );

    final cache = $_typedResult.readTableOrNull(_tasksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LmsItemsTableFilterComposer
    extends Composer<_$AppDatabase, $LmsItemsTable> {
  $$LmsItemsTableFilterComposer({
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

  ColumnFilters<String> get remoteKey => $composableBuilder(
    column: $table.remoteKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LmsItemKind, LmsItemKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime> get dueAt =>
      $composableBuilder(
        column: $table.dueAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get dueTimeUnknown => $composableBuilder(
    column: $table.dueTimeUnknown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime> get openAt =>
      $composableBuilder(
        column: $table.openAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get videoMin => $composableBuilder(
    column: $table.videoMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get requiredMin => $composableBuilder(
    column: $table.requiredMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get watchedMin => $composableBuilder(
    column: $table.watchedMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get officiallyDone => $composableBuilder(
    column: $table.officiallyDone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get submitted => $composableBuilder(
    column: $table.submitted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get link => $composableBuilder(
    column: $table.link,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime>
  get firstSeenAt => $composableBuilder(
    column: $table.firstSeenAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get lastSeenAt =>
      $composableBuilder(
        column: $table.lastSeenAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get missCount => $composableBuilder(
    column: $table.missCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime> get goneAt =>
      $composableBuilder(
        column: $table.goneAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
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

  Expression<bool> tasksRefs(
    Expression<bool> Function($$TasksTableFilterComposer f) f,
  ) {
    final $$TasksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.remoteKey,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.lmsKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableFilterComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LmsItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $LmsItemsTable> {
  $$LmsItemsTableOrderingComposer({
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

  ColumnOrderings<String> get remoteKey => $composableBuilder(
    column: $table.remoteKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dueTimeUnknown => $composableBuilder(
    column: $table.dueTimeUnknown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get openAt => $composableBuilder(
    column: $table.openAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get videoMin => $composableBuilder(
    column: $table.videoMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get requiredMin => $composableBuilder(
    column: $table.requiredMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get watchedMin => $composableBuilder(
    column: $table.watchedMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get officiallyDone => $composableBuilder(
    column: $table.officiallyDone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get submitted => $composableBuilder(
    column: $table.submitted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get link => $composableBuilder(
    column: $table.link,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get firstSeenAt => $composableBuilder(
    column: $table.firstSeenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get missCount => $composableBuilder(
    column: $table.missCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get goneAt => $composableBuilder(
    column: $table.goneAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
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

class $$LmsItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LmsItemsTable> {
  $$LmsItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteKey =>
      $composableBuilder(column: $table.remoteKey, builder: (column) => column);

  GeneratedColumn<String> get courseName => $composableBuilder(
    column: $table.courseName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LmsItemKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<bool> get dueTimeUnknown => $composableBuilder(
    column: $table.dueTimeUnknown,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get openAt =>
      $composableBuilder(column: $table.openAt, builder: (column) => column);

  GeneratedColumn<int> get videoMin =>
      $composableBuilder(column: $table.videoMin, builder: (column) => column);

  GeneratedColumn<int> get requiredMin => $composableBuilder(
    column: $table.requiredMin,
    builder: (column) => column,
  );

  GeneratedColumn<int> get watchedMin => $composableBuilder(
    column: $table.watchedMin,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get officiallyDone => $composableBuilder(
    column: $table.officiallyDone,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get submitted =>
      $composableBuilder(column: $table.submitted, builder: (column) => column);

  GeneratedColumn<String> get link =>
      $composableBuilder(column: $table.link, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get firstSeenAt =>
      $composableBuilder(
        column: $table.firstSeenAt,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get lastSeenAt =>
      $composableBuilder(
        column: $table.lastSeenAt,
        builder: (column) => column,
      );

  GeneratedColumn<int> get missCount =>
      $composableBuilder(column: $table.missCount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get goneAt =>
      $composableBuilder(column: $table.goneAt, builder: (column) => column);

  GeneratedColumn<String> get contentHash => $composableBuilder(
    column: $table.contentHash,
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

  Expression<T> tasksRefs<T extends Object>(
    Expression<T> Function($$TasksTableAnnotationComposer a) f,
  ) {
    final $$TasksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.remoteKey,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.lmsKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableAnnotationComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LmsItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LmsItemsTable,
          LmsItem,
          $$LmsItemsTableFilterComposer,
          $$LmsItemsTableOrderingComposer,
          $$LmsItemsTableAnnotationComposer,
          $$LmsItemsTableCreateCompanionBuilder,
          $$LmsItemsTableUpdateCompanionBuilder,
          (LmsItem, $$LmsItemsTableReferences),
          LmsItem,
          PrefetchHooks Function({bool courseId, bool tasksRefs})
        > {
  $$LmsItemsTableTableManager(_$AppDatabase db, $LmsItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LmsItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LmsItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LmsItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> remoteKey = const Value.absent(),
                Value<int> courseId = const Value.absent(),
                Value<String> courseName = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<LmsItemKind> kind = const Value.absent(),
                Value<DateTime?> dueAt = const Value.absent(),
                Value<bool> dueTimeUnknown = const Value.absent(),
                Value<DateTime?> openAt = const Value.absent(),
                Value<int?> videoMin = const Value.absent(),
                Value<int?> requiredMin = const Value.absent(),
                Value<int?> watchedMin = const Value.absent(),
                Value<bool?> officiallyDone = const Value.absent(),
                Value<bool?> submitted = const Value.absent(),
                Value<String?> link = const Value.absent(),
                Value<DateTime> firstSeenAt = const Value.absent(),
                Value<DateTime> lastSeenAt = const Value.absent(),
                Value<int> missCount = const Value.absent(),
                Value<DateTime?> goneAt = const Value.absent(),
                Value<String> contentHash = const Value.absent(),
              }) => LmsItemsCompanion(
                id: id,
                remoteKey: remoteKey,
                courseId: courseId,
                courseName: courseName,
                title: title,
                kind: kind,
                dueAt: dueAt,
                dueTimeUnknown: dueTimeUnknown,
                openAt: openAt,
                videoMin: videoMin,
                requiredMin: requiredMin,
                watchedMin: watchedMin,
                officiallyDone: officiallyDone,
                submitted: submitted,
                link: link,
                firstSeenAt: firstSeenAt,
                lastSeenAt: lastSeenAt,
                missCount: missCount,
                goneAt: goneAt,
                contentHash: contentHash,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String remoteKey,
                required int courseId,
                required String courseName,
                required String title,
                required LmsItemKind kind,
                Value<DateTime?> dueAt = const Value.absent(),
                required bool dueTimeUnknown,
                Value<DateTime?> openAt = const Value.absent(),
                Value<int?> videoMin = const Value.absent(),
                Value<int?> requiredMin = const Value.absent(),
                Value<int?> watchedMin = const Value.absent(),
                Value<bool?> officiallyDone = const Value.absent(),
                Value<bool?> submitted = const Value.absent(),
                Value<String?> link = const Value.absent(),
                required DateTime firstSeenAt,
                required DateTime lastSeenAt,
                required int missCount,
                Value<DateTime?> goneAt = const Value.absent(),
                required String contentHash,
              }) => LmsItemsCompanion.insert(
                id: id,
                remoteKey: remoteKey,
                courseId: courseId,
                courseName: courseName,
                title: title,
                kind: kind,
                dueAt: dueAt,
                dueTimeUnknown: dueTimeUnknown,
                openAt: openAt,
                videoMin: videoMin,
                requiredMin: requiredMin,
                watchedMin: watchedMin,
                officiallyDone: officiallyDone,
                submitted: submitted,
                link: link,
                firstSeenAt: firstSeenAt,
                lastSeenAt: lastSeenAt,
                missCount: missCount,
                goneAt: goneAt,
                contentHash: contentHash,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LmsItemsTable, LmsItem>(table),
                  $$LmsItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({courseId = false, tasksRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (tasksRefs) db.tasks],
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
                        referencedTable: $$LmsItemsTableReferences
                            ._courseIdTable(db),
                        referencedColumn: $$LmsItemsTableReferences
                            ._courseIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (tasksRefs)
                    await $_getPrefetchedDataByColumns<
                      LmsItem,
                      $LmsItemsTable,
                      Task,
                      $TasksTable
                    >(
                      currentTable: table,
                      referencedTable: $$LmsItemsTableReferences
                          ._tasksRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$LmsItemsTableReferences(db, table, p0).tasksRefs,
                      currentColumn: 'remote_key',
                      referencedColumn: 'lms_key',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$LmsItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LmsItemsTable,
      LmsItem,
      $$LmsItemsTableFilterComposer,
      $$LmsItemsTableOrderingComposer,
      $$LmsItemsTableAnnotationComposer,
      $$LmsItemsTableCreateCompanionBuilder,
      $$LmsItemsTableUpdateCompanionBuilder,
      (LmsItem, $$LmsItemsTableReferences),
      LmsItem,
      PrefetchHooks Function({bool courseId, bool tasksRefs})
    >;
typedef $$TasksTableCreateCompanionBuilder = TasksCompanion Function({
  Value<int> id,
  required String title,
  required TaskKind kind,
  Value<DateTime?> dueAt,
  required bool dueTimeUnknown,
  Value<int?> estimateMin,
  Value<int?> spentMin,
  required TaskStatus status,
  Value<String?> lmsKey,
  Value<int?> courseId,
  Value<EntrySource?> source,
  Value<DateTime?> completedAt,
  Value<int?> actualMin,
  Value<int?> partialGoalMin,
  Value<String?> nightWindowFrom,
  Value<String?> deferredUntil,
  Value<TaskLevel?> importance,
  Value<TaskLevel?> difficulty,
  Value<bool> estimateExact,
  Value<int?> extraMin,
  Value<bool> urgent,
  Value<DateTime?> actualAt,
});
typedef $$TasksTableUpdateCompanionBuilder = TasksCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<TaskKind> kind,
  Value<DateTime?> dueAt,
  Value<bool> dueTimeUnknown,
  Value<int?> estimateMin,
  Value<int?> spentMin,
  Value<TaskStatus> status,
  Value<String?> lmsKey,
  Value<int?> courseId,
  Value<EntrySource?> source,
  Value<DateTime?> completedAt,
  Value<int?> actualMin,
  Value<int?> partialGoalMin,
  Value<String?> nightWindowFrom,
  Value<String?> deferredUntil,
  Value<TaskLevel?> importance,
  Value<TaskLevel?> difficulty,
  Value<bool> estimateExact,
  Value<int?> extraMin,
  Value<bool> urgent,
  Value<DateTime?> actualAt,
});

final class $$TasksTableReferences
    extends BaseReferences<_$AppDatabase, $TasksTable, Task> {
  $$TasksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LmsItemsTable _lmsKeyTable(_$AppDatabase db) =>
      db.lmsItems.createAlias('tasks__lms_key__lms_items__remote_key');

  $$LmsItemsTableProcessedTableManager? get lmsKey {
    final $_column = $_itemColumn<String>('lms_key');
    if ($_column == null) return null;
    final manager = $$LmsItemsTableTableManager(
      $_db,
      $_db.lmsItems,
    ).filter((f) => f.remoteKey.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lmsKeyTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('tasks__course_id__courses__id');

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

  static MultiTypedResultKey<$PlanBlocksTable, List<PlanBlock>>
  _planBlocksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.planBlocks,
    aliasName: 'tasks__id__plan_blocks__task_id',
  );

  $$PlanBlocksTableProcessedTableManager get planBlocksRefs {
    final manager = $$PlanBlocksTableTableManager(
      $_db,
      $_db.planBlocks,
    ).filter((f) => f.taskId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_planBlocksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$TasksTableFilterComposer extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskKind, TaskKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime> get dueAt =>
      $composableBuilder(
        column: $table.dueAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get dueTimeUnknown => $composableBuilder(
    column: $table.dueTimeUnknown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimateMin => $composableBuilder(
    column: $table.estimateMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get spentMin => $composableBuilder(
    column: $table.spentMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskStatus, TaskStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<EntrySource?, EntrySource, String>
  get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime>
  get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get actualMin => $composableBuilder(
    column: $table.actualMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get partialGoalMin => $composableBuilder(
    column: $table.partialGoalMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nightWindowFrom => $composableBuilder(
    column: $table.nightWindowFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deferredUntil => $composableBuilder(
    column: $table.deferredUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskLevel?, TaskLevel, String>
  get importance => $composableBuilder(
    column: $table.importance,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskLevel?, TaskLevel, String>
  get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get estimateExact => $composableBuilder(
    column: $table.estimateExact,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get extraMin => $composableBuilder(
    column: $table.extraMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get urgent => $composableBuilder(
    column: $table.urgent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime> get actualAt =>
      $composableBuilder(
        column: $table.actualAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$LmsItemsTableFilterComposer get lmsKey {
    final $$LmsItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lmsKey,
      referencedTable: $db.lmsItems,
      getReferencedColumn: (t) => t.remoteKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LmsItemsTableFilterComposer(
            $db: $db,
            $table: $db.lmsItems,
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

  Expression<bool> planBlocksRefs(
    Expression<bool> Function($$PlanBlocksTableFilterComposer f) f,
  ) {
    final $$PlanBlocksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.planBlocks,
      getReferencedColumn: (t) => t.taskId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlanBlocksTableFilterComposer(
            $db: $db,
            $table: $db.planBlocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TasksTableOrderingComposer
    extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dueTimeUnknown => $composableBuilder(
    column: $table.dueTimeUnknown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimateMin => $composableBuilder(
    column: $table.estimateMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get spentMin => $composableBuilder(
    column: $table.spentMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actualMin => $composableBuilder(
    column: $table.actualMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get partialGoalMin => $composableBuilder(
    column: $table.partialGoalMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nightWindowFrom => $composableBuilder(
    column: $table.nightWindowFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deferredUntil => $composableBuilder(
    column: $table.deferredUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get importance => $composableBuilder(
    column: $table.importance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get estimateExact => $composableBuilder(
    column: $table.estimateExact,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get extraMin => $composableBuilder(
    column: $table.extraMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get urgent => $composableBuilder(
    column: $table.urgent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get actualAt => $composableBuilder(
    column: $table.actualAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$LmsItemsTableOrderingComposer get lmsKey {
    final $$LmsItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lmsKey,
      referencedTable: $db.lmsItems,
      getReferencedColumn: (t) => t.remoteKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LmsItemsTableOrderingComposer(
            $db: $db,
            $table: $db.lmsItems,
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

class $$TasksTableAnnotationComposer
    extends Composer<_$AppDatabase, $TasksTable> {
  $$TasksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TaskKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<bool> get dueTimeUnknown => $composableBuilder(
    column: $table.dueTimeUnknown,
    builder: (column) => column,
  );

  GeneratedColumn<int> get estimateMin => $composableBuilder(
    column: $table.estimateMin,
    builder: (column) => column,
  );

  GeneratedColumn<int> get spentMin =>
      $composableBuilder(column: $table.spentMin, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TaskStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntrySource?, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get completedAt =>
      $composableBuilder(
        column: $table.completedAt,
        builder: (column) => column,
      );

  GeneratedColumn<int> get actualMin =>
      $composableBuilder(column: $table.actualMin, builder: (column) => column);

  GeneratedColumn<int> get partialGoalMin => $composableBuilder(
    column: $table.partialGoalMin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nightWindowFrom => $composableBuilder(
    column: $table.nightWindowFrom,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deferredUntil => $composableBuilder(
    column: $table.deferredUntil,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<TaskLevel?, String> get importance =>
      $composableBuilder(
        column: $table.importance,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<TaskLevel?, String> get difficulty =>
      $composableBuilder(
        column: $table.difficulty,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get estimateExact => $composableBuilder(
    column: $table.estimateExact,
    builder: (column) => column,
  );

  GeneratedColumn<int> get extraMin =>
      $composableBuilder(column: $table.extraMin, builder: (column) => column);

  GeneratedColumn<bool> get urgent =>
      $composableBuilder(column: $table.urgent, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get actualAt =>
      $composableBuilder(column: $table.actualAt, builder: (column) => column);

  $$LmsItemsTableAnnotationComposer get lmsKey {
    final $$LmsItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lmsKey,
      referencedTable: $db.lmsItems,
      getReferencedColumn: (t) => t.remoteKey,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LmsItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.lmsItems,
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

  Expression<T> planBlocksRefs<T extends Object>(
    Expression<T> Function($$PlanBlocksTableAnnotationComposer a) f,
  ) {
    final $$PlanBlocksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.planBlocks,
      getReferencedColumn: (t) => t.taskId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlanBlocksTableAnnotationComposer(
            $db: $db,
            $table: $db.planBlocks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$TasksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TasksTable,
          Task,
          $$TasksTableFilterComposer,
          $$TasksTableOrderingComposer,
          $$TasksTableAnnotationComposer,
          $$TasksTableCreateCompanionBuilder,
          $$TasksTableUpdateCompanionBuilder,
          (Task, $$TasksTableReferences),
          Task,
          PrefetchHooks Function({
            bool lmsKey,
            bool courseId,
            bool planBlocksRefs,
          })
        > {
  $$TasksTableTableManager(_$AppDatabase db, $TasksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TasksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TasksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TasksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<TaskKind> kind = const Value.absent(),
                Value<DateTime?> dueAt = const Value.absent(),
                Value<bool> dueTimeUnknown = const Value.absent(),
                Value<int?> estimateMin = const Value.absent(),
                Value<int?> spentMin = const Value.absent(),
                Value<TaskStatus> status = const Value.absent(),
                Value<String?> lmsKey = const Value.absent(),
                Value<int?> courseId = const Value.absent(),
                Value<EntrySource?> source = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int?> actualMin = const Value.absent(),
                Value<int?> partialGoalMin = const Value.absent(),
                Value<String?> nightWindowFrom = const Value.absent(),
                Value<String?> deferredUntil = const Value.absent(),
                Value<TaskLevel?> importance = const Value.absent(),
                Value<TaskLevel?> difficulty = const Value.absent(),
                Value<bool> estimateExact = const Value.absent(),
                Value<int?> extraMin = const Value.absent(),
                Value<bool> urgent = const Value.absent(),
                Value<DateTime?> actualAt = const Value.absent(),
              }) => TasksCompanion(
                id: id,
                title: title,
                kind: kind,
                dueAt: dueAt,
                dueTimeUnknown: dueTimeUnknown,
                estimateMin: estimateMin,
                spentMin: spentMin,
                status: status,
                lmsKey: lmsKey,
                courseId: courseId,
                source: source,
                completedAt: completedAt,
                actualMin: actualMin,
                partialGoalMin: partialGoalMin,
                nightWindowFrom: nightWindowFrom,
                deferredUntil: deferredUntil,
                importance: importance,
                difficulty: difficulty,
                estimateExact: estimateExact,
                extraMin: extraMin,
                urgent: urgent,
                actualAt: actualAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required TaskKind kind,
                Value<DateTime?> dueAt = const Value.absent(),
                required bool dueTimeUnknown,
                Value<int?> estimateMin = const Value.absent(),
                Value<int?> spentMin = const Value.absent(),
                required TaskStatus status,
                Value<String?> lmsKey = const Value.absent(),
                Value<int?> courseId = const Value.absent(),
                Value<EntrySource?> source = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<int?> actualMin = const Value.absent(),
                Value<int?> partialGoalMin = const Value.absent(),
                Value<String?> nightWindowFrom = const Value.absent(),
                Value<String?> deferredUntil = const Value.absent(),
                Value<TaskLevel?> importance = const Value.absent(),
                Value<TaskLevel?> difficulty = const Value.absent(),
                Value<bool> estimateExact = const Value.absent(),
                Value<int?> extraMin = const Value.absent(),
                Value<bool> urgent = const Value.absent(),
                Value<DateTime?> actualAt = const Value.absent(),
              }) => TasksCompanion.insert(
                id: id,
                title: title,
                kind: kind,
                dueAt: dueAt,
                dueTimeUnknown: dueTimeUnknown,
                estimateMin: estimateMin,
                spentMin: spentMin,
                status: status,
                lmsKey: lmsKey,
                courseId: courseId,
                source: source,
                completedAt: completedAt,
                actualMin: actualMin,
                partialGoalMin: partialGoalMin,
                nightWindowFrom: nightWindowFrom,
                deferredUntil: deferredUntil,
                importance: importance,
                difficulty: difficulty,
                estimateExact: estimateExact,
                extraMin: extraMin,
                urgent: urgent,
                actualAt: actualAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TasksTable, Task>(table),
                  $$TasksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({lmsKey = false, courseId = false, planBlocksRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [if (planBlocksRefs) db.planBlocks],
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
                        if (lmsKey) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.lmsKey,
                            referencedTable: $$TasksTableReferences
                                ._lmsKeyTable(db),
                            referencedColumn: $$TasksTableReferences
                                ._lmsKeyTable(db)
                                .remoteKey,
                          ) as T;
                        }
                        if (courseId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.courseId,
                            referencedTable: $$TasksTableReferences
                                ._courseIdTable(db),
                            referencedColumn: $$TasksTableReferences
                                ._courseIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (planBlocksRefs)
                        await $_getPrefetchedDataByColumns<
                          Task,
                          $TasksTable,
                          PlanBlock,
                          $PlanBlocksTable
                        >(
                          currentTable: table,
                          referencedTable: $$TasksTableReferences
                              ._planBlocksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$TasksTableReferences(
                                db,
                                table,
                                p0,
                              ).planBlocksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'task_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$TasksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TasksTable,
      Task,
      $$TasksTableFilterComposer,
      $$TasksTableOrderingComposer,
      $$TasksTableAnnotationComposer,
      $$TasksTableCreateCompanionBuilder,
      $$TasksTableUpdateCompanionBuilder,
      (Task, $$TasksTableReferences),
      Task,
      PrefetchHooks Function({bool lmsKey, bool courseId, bool planBlocksRefs})
    >;
typedef $$PlanBlocksTableCreateCompanionBuilder = PlanBlocksCompanion Function({
  Value<int> id,
  required int taskId,
  required DateTime startAt,
  required DateTime endAt,
  required PlanBlockStatus status,
  required BlockSource source,
  Value<BlockReason?> reason,
  Value<DateTime?> answeredAt,
  Value<bool> fromBriefing,
});
typedef $$PlanBlocksTableUpdateCompanionBuilder = PlanBlocksCompanion Function({
  Value<int> id,
  Value<int> taskId,
  Value<DateTime> startAt,
  Value<DateTime> endAt,
  Value<PlanBlockStatus> status,
  Value<BlockSource> source,
  Value<BlockReason?> reason,
  Value<DateTime?> answeredAt,
  Value<bool> fromBriefing,
});

final class $$PlanBlocksTableReferences
    extends BaseReferences<_$AppDatabase, $PlanBlocksTable, PlanBlock> {
  $$PlanBlocksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $TasksTable _taskIdTable(_$AppDatabase db) =>
      db.tasks.createAlias('plan_blocks__task_id__tasks__id');

  $$TasksTableProcessedTableManager get taskId {
    final $_column = $_itemColumn<int>('task_id')!;

    final manager = $$TasksTableTableManager(
      $_db,
      $_db.tasks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_taskIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlanBlocksTableFilterComposer
    extends Composer<_$AppDatabase, $PlanBlocksTable> {
  $$PlanBlocksTableFilterComposer({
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

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get startAt =>
      $composableBuilder(
        column: $table.startAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get endAt =>
      $composableBuilder(
        column: $table.endAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<PlanBlockStatus, PlanBlockStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<BlockSource, BlockSource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<BlockReason?, BlockReason, String>
  get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime>
  get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get fromBriefing => $composableBuilder(
    column: $table.fromBriefing,
    builder: (column) => ColumnFilters(column),
  );

  $$TasksTableFilterComposer get taskId {
    final $$TasksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableFilterComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlanBlocksTableOrderingComposer
    extends Composer<_$AppDatabase, $PlanBlocksTable> {
  $$PlanBlocksTableOrderingComposer({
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

  ColumnOrderings<DateTime> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fromBriefing => $composableBuilder(
    column: $table.fromBriefing,
    builder: (column) => ColumnOrderings(column),
  );

  $$TasksTableOrderingComposer get taskId {
    final $$TasksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableOrderingComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlanBlocksTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlanBlocksTable> {
  $$PlanBlocksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlanBlockStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BlockSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BlockReason?, String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get answeredAt =>
      $composableBuilder(
        column: $table.answeredAt,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get fromBriefing => $composableBuilder(
    column: $table.fromBriefing,
    builder: (column) => column,
  );

  $$TasksTableAnnotationComposer get taskId {
    final $$TasksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.tasks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TasksTableAnnotationComposer(
            $db: $db,
            $table: $db.tasks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlanBlocksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlanBlocksTable,
          PlanBlock,
          $$PlanBlocksTableFilterComposer,
          $$PlanBlocksTableOrderingComposer,
          $$PlanBlocksTableAnnotationComposer,
          $$PlanBlocksTableCreateCompanionBuilder,
          $$PlanBlocksTableUpdateCompanionBuilder,
          (PlanBlock, $$PlanBlocksTableReferences),
          PlanBlock,
          PrefetchHooks Function({bool taskId})
        > {
  $$PlanBlocksTableTableManager(_$AppDatabase db, $PlanBlocksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlanBlocksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlanBlocksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlanBlocksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> taskId = const Value.absent(),
                Value<DateTime> startAt = const Value.absent(),
                Value<DateTime> endAt = const Value.absent(),
                Value<PlanBlockStatus> status = const Value.absent(),
                Value<BlockSource> source = const Value.absent(),
                Value<BlockReason?> reason = const Value.absent(),
                Value<DateTime?> answeredAt = const Value.absent(),
                Value<bool> fromBriefing = const Value.absent(),
              }) => PlanBlocksCompanion(
                id: id,
                taskId: taskId,
                startAt: startAt,
                endAt: endAt,
                status: status,
                source: source,
                reason: reason,
                answeredAt: answeredAt,
                fromBriefing: fromBriefing,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int taskId,
                required DateTime startAt,
                required DateTime endAt,
                required PlanBlockStatus status,
                required BlockSource source,
                Value<BlockReason?> reason = const Value.absent(),
                Value<DateTime?> answeredAt = const Value.absent(),
                Value<bool> fromBriefing = const Value.absent(),
              }) => PlanBlocksCompanion.insert(
                id: id,
                taskId: taskId,
                startAt: startAt,
                endAt: endAt,
                status: status,
                source: source,
                reason: reason,
                answeredAt: answeredAt,
                fromBriefing: fromBriefing,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlanBlocksTable, PlanBlock>(table),
                  $$PlanBlocksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({taskId = false}) {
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
                    if (taskId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.taskId,
                        referencedTable: $$PlanBlocksTableReferences
                            ._taskIdTable(db),
                        referencedColumn: $$PlanBlocksTableReferences
                            ._taskIdTable(db)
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

typedef $$PlanBlocksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlanBlocksTable,
      PlanBlock,
      $$PlanBlocksTableFilterComposer,
      $$PlanBlocksTableOrderingComposer,
      $$PlanBlocksTableAnnotationComposer,
      $$PlanBlocksTableCreateCompanionBuilder,
      $$PlanBlocksTableUpdateCompanionBuilder,
      (PlanBlock, $$PlanBlocksTableReferences),
      PlanBlock,
      PrefetchHooks Function({bool taskId})
    >;
typedef $$RulesTableCreateCompanionBuilder = RulesCompanion Function({
  Value<int> id,
  required RuleKind kind,
  required RuleParams params,
  Value<List<int>?> weekdays,
  required bool active,
  required EntrySource source,
  Value<String?> sentence,
  required DateTime createdAt,
  required DateTime updatedAt,
});
typedef $$RulesTableUpdateCompanionBuilder = RulesCompanion Function({
  Value<int> id,
  Value<RuleKind> kind,
  Value<RuleParams> params,
  Value<List<int>?> weekdays,
  Value<bool> active,
  Value<EntrySource> source,
  Value<String?> sentence,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
});

class $$RulesTableFilterComposer extends Composer<_$AppDatabase, $RulesTable> {
  $$RulesTableFilterComposer({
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

  ColumnWithTypeConverterFilters<RuleKind, RuleKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<RuleParams, RuleParams, String> get params =>
      $composableBuilder(
        column: $table.params,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<List<int>?, List<int>, String> get weekdays =>
      $composableBuilder(
        column: $table.weekdays,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<EntrySource, EntrySource, String> get source =>
      $composableBuilder(
        column: $table.source,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get sentence => $composableBuilder(
    column: $table.sentence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$RulesTableOrderingComposer
    extends Composer<_$AppDatabase, $RulesTable> {
  $$RulesTableOrderingComposer({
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

  ColumnOrderings<String> get params => $composableBuilder(
    column: $table.params,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get weekdays => $composableBuilder(
    column: $table.weekdays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get active => $composableBuilder(
    column: $table.active,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sentence => $composableBuilder(
    column: $table.sentence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $RulesTable> {
  $$RulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RuleKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<RuleParams, String> get params =>
      $composableBuilder(column: $table.params, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<int>?, String> get weekdays =>
      $composableBuilder(column: $table.weekdays, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EntrySource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get sentence =>
      $composableBuilder(column: $table.sentence, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$RulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RulesTable,
          Rule,
          $$RulesTableFilterComposer,
          $$RulesTableOrderingComposer,
          $$RulesTableAnnotationComposer,
          $$RulesTableCreateCompanionBuilder,
          $$RulesTableUpdateCompanionBuilder,
          (Rule, BaseReferences<_$AppDatabase, $RulesTable, Rule>),
          Rule,
          PrefetchHooks Function()
        > {
  $$RulesTableTableManager(_$AppDatabase db, $RulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<RuleKind> kind = const Value.absent(),
                Value<RuleParams> params = const Value.absent(),
                Value<List<int>?> weekdays = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<EntrySource> source = const Value.absent(),
                Value<String?> sentence = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => RulesCompanion(
                id: id,
                kind: kind,
                params: params,
                weekdays: weekdays,
                active: active,
                source: source,
                sentence: sentence,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required RuleKind kind,
                required RuleParams params,
                Value<List<int>?> weekdays = const Value.absent(),
                required bool active,
                required EntrySource source,
                Value<String?> sentence = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
              }) => RulesCompanion.insert(
                id: id,
                kind: kind,
                params: params,
                weekdays: weekdays,
                active: active,
                source: source,
                sentence: sentence,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RulesTable, Rule>(table),
                  BaseReferences<_$AppDatabase, $RulesTable, Rule>(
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

typedef $$RulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RulesTable,
      Rule,
      $$RulesTableFilterComposer,
      $$RulesTableOrderingComposer,
      $$RulesTableAnnotationComposer,
      $$RulesTableCreateCompanionBuilder,
      $$RulesTableUpdateCompanionBuilder,
      (Rule, BaseReferences<_$AppDatabase, $RulesTable, Rule>),
      Rule,
      PrefetchHooks Function()
    >;
typedef $$LmsItemChangesTableCreateCompanionBuilder =
    LmsItemChangesCompanion Function({
      Value<int> id,
      required String remoteKey,
      required String field,
      Value<String?> oldValue,
      Value<String?> newValue,
      required DateTime changedAt,
    });
typedef $$LmsItemChangesTableUpdateCompanionBuilder =
    LmsItemChangesCompanion Function({
      Value<int> id,
      Value<String> remoteKey,
      Value<String> field,
      Value<String?> oldValue,
      Value<String?> newValue,
      Value<DateTime> changedAt,
    });

class $$LmsItemChangesTableFilterComposer
    extends Composer<_$AppDatabase, $LmsItemChangesTable> {
  $$LmsItemChangesTableFilterComposer({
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

  ColumnFilters<String> get remoteKey => $composableBuilder(
    column: $table.remoteKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get field => $composableBuilder(
    column: $table.field,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get oldValue => $composableBuilder(
    column: $table.oldValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get newValue => $composableBuilder(
    column: $table.newValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get changedAt =>
      $composableBuilder(
        column: $table.changedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$LmsItemChangesTableOrderingComposer
    extends Composer<_$AppDatabase, $LmsItemChangesTable> {
  $$LmsItemChangesTableOrderingComposer({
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

  ColumnOrderings<String> get remoteKey => $composableBuilder(
    column: $table.remoteKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get field => $composableBuilder(
    column: $table.field,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get oldValue => $composableBuilder(
    column: $table.oldValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get newValue => $composableBuilder(
    column: $table.newValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get changedAt => $composableBuilder(
    column: $table.changedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LmsItemChangesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LmsItemChangesTable> {
  $$LmsItemChangesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get remoteKey =>
      $composableBuilder(column: $table.remoteKey, builder: (column) => column);

  GeneratedColumn<String> get field =>
      $composableBuilder(column: $table.field, builder: (column) => column);

  GeneratedColumn<String> get oldValue =>
      $composableBuilder(column: $table.oldValue, builder: (column) => column);

  GeneratedColumn<String> get newValue =>
      $composableBuilder(column: $table.newValue, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get changedAt =>
      $composableBuilder(column: $table.changedAt, builder: (column) => column);
}

class $$LmsItemChangesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LmsItemChangesTable,
          LmsItemChange,
          $$LmsItemChangesTableFilterComposer,
          $$LmsItemChangesTableOrderingComposer,
          $$LmsItemChangesTableAnnotationComposer,
          $$LmsItemChangesTableCreateCompanionBuilder,
          $$LmsItemChangesTableUpdateCompanionBuilder,
          (
            LmsItemChange,
            BaseReferences<_$AppDatabase, $LmsItemChangesTable, LmsItemChange>,
          ),
          LmsItemChange,
          PrefetchHooks Function()
        > {
  $$LmsItemChangesTableTableManager(
    _$AppDatabase db,
    $LmsItemChangesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LmsItemChangesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LmsItemChangesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LmsItemChangesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> remoteKey = const Value.absent(),
                Value<String> field = const Value.absent(),
                Value<String?> oldValue = const Value.absent(),
                Value<String?> newValue = const Value.absent(),
                Value<DateTime> changedAt = const Value.absent(),
              }) => LmsItemChangesCompanion(
                id: id,
                remoteKey: remoteKey,
                field: field,
                oldValue: oldValue,
                newValue: newValue,
                changedAt: changedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String remoteKey,
                required String field,
                Value<String?> oldValue = const Value.absent(),
                Value<String?> newValue = const Value.absent(),
                required DateTime changedAt,
              }) => LmsItemChangesCompanion.insert(
                id: id,
                remoteKey: remoteKey,
                field: field,
                oldValue: oldValue,
                newValue: newValue,
                changedAt: changedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LmsItemChangesTable, LmsItemChange>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LmsItemChangesTable,
                    LmsItemChange
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LmsItemChangesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LmsItemChangesTable,
      LmsItemChange,
      $$LmsItemChangesTableFilterComposer,
      $$LmsItemChangesTableOrderingComposer,
      $$LmsItemChangesTableAnnotationComposer,
      $$LmsItemChangesTableCreateCompanionBuilder,
      $$LmsItemChangesTableUpdateCompanionBuilder,
      (
        LmsItemChange,
        BaseReferences<_$AppDatabase, $LmsItemChangesTable, LmsItemChange>,
      ),
      LmsItemChange,
      PrefetchHooks Function()
    >;
typedef $$BriefingsTableCreateCompanionBuilder = BriefingsCompanion Function({
  Value<int> id,
  required String date,
  required DateTime createdAt,
  Value<DateTime?> openedAt,
  Value<DateTime?> confirmedAt,
  Value<int> editCount,
});
typedef $$BriefingsTableUpdateCompanionBuilder = BriefingsCompanion Function({
  Value<int> id,
  Value<String> date,
  Value<DateTime> createdAt,
  Value<DateTime?> openedAt,
  Value<DateTime?> confirmedAt,
  Value<int> editCount,
});

class $$BriefingsTableFilterComposer
    extends Composer<_$AppDatabase, $BriefingsTable> {
  $$BriefingsTableFilterComposer({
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

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime> get openedAt =>
      $composableBuilder(
        column: $table.openedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime>
  get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get editCount => $composableBuilder(
    column: $table.editCount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BriefingsTableOrderingComposer
    extends Composer<_$AppDatabase, $BriefingsTable> {
  $$BriefingsTableOrderingComposer({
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

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get editCount => $composableBuilder(
    column: $table.editCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BriefingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BriefingsTable> {
  $$BriefingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get openedAt =>
      $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get confirmedAt =>
      $composableBuilder(
        column: $table.confirmedAt,
        builder: (column) => column,
      );

  GeneratedColumn<int> get editCount =>
      $composableBuilder(column: $table.editCount, builder: (column) => column);
}

class $$BriefingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BriefingsTable,
          Briefing,
          $$BriefingsTableFilterComposer,
          $$BriefingsTableOrderingComposer,
          $$BriefingsTableAnnotationComposer,
          $$BriefingsTableCreateCompanionBuilder,
          $$BriefingsTableUpdateCompanionBuilder,
          (Briefing, BaseReferences<_$AppDatabase, $BriefingsTable, Briefing>),
          Briefing,
          PrefetchHooks Function()
        > {
  $$BriefingsTableTableManager(_$AppDatabase db, $BriefingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BriefingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BriefingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BriefingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> date = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> openedAt = const Value.absent(),
                Value<DateTime?> confirmedAt = const Value.absent(),
                Value<int> editCount = const Value.absent(),
              }) => BriefingsCompanion(
                id: id,
                date: date,
                createdAt: createdAt,
                openedAt: openedAt,
                confirmedAt: confirmedAt,
                editCount: editCount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String date,
                required DateTime createdAt,
                Value<DateTime?> openedAt = const Value.absent(),
                Value<DateTime?> confirmedAt = const Value.absent(),
                Value<int> editCount = const Value.absent(),
              }) => BriefingsCompanion.insert(
                id: id,
                date: date,
                createdAt: createdAt,
                openedAt: openedAt,
                confirmedAt: confirmedAt,
                editCount: editCount,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BriefingsTable, Briefing>(table),
                  BaseReferences<_$AppDatabase, $BriefingsTable, Briefing>(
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

typedef $$BriefingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BriefingsTable,
      Briefing,
      $$BriefingsTableFilterComposer,
      $$BriefingsTableOrderingComposer,
      $$BriefingsTableAnnotationComposer,
      $$BriefingsTableCreateCompanionBuilder,
      $$BriefingsTableUpdateCompanionBuilder,
      (Briefing, BaseReferences<_$AppDatabase, $BriefingsTable, Briefing>),
      Briefing,
      PrefetchHooks Function()
    >;
typedef $$SyncRunsTableCreateCompanionBuilder = SyncRunsCompanion Function({
  Value<int> id,
  required DateTime startedAt,
  required SyncTrigger trigger,
  required SyncScope scope,
  required SyncResultKind result,
  required int changedCount,
  Value<List<int>?> failedCourseIds,
  required int elapsedMs,
  Value<String?> detail,
});
typedef $$SyncRunsTableUpdateCompanionBuilder = SyncRunsCompanion Function({
  Value<int> id,
  Value<DateTime> startedAt,
  Value<SyncTrigger> trigger,
  Value<SyncScope> scope,
  Value<SyncResultKind> result,
  Value<int> changedCount,
  Value<List<int>?> failedCourseIds,
  Value<int> elapsedMs,
  Value<String?> detail,
});

class $$SyncRunsTableFilterComposer
    extends Composer<_$AppDatabase, $SyncRunsTable> {
  $$SyncRunsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get startedAt =>
      $composableBuilder(
        column: $table.startedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<SyncTrigger, SyncTrigger, String>
  get trigger => $composableBuilder(
    column: $table.trigger,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<SyncScope, SyncScope, String> get scope =>
      $composableBuilder(
        column: $table.scope,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<SyncResultKind, SyncResultKind, String>
  get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get changedCount => $composableBuilder(
    column: $table.changedCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<int>?, List<int>, String>
  get failedCourseIds => $composableBuilder(
    column: $table.failedCourseIds,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncRunsTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncRunsTable> {
  $$SyncRunsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trigger => $composableBuilder(
    column: $table.trigger,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get changedCount => $composableBuilder(
    column: $table.changedCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get failedCourseIds => $composableBuilder(
    column: $table.failedCourseIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detail => $composableBuilder(
    column: $table.detail,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncRunsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncRunsTable> {
  $$SyncRunsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncTrigger, String> get trigger =>
      $composableBuilder(column: $table.trigger, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncScope, String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncResultKind, String> get result =>
      $composableBuilder(column: $table.result, builder: (column) => column);

  GeneratedColumn<int> get changedCount => $composableBuilder(
    column: $table.changedCount,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<List<int>?, String> get failedCourseIds =>
      $composableBuilder(
        column: $table.failedCourseIds,
        builder: (column) => column,
      );

  GeneratedColumn<int> get elapsedMs =>
      $composableBuilder(column: $table.elapsedMs, builder: (column) => column);

  GeneratedColumn<String> get detail =>
      $composableBuilder(column: $table.detail, builder: (column) => column);
}

class $$SyncRunsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncRunsTable,
          SyncRun,
          $$SyncRunsTableFilterComposer,
          $$SyncRunsTableOrderingComposer,
          $$SyncRunsTableAnnotationComposer,
          $$SyncRunsTableCreateCompanionBuilder,
          $$SyncRunsTableUpdateCompanionBuilder,
          (SyncRun, BaseReferences<_$AppDatabase, $SyncRunsTable, SyncRun>),
          SyncRun,
          PrefetchHooks Function()
        > {
  $$SyncRunsTableTableManager(_$AppDatabase db, $SyncRunsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncRunsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncRunsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncRunsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<SyncTrigger> trigger = const Value.absent(),
                Value<SyncScope> scope = const Value.absent(),
                Value<SyncResultKind> result = const Value.absent(),
                Value<int> changedCount = const Value.absent(),
                Value<List<int>?> failedCourseIds = const Value.absent(),
                Value<int> elapsedMs = const Value.absent(),
                Value<String?> detail = const Value.absent(),
              }) => SyncRunsCompanion(
                id: id,
                startedAt: startedAt,
                trigger: trigger,
                scope: scope,
                result: result,
                changedCount: changedCount,
                failedCourseIds: failedCourseIds,
                elapsedMs: elapsedMs,
                detail: detail,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime startedAt,
                required SyncTrigger trigger,
                required SyncScope scope,
                required SyncResultKind result,
                required int changedCount,
                Value<List<int>?> failedCourseIds = const Value.absent(),
                required int elapsedMs,
                Value<String?> detail = const Value.absent(),
              }) => SyncRunsCompanion.insert(
                id: id,
                startedAt: startedAt,
                trigger: trigger,
                scope: scope,
                result: result,
                changedCount: changedCount,
                failedCourseIds: failedCourseIds,
                elapsedMs: elapsedMs,
                detail: detail,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncRunsTable, SyncRun>(table),
                  BaseReferences<_$AppDatabase, $SyncRunsTable, SyncRun>(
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

typedef $$SyncRunsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncRunsTable,
      SyncRun,
      $$SyncRunsTableFilterComposer,
      $$SyncRunsTableOrderingComposer,
      $$SyncRunsTableAnnotationComposer,
      $$SyncRunsTableCreateCompanionBuilder,
      $$SyncRunsTableUpdateCompanionBuilder,
      (SyncRun, BaseReferences<_$AppDatabase, $SyncRunsTable, SyncRun>),
      SyncRun,
      PrefetchHooks Function()
    >;
typedef $$SyncLeasesTableCreateCompanionBuilder = SyncLeasesCompanion Function({
  Value<int> id,
  required LeaseHolder holder,
  required String token,
  required DateTime expiresAt,
});
typedef $$SyncLeasesTableUpdateCompanionBuilder = SyncLeasesCompanion Function({
  Value<int> id,
  Value<LeaseHolder> holder,
  Value<String> token,
  Value<DateTime> expiresAt,
});

class $$SyncLeasesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncLeasesTable> {
  $$SyncLeasesTableFilterComposer({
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

  ColumnWithTypeConverterFilters<LeaseHolder, LeaseHolder, String> get holder =>
      $composableBuilder(
        column: $table.holder,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get token => $composableBuilder(
    column: $table.token,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get expiresAt =>
      $composableBuilder(
        column: $table.expiresAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$SyncLeasesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncLeasesTable> {
  $$SyncLeasesTableOrderingComposer({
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

  ColumnOrderings<String> get holder => $composableBuilder(
    column: $table.holder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get token => $composableBuilder(
    column: $table.token,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncLeasesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncLeasesTable> {
  $$SyncLeasesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LeaseHolder, String> get holder =>
      $composableBuilder(column: $table.holder, builder: (column) => column);

  GeneratedColumn<String> get token =>
      $composableBuilder(column: $table.token, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);
}

class $$SyncLeasesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncLeasesTable,
          SyncLease,
          $$SyncLeasesTableFilterComposer,
          $$SyncLeasesTableOrderingComposer,
          $$SyncLeasesTableAnnotationComposer,
          $$SyncLeasesTableCreateCompanionBuilder,
          $$SyncLeasesTableUpdateCompanionBuilder,
          (
            SyncLease,
            BaseReferences<_$AppDatabase, $SyncLeasesTable, SyncLease>,
          ),
          SyncLease,
          PrefetchHooks Function()
        > {
  $$SyncLeasesTableTableManager(_$AppDatabase db, $SyncLeasesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncLeasesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncLeasesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncLeasesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<LeaseHolder> holder = const Value.absent(),
                Value<String> token = const Value.absent(),
                Value<DateTime> expiresAt = const Value.absent(),
              }) => SyncLeasesCompanion(
                id: id,
                holder: holder,
                token: token,
                expiresAt: expiresAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required LeaseHolder holder,
                required String token,
                required DateTime expiresAt,
              }) => SyncLeasesCompanion.insert(
                id: id,
                holder: holder,
                token: token,
                expiresAt: expiresAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncLeasesTable, SyncLease>(table),
                  BaseReferences<_$AppDatabase, $SyncLeasesTable, SyncLease>(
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

typedef $$SyncLeasesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncLeasesTable,
      SyncLease,
      $$SyncLeasesTableFilterComposer,
      $$SyncLeasesTableOrderingComposer,
      $$SyncLeasesTableAnnotationComposer,
      $$SyncLeasesTableCreateCompanionBuilder,
      $$SyncLeasesTableUpdateCompanionBuilder,
      (SyncLease, BaseReferences<_$AppDatabase, $SyncLeasesTable, SyncLease>),
      SyncLease,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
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

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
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

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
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

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(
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

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$UndoLogTableCreateCompanionBuilder = UndoLogCompanion Function({
  Value<int> id,
  required String targetTable,
  required UndoAction action,
  Value<int?> rowId,
  Value<String?> beforeJson,
  required DateTime createdAt,
});
typedef $$UndoLogTableUpdateCompanionBuilder = UndoLogCompanion Function({
  Value<int> id,
  Value<String> targetTable,
  Value<UndoAction> action,
  Value<int?> rowId,
  Value<String?> beforeJson,
  Value<DateTime> createdAt,
});

class $$UndoLogTableFilterComposer
    extends Composer<_$AppDatabase, $UndoLogTable> {
  $$UndoLogTableFilterComposer({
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

  ColumnFilters<String> get targetTable => $composableBuilder(
    column: $table.targetTable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<UndoAction, UndoAction, String> get action =>
      $composableBuilder(
        column: $table.action,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get beforeJson => $composableBuilder(
    column: $table.beforeJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$UndoLogTableOrderingComposer
    extends Composer<_$AppDatabase, $UndoLogTable> {
  $$UndoLogTableOrderingComposer({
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

  ColumnOrderings<String> get targetTable => $composableBuilder(
    column: $table.targetTable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rowId => $composableBuilder(
    column: $table.rowId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get beforeJson => $composableBuilder(
    column: $table.beforeJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UndoLogTableAnnotationComposer
    extends Composer<_$AppDatabase, $UndoLogTable> {
  $$UndoLogTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get targetTable => $composableBuilder(
    column: $table.targetTable,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<UndoAction, String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<int> get rowId =>
      $composableBuilder(column: $table.rowId, builder: (column) => column);

  GeneratedColumn<String> get beforeJson => $composableBuilder(
    column: $table.beforeJson,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$UndoLogTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UndoLogTable,
          UndoLogEntry,
          $$UndoLogTableFilterComposer,
          $$UndoLogTableOrderingComposer,
          $$UndoLogTableAnnotationComposer,
          $$UndoLogTableCreateCompanionBuilder,
          $$UndoLogTableUpdateCompanionBuilder,
          (
            UndoLogEntry,
            BaseReferences<_$AppDatabase, $UndoLogTable, UndoLogEntry>,
          ),
          UndoLogEntry,
          PrefetchHooks Function()
        > {
  $$UndoLogTableTableManager(_$AppDatabase db, $UndoLogTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UndoLogTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UndoLogTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UndoLogTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> targetTable = const Value.absent(),
                Value<UndoAction> action = const Value.absent(),
                Value<int?> rowId = const Value.absent(),
                Value<String?> beforeJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => UndoLogCompanion(
                id: id,
                targetTable: targetTable,
                action: action,
                rowId: rowId,
                beforeJson: beforeJson,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String targetTable,
                required UndoAction action,
                Value<int?> rowId = const Value.absent(),
                Value<String?> beforeJson = const Value.absent(),
                required DateTime createdAt,
              }) => UndoLogCompanion.insert(
                id: id,
                targetTable: targetTable,
                action: action,
                rowId: rowId,
                beforeJson: beforeJson,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UndoLogTable, UndoLogEntry>(table),
                  BaseReferences<_$AppDatabase, $UndoLogTable, UndoLogEntry>(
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

typedef $$UndoLogTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UndoLogTable,
      UndoLogEntry,
      $$UndoLogTableFilterComposer,
      $$UndoLogTableOrderingComposer,
      $$UndoLogTableAnnotationComposer,
      $$UndoLogTableCreateCompanionBuilder,
      $$UndoLogTableUpdateCompanionBuilder,
      (
        UndoLogEntry,
        BaseReferences<_$AppDatabase, $UndoLogTable, UndoLogEntry>,
      ),
      UndoLogEntry,
      PrefetchHooks Function()
    >;
typedef $$TaskLevelDefaultsTableCreateCompanionBuilder =
    TaskLevelDefaultsCompanion Function({
      Value<int> id,
      required int courseId,
      required TaskKind kind,
      Value<TaskLevel?> importance,
      Value<TaskLevel?> difficulty,
      required int sinceTaskId,
      required DateTime updatedAt,
    });
typedef $$TaskLevelDefaultsTableUpdateCompanionBuilder =
    TaskLevelDefaultsCompanion Function({
      Value<int> id,
      Value<int> courseId,
      Value<TaskKind> kind,
      Value<TaskLevel?> importance,
      Value<TaskLevel?> difficulty,
      Value<int> sinceTaskId,
      Value<DateTime> updatedAt,
    });

final class $$TaskLevelDefaultsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $TaskLevelDefaultsTable,
          TaskLevelDefault
        > {
  $$TaskLevelDefaultsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CoursesTable _courseIdTable(_$AppDatabase db) =>
      db.courses.createAlias('task_level_defaults__course_id__courses__id');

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

class $$TaskLevelDefaultsTableFilterComposer
    extends Composer<_$AppDatabase, $TaskLevelDefaultsTable> {
  $$TaskLevelDefaultsTableFilterComposer({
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

  ColumnWithTypeConverterFilters<TaskKind, TaskKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TaskLevel?, TaskLevel, String>
  get importance => $composableBuilder(
    column: $table.importance,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskLevel?, TaskLevel, String>
  get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get sinceTaskId => $composableBuilder(
    column: $table.sinceTaskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get updatedAt =>
      $composableBuilder(
        column: $table.updatedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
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

class $$TaskLevelDefaultsTableOrderingComposer
    extends Composer<_$AppDatabase, $TaskLevelDefaultsTable> {
  $$TaskLevelDefaultsTableOrderingComposer({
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

  ColumnOrderings<String> get importance => $composableBuilder(
    column: $table.importance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sinceTaskId => $composableBuilder(
    column: $table.sinceTaskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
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

class $$TaskLevelDefaultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TaskLevelDefaultsTable> {
  $$TaskLevelDefaultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TaskKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TaskLevel?, String> get importance =>
      $composableBuilder(
        column: $table.importance,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<TaskLevel?, String> get difficulty =>
      $composableBuilder(
        column: $table.difficulty,
        builder: (column) => column,
      );

  GeneratedColumn<int> get sinceTaskId => $composableBuilder(
    column: $table.sinceTaskId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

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

class $$TaskLevelDefaultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TaskLevelDefaultsTable,
          TaskLevelDefault,
          $$TaskLevelDefaultsTableFilterComposer,
          $$TaskLevelDefaultsTableOrderingComposer,
          $$TaskLevelDefaultsTableAnnotationComposer,
          $$TaskLevelDefaultsTableCreateCompanionBuilder,
          $$TaskLevelDefaultsTableUpdateCompanionBuilder,
          (TaskLevelDefault, $$TaskLevelDefaultsTableReferences),
          TaskLevelDefault,
          PrefetchHooks Function({bool courseId})
        > {
  $$TaskLevelDefaultsTableTableManager(
    _$AppDatabase db,
    $TaskLevelDefaultsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TaskLevelDefaultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TaskLevelDefaultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TaskLevelDefaultsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> courseId = const Value.absent(),
                Value<TaskKind> kind = const Value.absent(),
                Value<TaskLevel?> importance = const Value.absent(),
                Value<TaskLevel?> difficulty = const Value.absent(),
                Value<int> sinceTaskId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => TaskLevelDefaultsCompanion(
                id: id,
                courseId: courseId,
                kind: kind,
                importance: importance,
                difficulty: difficulty,
                sinceTaskId: sinceTaskId,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int courseId,
                required TaskKind kind,
                Value<TaskLevel?> importance = const Value.absent(),
                Value<TaskLevel?> difficulty = const Value.absent(),
                required int sinceTaskId,
                required DateTime updatedAt,
              }) => TaskLevelDefaultsCompanion.insert(
                id: id,
                courseId: courseId,
                kind: kind,
                importance: importance,
                difficulty: difficulty,
                sinceTaskId: sinceTaskId,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TaskLevelDefaultsTable, TaskLevelDefault>(table),
                  $$TaskLevelDefaultsTableReferences(db, table, e),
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
                        referencedTable: $$TaskLevelDefaultsTableReferences
                            ._courseIdTable(db),
                        referencedColumn: $$TaskLevelDefaultsTableReferences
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

typedef $$TaskLevelDefaultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TaskLevelDefaultsTable,
      TaskLevelDefault,
      $$TaskLevelDefaultsTableFilterComposer,
      $$TaskLevelDefaultsTableOrderingComposer,
      $$TaskLevelDefaultsTableAnnotationComposer,
      $$TaskLevelDefaultsTableCreateCompanionBuilder,
      $$TaskLevelDefaultsTableUpdateCompanionBuilder,
      (TaskLevelDefault, $$TaskLevelDefaultsTableReferences),
      TaskLevelDefault,
      PrefetchHooks Function({bool courseId})
    >;
typedef $$WeekPinsTableCreateCompanionBuilder = WeekPinsCompanion Function({
  Value<int> id,
  required String weekStart,
  required int taskId,
  required bool include,
  required DateTime createdAt,
});
typedef $$WeekPinsTableUpdateCompanionBuilder = WeekPinsCompanion Function({
  Value<int> id,
  Value<String> weekStart,
  Value<int> taskId,
  Value<bool> include,
  Value<DateTime> createdAt,
});

class $$WeekPinsTableFilterComposer
    extends Composer<_$AppDatabase, $WeekPinsTable> {
  $$WeekPinsTableFilterComposer({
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

  ColumnFilters<String> get weekStart => $composableBuilder(
    column: $table.weekStart,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get include => $composableBuilder(
    column: $table.include,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$WeekPinsTableOrderingComposer
    extends Composer<_$AppDatabase, $WeekPinsTable> {
  $$WeekPinsTableOrderingComposer({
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

  ColumnOrderings<String> get weekStart => $composableBuilder(
    column: $table.weekStart,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get include => $composableBuilder(
    column: $table.include,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WeekPinsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WeekPinsTable> {
  $$WeekPinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get weekStart =>
      $composableBuilder(column: $table.weekStart, builder: (column) => column);

  GeneratedColumn<int> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<bool> get include =>
      $composableBuilder(column: $table.include, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$WeekPinsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WeekPinsTable,
          WeekPin,
          $$WeekPinsTableFilterComposer,
          $$WeekPinsTableOrderingComposer,
          $$WeekPinsTableAnnotationComposer,
          $$WeekPinsTableCreateCompanionBuilder,
          $$WeekPinsTableUpdateCompanionBuilder,
          (WeekPin, BaseReferences<_$AppDatabase, $WeekPinsTable, WeekPin>),
          WeekPin,
          PrefetchHooks Function()
        > {
  $$WeekPinsTableTableManager(_$AppDatabase db, $WeekPinsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WeekPinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WeekPinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WeekPinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> weekStart = const Value.absent(),
                Value<int> taskId = const Value.absent(),
                Value<bool> include = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => WeekPinsCompanion(
                id: id,
                weekStart: weekStart,
                taskId: taskId,
                include: include,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String weekStart,
                required int taskId,
                required bool include,
                required DateTime createdAt,
              }) => WeekPinsCompanion.insert(
                id: id,
                weekStart: weekStart,
                taskId: taskId,
                include: include,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WeekPinsTable, WeekPin>(table),
                  BaseReferences<_$AppDatabase, $WeekPinsTable, WeekPin>(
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

typedef $$WeekPinsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WeekPinsTable,
      WeekPin,
      $$WeekPinsTableFilterComposer,
      $$WeekPinsTableOrderingComposer,
      $$WeekPinsTableAnnotationComposer,
      $$WeekPinsTableCreateCompanionBuilder,
      $$WeekPinsTableUpdateCompanionBuilder,
      (WeekPin, BaseReferences<_$AppDatabase, $WeekPinsTable, WeekPin>),
      WeekPin,
      PrefetchHooks Function()
    >;
typedef $$HomeNoticesTableCreateCompanionBuilder =
    HomeNoticesCompanion Function({
      Value<int> id,
      required String key,
      required HomeNoticeKind kind,
      required int taskId,
      Value<int?> blockId,
      Value<DateTime?> startAt,
      Value<DateTime?> endAt,
      Value<String?> title,
      required DateTime createdAt,
      Value<DateTime?> resolvedAt,
    });
typedef $$HomeNoticesTableUpdateCompanionBuilder =
    HomeNoticesCompanion Function({
      Value<int> id,
      Value<String> key,
      Value<HomeNoticeKind> kind,
      Value<int> taskId,
      Value<int?> blockId,
      Value<DateTime?> startAt,
      Value<DateTime?> endAt,
      Value<String?> title,
      Value<DateTime> createdAt,
      Value<DateTime?> resolvedAt,
    });

class $$HomeNoticesTableFilterComposer
    extends Composer<_$AppDatabase, $HomeNoticesTable> {
  $$HomeNoticesTableFilterComposer({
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

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<HomeNoticeKind, HomeNoticeKind, String>
  get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get blockId => $composableBuilder(
    column: $table.blockId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime> get startAt =>
      $composableBuilder(
        column: $table.startAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime> get endAt =>
      $composableBuilder(
        column: $table.endAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime?, DateTime, DateTime>
  get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$HomeNoticesTableOrderingComposer
    extends Composer<_$AppDatabase, $HomeNoticesTable> {
  $$HomeNoticesTableOrderingComposer({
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

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taskId => $composableBuilder(
    column: $table.taskId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get blockId => $composableBuilder(
    column: $table.blockId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get resolvedAt => $composableBuilder(
    column: $table.resolvedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HomeNoticesTableAnnotationComposer
    extends Composer<_$AppDatabase, $HomeNoticesTable> {
  $$HomeNoticesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumnWithTypeConverter<HomeNoticeKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get taskId =>
      $composableBuilder(column: $table.taskId, builder: (column) => column);

  GeneratedColumn<int> get blockId =>
      $composableBuilder(column: $table.blockId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime?, DateTime> get resolvedAt =>
      $composableBuilder(
        column: $table.resolvedAt,
        builder: (column) => column,
      );
}

class $$HomeNoticesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HomeNoticesTable,
          HomeNotice,
          $$HomeNoticesTableFilterComposer,
          $$HomeNoticesTableOrderingComposer,
          $$HomeNoticesTableAnnotationComposer,
          $$HomeNoticesTableCreateCompanionBuilder,
          $$HomeNoticesTableUpdateCompanionBuilder,
          (
            HomeNotice,
            BaseReferences<_$AppDatabase, $HomeNoticesTable, HomeNotice>,
          ),
          HomeNotice,
          PrefetchHooks Function()
        > {
  $$HomeNoticesTableTableManager(_$AppDatabase db, $HomeNoticesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HomeNoticesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HomeNoticesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HomeNoticesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<HomeNoticeKind> kind = const Value.absent(),
                Value<int> taskId = const Value.absent(),
                Value<int?> blockId = const Value.absent(),
                Value<DateTime?> startAt = const Value.absent(),
                Value<DateTime?> endAt = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> resolvedAt = const Value.absent(),
              }) => HomeNoticesCompanion(
                id: id,
                key: key,
                kind: kind,
                taskId: taskId,
                blockId: blockId,
                startAt: startAt,
                endAt: endAt,
                title: title,
                createdAt: createdAt,
                resolvedAt: resolvedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String key,
                required HomeNoticeKind kind,
                required int taskId,
                Value<int?> blockId = const Value.absent(),
                Value<DateTime?> startAt = const Value.absent(),
                Value<DateTime?> endAt = const Value.absent(),
                Value<String?> title = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> resolvedAt = const Value.absent(),
              }) => HomeNoticesCompanion.insert(
                id: id,
                key: key,
                kind: kind,
                taskId: taskId,
                blockId: blockId,
                startAt: startAt,
                endAt: endAt,
                title: title,
                createdAt: createdAt,
                resolvedAt: resolvedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HomeNoticesTable, HomeNotice>(table),
                  BaseReferences<_$AppDatabase, $HomeNoticesTable, HomeNotice>(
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

typedef $$HomeNoticesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HomeNoticesTable,
      HomeNotice,
      $$HomeNoticesTableFilterComposer,
      $$HomeNoticesTableOrderingComposer,
      $$HomeNoticesTableAnnotationComposer,
      $$HomeNoticesTableCreateCompanionBuilder,
      $$HomeNoticesTableUpdateCompanionBuilder,
      (
        HomeNotice,
        BaseReferences<_$AppDatabase, $HomeNoticesTable, HomeNotice>,
      ),
      HomeNotice,
      PrefetchHooks Function()
    >;
typedef $$RestMarksTableCreateCompanionBuilder = RestMarksCompanion Function({
  Value<int> id,
  required DateTime startAt,
  required DateTime endAt,
  required DateTime createdAt,
});
typedef $$RestMarksTableUpdateCompanionBuilder = RestMarksCompanion Function({
  Value<int> id,
  Value<DateTime> startAt,
  Value<DateTime> endAt,
  Value<DateTime> createdAt,
});

class $$RestMarksTableFilterComposer
    extends Composer<_$AppDatabase, $RestMarksTable> {
  $$RestMarksTableFilterComposer({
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

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get startAt =>
      $composableBuilder(
        column: $table.startAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get endAt =>
      $composableBuilder(
        column: $table.endAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, DateTime> get createdAt =>
      $composableBuilder(
        column: $table.createdAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$RestMarksTableOrderingComposer
    extends Composer<_$AppDatabase, $RestMarksTable> {
  $$RestMarksTableOrderingComposer({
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

  ColumnOrderings<DateTime> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RestMarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $RestMarksTable> {
  $$RestMarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$RestMarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RestMarksTable,
          RestMark,
          $$RestMarksTableFilterComposer,
          $$RestMarksTableOrderingComposer,
          $$RestMarksTableAnnotationComposer,
          $$RestMarksTableCreateCompanionBuilder,
          $$RestMarksTableUpdateCompanionBuilder,
          (RestMark, BaseReferences<_$AppDatabase, $RestMarksTable, RestMark>),
          RestMark,
          PrefetchHooks Function()
        > {
  $$RestMarksTableTableManager(_$AppDatabase db, $RestMarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RestMarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RestMarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RestMarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> startAt = const Value.absent(),
                Value<DateTime> endAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => RestMarksCompanion(
                id: id,
                startAt: startAt,
                endAt: endAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required DateTime startAt,
                required DateTime endAt,
                required DateTime createdAt,
              }) => RestMarksCompanion.insert(
                id: id,
                startAt: startAt,
                endAt: endAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RestMarksTable, RestMark>(table),
                  BaseReferences<_$AppDatabase, $RestMarksTable, RestMark>(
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

typedef $$RestMarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RestMarksTable,
      RestMark,
      $$RestMarksTableFilterComposer,
      $$RestMarksTableOrderingComposer,
      $$RestMarksTableAnnotationComposer,
      $$RestMarksTableCreateCompanionBuilder,
      $$RestMarksTableUpdateCompanionBuilder,
      (RestMark, BaseReferences<_$AppDatabase, $RestMarksTable, RestMark>),
      RestMark,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CoursesTableTableManager get courses =>
      $$CoursesTableTableManager(_db, _db.courses);
  $$ClassSlotsTableTableManager get classSlots =>
      $$ClassSlotsTableTableManager(_db, _db.classSlots);
  $$ClassExceptionsTableTableManager get classExceptions =>
      $$ClassExceptionsTableTableManager(_db, _db.classExceptions);
  $$FixedBlocksTableTableManager get fixedBlocks =>
      $$FixedBlocksTableTableManager(_db, _db.fixedBlocks);
  $$EventsTableTableManager get events =>
      $$EventsTableTableManager(_db, _db.events);
  $$LmsItemsTableTableManager get lmsItems =>
      $$LmsItemsTableTableManager(_db, _db.lmsItems);
  $$TasksTableTableManager get tasks =>
      $$TasksTableTableManager(_db, _db.tasks);
  $$PlanBlocksTableTableManager get planBlocks =>
      $$PlanBlocksTableTableManager(_db, _db.planBlocks);
  $$RulesTableTableManager get rules =>
      $$RulesTableTableManager(_db, _db.rules);
  $$LmsItemChangesTableTableManager get lmsItemChanges =>
      $$LmsItemChangesTableTableManager(_db, _db.lmsItemChanges);
  $$BriefingsTableTableManager get briefings =>
      $$BriefingsTableTableManager(_db, _db.briefings);
  $$SyncRunsTableTableManager get syncRuns =>
      $$SyncRunsTableTableManager(_db, _db.syncRuns);
  $$SyncLeasesTableTableManager get syncLeases =>
      $$SyncLeasesTableTableManager(_db, _db.syncLeases);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$UndoLogTableTableManager get undoLog =>
      $$UndoLogTableTableManager(_db, _db.undoLog);
  $$TaskLevelDefaultsTableTableManager get taskLevelDefaults =>
      $$TaskLevelDefaultsTableTableManager(_db, _db.taskLevelDefaults);
  $$WeekPinsTableTableManager get weekPins =>
      $$WeekPinsTableTableManager(_db, _db.weekPins);
  $$HomeNoticesTableTableManager get homeNotices =>
      $$HomeNoticesTableTableManager(_db, _db.homeNotices);
  $$RestMarksTableTableManager get restMarks =>
      $$RestMarksTableTableManager(_db, _db.restMarks);
}
