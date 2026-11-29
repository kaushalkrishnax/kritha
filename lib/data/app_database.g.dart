// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ChatSessionsTable extends ChatSessions
    with TableInfo<$ChatSessionsTable, SessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pinnedMeta = const VerificationMeta('pinned');
  @override
  late final GeneratedColumn<bool> pinned = GeneratedColumn<bool>(
    'pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _archivedMeta = const VerificationMeta(
    'archived',
  );
  @override
  late final GeneratedColumn<bool> archived = GeneratedColumn<bool>(
    'archived',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("archived" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    createdAt,
    updatedAt,
    pinned,
    archived,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chat_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRow> instance, {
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
    if (data.containsKey('pinned')) {
      context.handle(
        _pinnedMeta,
        pinned.isAcceptableOrUnknown(data['pinned']!, _pinnedMeta),
      );
    }
    if (data.containsKey('archived')) {
      context.handle(
        _archivedMeta,
        archived.isAcceptableOrUnknown(data['archived']!, _archivedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      pinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pinned'],
      )!,
      archived: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}archived'],
      )!,
    );
  }

  @override
  $ChatSessionsTable createAlias(String alias) {
    return $ChatSessionsTable(attachedDatabase, alias);
  }
}

class SessionRow extends DataClass implements Insertable<SessionRow> {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool pinned;
  final bool archived;
  const SessionRow({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.pinned,
    required this.archived,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['pinned'] = Variable<bool>(pinned);
    map['archived'] = Variable<bool>(archived);
    return map;
  }

  ChatSessionsCompanion toCompanion(bool nullToAbsent) {
    return ChatSessionsCompanion(
      id: Value(id),
      title: Value(title),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      pinned: Value(pinned),
      archived: Value(archived),
    );
  }

  factory SessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRow(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      pinned: serializer.fromJson<bool>(json['pinned']),
      archived: serializer.fromJson<bool>(json['archived']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'pinned': serializer.toJson<bool>(pinned),
      'archived': serializer.toJson<bool>(archived),
    };
  }

  SessionRow copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? pinned,
    bool? archived,
  }) => SessionRow(
    id: id ?? this.id,
    title: title ?? this.title,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    pinned: pinned ?? this.pinned,
    archived: archived ?? this.archived,
  );
  SessionRow copyWithCompanion(ChatSessionsCompanion data) {
    return SessionRow(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      pinned: data.pinned.present ? data.pinned.value : this.pinned,
      archived: data.archived.present ? data.archived.value : this.archived,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRow(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pinned: $pinned, ')
          ..write('archived: $archived')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, title, createdAt, updatedAt, pinned, archived);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRow &&
          other.id == this.id &&
          other.title == this.title &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.pinned == this.pinned &&
          other.archived == this.archived);
}

class ChatSessionsCompanion extends UpdateCompanion<SessionRow> {
  final Value<String> id;
  final Value<String> title;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<bool> pinned;
  final Value<bool> archived;
  final Value<int> rowid;
  const ChatSessionsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.pinned = const Value.absent(),
    this.archived = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatSessionsCompanion.insert({
    required String id,
    required String title,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.pinned = const Value.absent(),
    this.archived = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SessionRow> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? pinned,
    Expression<bool>? archived,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (pinned != null) 'pinned': pinned,
      if (archived != null) 'archived': archived,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<bool>? pinned,
    Value<bool>? archived,
    Value<int>? rowid,
  }) {
    return ChatSessionsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pinned: pinned ?? this.pinned,
      archived: archived ?? this.archived,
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
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (pinned.present) {
      map['pinned'] = Variable<bool>(pinned.value);
    }
    if (archived.present) {
      map['archived'] = Variable<bool>(archived.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChatSessionsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('pinned: $pinned, ')
          ..write('archived: $archived, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChatEntriesTable extends ChatEntries
    with TableInfo<$ChatEntriesTable, ChatEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChatEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _attachmentsJsonMeta = const VerificationMeta(
    'attachmentsJson',
  );
  @override
  late final GeneratedColumn<String> attachmentsJson = GeneratedColumn<String>(
    'attachments_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _segmentsJsonMeta = const VerificationMeta(
    'segmentsJson',
  );
  @override
  late final GeneratedColumn<String> segmentsJson = GeneratedColumn<String>(
    'segments_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    role,
    content,
    createdAt,
    attachmentsJson,
    segmentsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'chat_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChatEntry> instance, {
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
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('attachments_json')) {
      context.handle(
        _attachmentsJsonMeta,
        attachmentsJson.isAcceptableOrUnknown(
          data['attachments_json']!,
          _attachmentsJsonMeta,
        ),
      );
    }
    if (data.containsKey('segments_json')) {
      context.handle(
        _segmentsJsonMeta,
        segmentsJson.isAcceptableOrUnknown(
          data['segments_json']!,
          _segmentsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ChatEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChatEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      attachmentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachments_json'],
      )!,
      segmentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segments_json'],
      )!,
    );
  }

  @override
  $ChatEntriesTable createAlias(String alias) {
    return $ChatEntriesTable(attachedDatabase, alias);
  }
}

class ChatEntry extends DataClass implements Insertable<ChatEntry> {
  final String id;
  final String sessionId;
  final String role;
  final String content;
  final DateTime createdAt;
  final String attachmentsJson;
  final String segmentsJson;
  const ChatEntry({
    required this.id,
    required this.sessionId,
    required this.role,
    required this.content,
    required this.createdAt,
    required this.attachmentsJson,
    required this.segmentsJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['role'] = Variable<String>(role);
    map['content'] = Variable<String>(content);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['attachments_json'] = Variable<String>(attachmentsJson);
    map['segments_json'] = Variable<String>(segmentsJson);
    return map;
  }

  ChatEntriesCompanion toCompanion(bool nullToAbsent) {
    return ChatEntriesCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      role: Value(role),
      content: Value(content),
      createdAt: Value(createdAt),
      attachmentsJson: Value(attachmentsJson),
      segmentsJson: Value(segmentsJson),
    );
  }

  factory ChatEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChatEntry(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      role: serializer.fromJson<String>(json['role']),
      content: serializer.fromJson<String>(json['content']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      attachmentsJson: serializer.fromJson<String>(json['attachmentsJson']),
      segmentsJson: serializer.fromJson<String>(json['segmentsJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'role': serializer.toJson<String>(role),
      'content': serializer.toJson<String>(content),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'attachmentsJson': serializer.toJson<String>(attachmentsJson),
      'segmentsJson': serializer.toJson<String>(segmentsJson),
    };
  }

  ChatEntry copyWith({
    String? id,
    String? sessionId,
    String? role,
    String? content,
    DateTime? createdAt,
    String? attachmentsJson,
    String? segmentsJson,
  }) => ChatEntry(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    role: role ?? this.role,
    content: content ?? this.content,
    createdAt: createdAt ?? this.createdAt,
    attachmentsJson: attachmentsJson ?? this.attachmentsJson,
    segmentsJson: segmentsJson ?? this.segmentsJson,
  );
  ChatEntry copyWithCompanion(ChatEntriesCompanion data) {
    return ChatEntry(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      role: data.role.present ? data.role.value : this.role,
      content: data.content.present ? data.content.value : this.content,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attachmentsJson: data.attachmentsJson.present
          ? data.attachmentsJson.value
          : this.attachmentsJson,
      segmentsJson: data.segmentsJson.present
          ? data.segmentsJson.value
          : this.segmentsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChatEntry(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('role: $role, ')
          ..write('content: $content, ')
          ..write('createdAt: $createdAt, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('segmentsJson: $segmentsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    role,
    content,
    createdAt,
    attachmentsJson,
    segmentsJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChatEntry &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.role == this.role &&
          other.content == this.content &&
          other.createdAt == this.createdAt &&
          other.attachmentsJson == this.attachmentsJson &&
          other.segmentsJson == this.segmentsJson);
}

class ChatEntriesCompanion extends UpdateCompanion<ChatEntry> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> role;
  final Value<String> content;
  final Value<DateTime> createdAt;
  final Value<String> attachmentsJson;
  final Value<String> segmentsJson;
  final Value<int> rowid;
  const ChatEntriesCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.role = const Value.absent(),
    this.content = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attachmentsJson = const Value.absent(),
    this.segmentsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChatEntriesCompanion.insert({
    required String id,
    this.sessionId = const Value.absent(),
    required String role,
    required String content,
    required DateTime createdAt,
    this.attachmentsJson = const Value.absent(),
    this.segmentsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       role = Value(role),
       content = Value(content),
       createdAt = Value(createdAt);
  static Insertable<ChatEntry> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? role,
    Expression<String>? content,
    Expression<DateTime>? createdAt,
    Expression<String>? attachmentsJson,
    Expression<String>? segmentsJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (role != null) 'role': role,
      if (content != null) 'content': content,
      if (createdAt != null) 'created_at': createdAt,
      if (attachmentsJson != null) 'attachments_json': attachmentsJson,
      if (segmentsJson != null) 'segments_json': segmentsJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChatEntriesCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? role,
    Value<String>? content,
    Value<DateTime>? createdAt,
    Value<String>? attachmentsJson,
    Value<String>? segmentsJson,
    Value<int>? rowid,
  }) {
    return ChatEntriesCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      role: role ?? this.role,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      attachmentsJson: attachmentsJson ?? this.attachmentsJson,
      segmentsJson: segmentsJson ?? this.segmentsJson,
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
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (attachmentsJson.present) {
      map['attachments_json'] = Variable<String>(attachmentsJson.value);
    }
    if (segmentsJson.present) {
      map['segments_json'] = Variable<String>(segmentsJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChatEntriesCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('role: $role, ')
          ..write('content: $content, ')
          ..write('createdAt: $createdAt, ')
          ..write('attachmentsJson: $attachmentsJson, ')
          ..write('segmentsJson: $segmentsJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActionPreferencesTable extends ActionPreferences
    with TableInfo<$ActionPreferencesTable, ActionPreferenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActionPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _actionKeyMeta = const VerificationMeta(
    'actionKey',
  );
  @override
  late final GeneratedColumn<String> actionKey = GeneratedColumn<String>(
    'action_key',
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [actionKey, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'action_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActionPreferenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('action_key')) {
      context.handle(
        _actionKeyMeta,
        actionKey.isAcceptableOrUnknown(data['action_key']!, _actionKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_actionKeyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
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
  Set<GeneratedColumn> get $primaryKey => {actionKey};
  @override
  ActionPreferenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActionPreferenceRow(
      actionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ActionPreferencesTable createAlias(String alias) {
    return $ActionPreferencesTable(attachedDatabase, alias);
  }
}

class ActionPreferenceRow extends DataClass
    implements Insertable<ActionPreferenceRow> {
  final String actionKey;
  final String value;
  final DateTime updatedAt;
  const ActionPreferenceRow({
    required this.actionKey,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['action_key'] = Variable<String>(actionKey);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ActionPreferencesCompanion toCompanion(bool nullToAbsent) {
    return ActionPreferencesCompanion(
      actionKey: Value(actionKey),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory ActionPreferenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActionPreferenceRow(
      actionKey: serializer.fromJson<String>(json['actionKey']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'actionKey': serializer.toJson<String>(actionKey),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ActionPreferenceRow copyWith({
    String? actionKey,
    String? value,
    DateTime? updatedAt,
  }) => ActionPreferenceRow(
    actionKey: actionKey ?? this.actionKey,
    value: value ?? this.value,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ActionPreferenceRow copyWithCompanion(ActionPreferencesCompanion data) {
    return ActionPreferenceRow(
      actionKey: data.actionKey.present ? data.actionKey.value : this.actionKey,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActionPreferenceRow(')
          ..write('actionKey: $actionKey, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(actionKey, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActionPreferenceRow &&
          other.actionKey == this.actionKey &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class ActionPreferencesCompanion extends UpdateCompanion<ActionPreferenceRow> {
  final Value<String> actionKey;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ActionPreferencesCompanion({
    this.actionKey = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActionPreferencesCompanion.insert({
    required String actionKey,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : actionKey = Value(actionKey),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<ActionPreferenceRow> custom({
    Expression<String>? actionKey,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (actionKey != null) 'action_key': actionKey,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActionPreferencesCompanion copyWith({
    Value<String>? actionKey,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ActionPreferencesCompanion(
      actionKey: actionKey ?? this.actionKey,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (actionKey.present) {
      map['action_key'] = Variable<String>(actionKey.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActionPreferencesCompanion(')
          ..write('actionKey: $actionKey, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProvidersTable extends Providers
    with TableInfo<$ProvidersTable, ProviderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProvidersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aliasMeta = const VerificationMeta('alias');
  @override
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _apiKeyMeta = const VerificationMeta('apiKey');
  @override
  late final GeneratedColumn<String> apiKey = GeneratedColumn<String>(
    'api_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    alias,
    baseUrl,
    apiKey,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'providers';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProviderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('alias')) {
      context.handle(
        _aliasMeta,
        alias.isAcceptableOrUnknown(data['alias']!, _aliasMeta),
      );
    } else if (isInserting) {
      context.missing(_aliasMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    }
    if (data.containsKey('api_key')) {
      context.handle(
        _apiKeyMeta,
        apiKey.isAcceptableOrUnknown(data['api_key']!, _apiKeyMeta),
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {alias},
  ];
  @override
  ProviderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProviderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      alias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      ),
      apiKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}api_key'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ProvidersTable createAlias(String alias) {
    return $ProvidersTable(attachedDatabase, alias);
  }
}

class ProviderRow extends DataClass implements Insertable<ProviderRow> {
  final String id;
  final String alias;
  final String? baseUrl;
  final String? apiKey;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ProviderRow({
    required this.id,
    required this.alias,
    this.baseUrl,
    this.apiKey,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['alias'] = Variable<String>(alias);
    if (!nullToAbsent || baseUrl != null) {
      map['base_url'] = Variable<String>(baseUrl);
    }
    if (!nullToAbsent || apiKey != null) {
      map['api_key'] = Variable<String>(apiKey);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ProvidersCompanion toCompanion(bool nullToAbsent) {
    return ProvidersCompanion(
      id: Value(id),
      alias: Value(alias),
      baseUrl: baseUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(baseUrl),
      apiKey: apiKey == null && nullToAbsent
          ? const Value.absent()
          : Value(apiKey),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ProviderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProviderRow(
      id: serializer.fromJson<String>(json['id']),
      alias: serializer.fromJson<String>(json['alias']),
      baseUrl: serializer.fromJson<String?>(json['baseUrl']),
      apiKey: serializer.fromJson<String?>(json['apiKey']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'alias': serializer.toJson<String>(alias),
      'baseUrl': serializer.toJson<String?>(baseUrl),
      'apiKey': serializer.toJson<String?>(apiKey),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ProviderRow copyWith({
    String? id,
    String? alias,
    Value<String?> baseUrl = const Value.absent(),
    Value<String?> apiKey = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ProviderRow(
    id: id ?? this.id,
    alias: alias ?? this.alias,
    baseUrl: baseUrl.present ? baseUrl.value : this.baseUrl,
    apiKey: apiKey.present ? apiKey.value : this.apiKey,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ProviderRow copyWithCompanion(ProvidersCompanion data) {
    return ProviderRow(
      id: data.id.present ? data.id.value : this.id,
      alias: data.alias.present ? data.alias.value : this.alias,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      apiKey: data.apiKey.present ? data.apiKey.value : this.apiKey,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProviderRow(')
          ..write('id: $id, ')
          ..write('alias: $alias, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiKey: $apiKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, alias, baseUrl, apiKey, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProviderRow &&
          other.id == this.id &&
          other.alias == this.alias &&
          other.baseUrl == this.baseUrl &&
          other.apiKey == this.apiKey &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ProvidersCompanion extends UpdateCompanion<ProviderRow> {
  final Value<String> id;
  final Value<String> alias;
  final Value<String?> baseUrl;
  final Value<String?> apiKey;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ProvidersCompanion({
    this.id = const Value.absent(),
    this.alias = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.apiKey = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProvidersCompanion.insert({
    required String id,
    required String alias,
    this.baseUrl = const Value.absent(),
    this.apiKey = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       alias = Value(alias),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ProviderRow> custom({
    Expression<String>? id,
    Expression<String>? alias,
    Expression<String>? baseUrl,
    Expression<String>? apiKey,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (alias != null) 'alias': alias,
      if (baseUrl != null) 'base_url': baseUrl,
      if (apiKey != null) 'api_key': apiKey,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProvidersCompanion copyWith({
    Value<String>? id,
    Value<String>? alias,
    Value<String?>? baseUrl,
    Value<String?>? apiKey,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ProvidersCompanion(
      id: id ?? this.id,
      alias: alias ?? this.alias,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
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
    if (alias.present) {
      map['alias'] = Variable<String>(alias.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (apiKey.present) {
      map['api_key'] = Variable<String>(apiKey.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProvidersCompanion(')
          ..write('id: $id, ')
          ..write('alias: $alias, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('apiKey: $apiKey, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModelsTable extends Models with TableInfo<$ModelsTable, Model> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerIdMeta = const VerificationMeta(
    'providerId',
  );
  @override
  late final GeneratedColumn<String> providerId = GeneratedColumn<String>(
    'provider_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES providers (id)',
    ),
  );
  static const VerificationMeta _externalModelIdMeta = const VerificationMeta(
    'externalModelId',
  );
  @override
  late final GeneratedColumn<String> externalModelId = GeneratedColumn<String>(
    'external_model_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentModelIdMeta = const VerificationMeta(
    'parentModelId',
  );
  @override
  late final GeneratedColumn<String> parentModelId = GeneratedColumn<String>(
    'parent_model_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES models (id)',
    ),
  );
  static const VerificationMeta _suffixMeta = const VerificationMeta('suffix');
  @override
  late final GeneratedColumn<String> suffix = GeneratedColumn<String>(
    'suffix',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publisherMeta = const VerificationMeta(
    'publisher',
  );
  @override
  late final GeneratedColumn<String> publisher = GeneratedColumn<String>(
    'publisher',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _taskJsonMeta = const VerificationMeta(
    'taskJson',
  );
  @override
  late final GeneratedColumn<String> taskJson = GeneratedColumn<String>(
    'task_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _isSystemLockedMeta = const VerificationMeta(
    'isSystemLocked',
  );
  @override
  late final GeneratedColumn<bool> isSystemLocked = GeneratedColumn<bool>(
    'is_system_locked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_system_locked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    providerId,
    externalModelId,
    displayName,
    parentModelId,
    suffix,
    publisher,
    metadataJson,
    taskJson,
    isSystemLocked,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'models';
  @override
  VerificationContext validateIntegrity(
    Insertable<Model> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('provider_id')) {
      context.handle(
        _providerIdMeta,
        providerId.isAcceptableOrUnknown(data['provider_id']!, _providerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_providerIdMeta);
    }
    if (data.containsKey('external_model_id')) {
      context.handle(
        _externalModelIdMeta,
        externalModelId.isAcceptableOrUnknown(
          data['external_model_id']!,
          _externalModelIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_externalModelIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('parent_model_id')) {
      context.handle(
        _parentModelIdMeta,
        parentModelId.isAcceptableOrUnknown(
          data['parent_model_id']!,
          _parentModelIdMeta,
        ),
      );
    }
    if (data.containsKey('suffix')) {
      context.handle(
        _suffixMeta,
        suffix.isAcceptableOrUnknown(data['suffix']!, _suffixMeta),
      );
    }
    if (data.containsKey('publisher')) {
      context.handle(
        _publisherMeta,
        publisher.isAcceptableOrUnknown(data['publisher']!, _publisherMeta),
      );
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    }
    if (data.containsKey('task_json')) {
      context.handle(
        _taskJsonMeta,
        taskJson.isAcceptableOrUnknown(data['task_json']!, _taskJsonMeta),
      );
    }
    if (data.containsKey('is_system_locked')) {
      context.handle(
        _isSystemLockedMeta,
        isSystemLocked.isAcceptableOrUnknown(
          data['is_system_locked']!,
          _isSystemLockedMeta,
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {providerId, externalModelId, suffix},
  ];
  @override
  Model map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Model(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      providerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}provider_id'],
      )!,
      externalModelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_model_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      parentModelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_model_id'],
      ),
      suffix: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suffix'],
      ),
      publisher: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}publisher'],
      ),
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      )!,
      taskJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_json'],
      )!,
      isSystemLocked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_system_locked'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ModelsTable createAlias(String alias) {
    return $ModelsTable(attachedDatabase, alias);
  }
}

class Model extends DataClass implements Insertable<Model> {
  final String id;
  final String providerId;
  final String externalModelId;
  final String displayName;
  final String? parentModelId;
  final String? suffix;
  final String? publisher;
  final String metadataJson;
  final String taskJson;
  final bool isSystemLocked;
  final DateTime createdAt;
  final DateTime updatedAt;
  const Model({
    required this.id,
    required this.providerId,
    required this.externalModelId,
    required this.displayName,
    this.parentModelId,
    this.suffix,
    this.publisher,
    required this.metadataJson,
    required this.taskJson,
    required this.isSystemLocked,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['provider_id'] = Variable<String>(providerId);
    map['external_model_id'] = Variable<String>(externalModelId);
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || parentModelId != null) {
      map['parent_model_id'] = Variable<String>(parentModelId);
    }
    if (!nullToAbsent || suffix != null) {
      map['suffix'] = Variable<String>(suffix);
    }
    if (!nullToAbsent || publisher != null) {
      map['publisher'] = Variable<String>(publisher);
    }
    map['metadata_json'] = Variable<String>(metadataJson);
    map['task_json'] = Variable<String>(taskJson);
    map['is_system_locked'] = Variable<bool>(isSystemLocked);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ModelsCompanion toCompanion(bool nullToAbsent) {
    return ModelsCompanion(
      id: Value(id),
      providerId: Value(providerId),
      externalModelId: Value(externalModelId),
      displayName: Value(displayName),
      parentModelId: parentModelId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentModelId),
      suffix: suffix == null && nullToAbsent
          ? const Value.absent()
          : Value(suffix),
      publisher: publisher == null && nullToAbsent
          ? const Value.absent()
          : Value(publisher),
      metadataJson: Value(metadataJson),
      taskJson: Value(taskJson),
      isSystemLocked: Value(isSystemLocked),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Model.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Model(
      id: serializer.fromJson<String>(json['id']),
      providerId: serializer.fromJson<String>(json['providerId']),
      externalModelId: serializer.fromJson<String>(json['externalModelId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      parentModelId: serializer.fromJson<String?>(json['parentModelId']),
      suffix: serializer.fromJson<String?>(json['suffix']),
      publisher: serializer.fromJson<String?>(json['publisher']),
      metadataJson: serializer.fromJson<String>(json['metadataJson']),
      taskJson: serializer.fromJson<String>(json['taskJson']),
      isSystemLocked: serializer.fromJson<bool>(json['isSystemLocked']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'providerId': serializer.toJson<String>(providerId),
      'externalModelId': serializer.toJson<String>(externalModelId),
      'displayName': serializer.toJson<String>(displayName),
      'parentModelId': serializer.toJson<String?>(parentModelId),
      'suffix': serializer.toJson<String?>(suffix),
      'publisher': serializer.toJson<String?>(publisher),
      'metadataJson': serializer.toJson<String>(metadataJson),
      'taskJson': serializer.toJson<String>(taskJson),
      'isSystemLocked': serializer.toJson<bool>(isSystemLocked),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Model copyWith({
    String? id,
    String? providerId,
    String? externalModelId,
    String? displayName,
    Value<String?> parentModelId = const Value.absent(),
    Value<String?> suffix = const Value.absent(),
    Value<String?> publisher = const Value.absent(),
    String? metadataJson,
    String? taskJson,
    bool? isSystemLocked,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Model(
    id: id ?? this.id,
    providerId: providerId ?? this.providerId,
    externalModelId: externalModelId ?? this.externalModelId,
    displayName: displayName ?? this.displayName,
    parentModelId: parentModelId.present
        ? parentModelId.value
        : this.parentModelId,
    suffix: suffix.present ? suffix.value : this.suffix,
    publisher: publisher.present ? publisher.value : this.publisher,
    metadataJson: metadataJson ?? this.metadataJson,
    taskJson: taskJson ?? this.taskJson,
    isSystemLocked: isSystemLocked ?? this.isSystemLocked,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Model copyWithCompanion(ModelsCompanion data) {
    return Model(
      id: data.id.present ? data.id.value : this.id,
      providerId: data.providerId.present
          ? data.providerId.value
          : this.providerId,
      externalModelId: data.externalModelId.present
          ? data.externalModelId.value
          : this.externalModelId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      parentModelId: data.parentModelId.present
          ? data.parentModelId.value
          : this.parentModelId,
      suffix: data.suffix.present ? data.suffix.value : this.suffix,
      publisher: data.publisher.present ? data.publisher.value : this.publisher,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
      taskJson: data.taskJson.present ? data.taskJson.value : this.taskJson,
      isSystemLocked: data.isSystemLocked.present
          ? data.isSystemLocked.value
          : this.isSystemLocked,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Model(')
          ..write('id: $id, ')
          ..write('providerId: $providerId, ')
          ..write('externalModelId: $externalModelId, ')
          ..write('displayName: $displayName, ')
          ..write('parentModelId: $parentModelId, ')
          ..write('suffix: $suffix, ')
          ..write('publisher: $publisher, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('taskJson: $taskJson, ')
          ..write('isSystemLocked: $isSystemLocked, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    providerId,
    externalModelId,
    displayName,
    parentModelId,
    suffix,
    publisher,
    metadataJson,
    taskJson,
    isSystemLocked,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Model &&
          other.id == this.id &&
          other.providerId == this.providerId &&
          other.externalModelId == this.externalModelId &&
          other.displayName == this.displayName &&
          other.parentModelId == this.parentModelId &&
          other.suffix == this.suffix &&
          other.publisher == this.publisher &&
          other.metadataJson == this.metadataJson &&
          other.taskJson == this.taskJson &&
          other.isSystemLocked == this.isSystemLocked &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ModelsCompanion extends UpdateCompanion<Model> {
  final Value<String> id;
  final Value<String> providerId;
  final Value<String> externalModelId;
  final Value<String> displayName;
  final Value<String?> parentModelId;
  final Value<String?> suffix;
  final Value<String?> publisher;
  final Value<String> metadataJson;
  final Value<String> taskJson;
  final Value<bool> isSystemLocked;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ModelsCompanion({
    this.id = const Value.absent(),
    this.providerId = const Value.absent(),
    this.externalModelId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.parentModelId = const Value.absent(),
    this.suffix = const Value.absent(),
    this.publisher = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.taskJson = const Value.absent(),
    this.isSystemLocked = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModelsCompanion.insert({
    required String id,
    required String providerId,
    required String externalModelId,
    required String displayName,
    this.parentModelId = const Value.absent(),
    this.suffix = const Value.absent(),
    this.publisher = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.taskJson = const Value.absent(),
    this.isSystemLocked = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       providerId = Value(providerId),
       externalModelId = Value(externalModelId),
       displayName = Value(displayName),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Model> custom({
    Expression<String>? id,
    Expression<String>? providerId,
    Expression<String>? externalModelId,
    Expression<String>? displayName,
    Expression<String>? parentModelId,
    Expression<String>? suffix,
    Expression<String>? publisher,
    Expression<String>? metadataJson,
    Expression<String>? taskJson,
    Expression<bool>? isSystemLocked,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (providerId != null) 'provider_id': providerId,
      if (externalModelId != null) 'external_model_id': externalModelId,
      if (displayName != null) 'display_name': displayName,
      if (parentModelId != null) 'parent_model_id': parentModelId,
      if (suffix != null) 'suffix': suffix,
      if (publisher != null) 'publisher': publisher,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (taskJson != null) 'task_json': taskJson,
      if (isSystemLocked != null) 'is_system_locked': isSystemLocked,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModelsCompanion copyWith({
    Value<String>? id,
    Value<String>? providerId,
    Value<String>? externalModelId,
    Value<String>? displayName,
    Value<String?>? parentModelId,
    Value<String?>? suffix,
    Value<String?>? publisher,
    Value<String>? metadataJson,
    Value<String>? taskJson,
    Value<bool>? isSystemLocked,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ModelsCompanion(
      id: id ?? this.id,
      providerId: providerId ?? this.providerId,
      externalModelId: externalModelId ?? this.externalModelId,
      displayName: displayName ?? this.displayName,
      parentModelId: parentModelId ?? this.parentModelId,
      suffix: suffix ?? this.suffix,
      publisher: publisher ?? this.publisher,
      metadataJson: metadataJson ?? this.metadataJson,
      taskJson: taskJson ?? this.taskJson,
      isSystemLocked: isSystemLocked ?? this.isSystemLocked,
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
    if (providerId.present) {
      map['provider_id'] = Variable<String>(providerId.value);
    }
    if (externalModelId.present) {
      map['external_model_id'] = Variable<String>(externalModelId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (parentModelId.present) {
      map['parent_model_id'] = Variable<String>(parentModelId.value);
    }
    if (suffix.present) {
      map['suffix'] = Variable<String>(suffix.value);
    }
    if (publisher.present) {
      map['publisher'] = Variable<String>(publisher.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    if (taskJson.present) {
      map['task_json'] = Variable<String>(taskJson.value);
    }
    if (isSystemLocked.present) {
      map['is_system_locked'] = Variable<bool>(isSystemLocked.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModelsCompanion(')
          ..write('id: $id, ')
          ..write('providerId: $providerId, ')
          ..write('externalModelId: $externalModelId, ')
          ..write('displayName: $displayName, ')
          ..write('parentModelId: $parentModelId, ')
          ..write('suffix: $suffix, ')
          ..write('publisher: $publisher, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('taskJson: $taskJson, ')
          ..write('isSystemLocked: $isSystemLocked, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModelArtifactsTable extends ModelArtifacts
    with TableInfo<$ModelArtifactsTable, ModelArtifact> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModelArtifactsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelIdMeta = const VerificationMeta(
    'modelId',
  );
  @override
  late final GeneratedColumn<String> modelId = GeneratedColumn<String>(
    'model_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES models (id)',
    ),
  );
  static const VerificationMeta _externalPathMeta = const VerificationMeta(
    'externalPath',
  );
  @override
  late final GeneratedColumn<String> externalPath = GeneratedColumn<String>(
    'external_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('other'),
  );
  static const VerificationMeta _sourceTypeMeta = const VerificationMeta(
    'sourceType',
  );
  @override
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
    'source_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('repository'),
  );
  static const VerificationMeta _targetPathMeta = const VerificationMeta(
    'targetPath',
  );
  @override
  late final GeneratedColumn<String> targetPath = GeneratedColumn<String>(
    'target_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    modelId,
    externalPath,
    kind,
    sourceType,
    targetPath,
    format,
    sizeBytes,
    enabled,
    position,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'model_artifacts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ModelArtifact> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('model_id')) {
      context.handle(
        _modelIdMeta,
        modelId.isAcceptableOrUnknown(data['model_id']!, _modelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_modelIdMeta);
    }
    if (data.containsKey('external_path')) {
      context.handle(
        _externalPathMeta,
        externalPath.isAcceptableOrUnknown(
          data['external_path']!,
          _externalPathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_externalPathMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    }
    if (data.containsKey('target_path')) {
      context.handle(
        _targetPathMeta,
        targetPath.isAcceptableOrUnknown(data['target_path']!, _targetPathMeta),
      );
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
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
  ModelArtifact map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ModelArtifact(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      modelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_id'],
      )!,
      externalPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_path'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      targetPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_path'],
      ),
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      ),
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ModelArtifactsTable createAlias(String alias) {
    return $ModelArtifactsTable(attachedDatabase, alias);
  }
}

class ModelArtifact extends DataClass implements Insertable<ModelArtifact> {
  final String id;
  final String modelId;
  final String externalPath;
  final String kind;
  final String sourceType;
  final String? targetPath;
  final String? format;
  final int? sizeBytes;
  final bool enabled;
  final int position;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ModelArtifact({
    required this.id,
    required this.modelId,
    required this.externalPath,
    required this.kind,
    required this.sourceType,
    this.targetPath,
    this.format,
    this.sizeBytes,
    required this.enabled,
    required this.position,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['model_id'] = Variable<String>(modelId);
    map['external_path'] = Variable<String>(externalPath);
    map['kind'] = Variable<String>(kind);
    map['source_type'] = Variable<String>(sourceType);
    if (!nullToAbsent || targetPath != null) {
      map['target_path'] = Variable<String>(targetPath);
    }
    if (!nullToAbsent || format != null) {
      map['format'] = Variable<String>(format);
    }
    if (!nullToAbsent || sizeBytes != null) {
      map['size_bytes'] = Variable<int>(sizeBytes);
    }
    map['enabled'] = Variable<bool>(enabled);
    map['position'] = Variable<int>(position);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ModelArtifactsCompanion toCompanion(bool nullToAbsent) {
    return ModelArtifactsCompanion(
      id: Value(id),
      modelId: Value(modelId),
      externalPath: Value(externalPath),
      kind: Value(kind),
      sourceType: Value(sourceType),
      targetPath: targetPath == null && nullToAbsent
          ? const Value.absent()
          : Value(targetPath),
      format: format == null && nullToAbsent
          ? const Value.absent()
          : Value(format),
      sizeBytes: sizeBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeBytes),
      enabled: Value(enabled),
      position: Value(position),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ModelArtifact.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ModelArtifact(
      id: serializer.fromJson<String>(json['id']),
      modelId: serializer.fromJson<String>(json['modelId']),
      externalPath: serializer.fromJson<String>(json['externalPath']),
      kind: serializer.fromJson<String>(json['kind']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      targetPath: serializer.fromJson<String?>(json['targetPath']),
      format: serializer.fromJson<String?>(json['format']),
      sizeBytes: serializer.fromJson<int?>(json['sizeBytes']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      position: serializer.fromJson<int>(json['position']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'modelId': serializer.toJson<String>(modelId),
      'externalPath': serializer.toJson<String>(externalPath),
      'kind': serializer.toJson<String>(kind),
      'sourceType': serializer.toJson<String>(sourceType),
      'targetPath': serializer.toJson<String?>(targetPath),
      'format': serializer.toJson<String?>(format),
      'sizeBytes': serializer.toJson<int?>(sizeBytes),
      'enabled': serializer.toJson<bool>(enabled),
      'position': serializer.toJson<int>(position),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ModelArtifact copyWith({
    String? id,
    String? modelId,
    String? externalPath,
    String? kind,
    String? sourceType,
    Value<String?> targetPath = const Value.absent(),
    Value<String?> format = const Value.absent(),
    Value<int?> sizeBytes = const Value.absent(),
    bool? enabled,
    int? position,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ModelArtifact(
    id: id ?? this.id,
    modelId: modelId ?? this.modelId,
    externalPath: externalPath ?? this.externalPath,
    kind: kind ?? this.kind,
    sourceType: sourceType ?? this.sourceType,
    targetPath: targetPath.present ? targetPath.value : this.targetPath,
    format: format.present ? format.value : this.format,
    sizeBytes: sizeBytes.present ? sizeBytes.value : this.sizeBytes,
    enabled: enabled ?? this.enabled,
    position: position ?? this.position,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ModelArtifact copyWithCompanion(ModelArtifactsCompanion data) {
    return ModelArtifact(
      id: data.id.present ? data.id.value : this.id,
      modelId: data.modelId.present ? data.modelId.value : this.modelId,
      externalPath: data.externalPath.present
          ? data.externalPath.value
          : this.externalPath,
      kind: data.kind.present ? data.kind.value : this.kind,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      targetPath: data.targetPath.present
          ? data.targetPath.value
          : this.targetPath,
      format: data.format.present ? data.format.value : this.format,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      position: data.position.present ? data.position.value : this.position,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ModelArtifact(')
          ..write('id: $id, ')
          ..write('modelId: $modelId, ')
          ..write('externalPath: $externalPath, ')
          ..write('kind: $kind, ')
          ..write('sourceType: $sourceType, ')
          ..write('targetPath: $targetPath, ')
          ..write('format: $format, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('enabled: $enabled, ')
          ..write('position: $position, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    modelId,
    externalPath,
    kind,
    sourceType,
    targetPath,
    format,
    sizeBytes,
    enabled,
    position,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModelArtifact &&
          other.id == this.id &&
          other.modelId == this.modelId &&
          other.externalPath == this.externalPath &&
          other.kind == this.kind &&
          other.sourceType == this.sourceType &&
          other.targetPath == this.targetPath &&
          other.format == this.format &&
          other.sizeBytes == this.sizeBytes &&
          other.enabled == this.enabled &&
          other.position == this.position &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ModelArtifactsCompanion extends UpdateCompanion<ModelArtifact> {
  final Value<String> id;
  final Value<String> modelId;
  final Value<String> externalPath;
  final Value<String> kind;
  final Value<String> sourceType;
  final Value<String?> targetPath;
  final Value<String?> format;
  final Value<int?> sizeBytes;
  final Value<bool> enabled;
  final Value<int> position;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ModelArtifactsCompanion({
    this.id = const Value.absent(),
    this.modelId = const Value.absent(),
    this.externalPath = const Value.absent(),
    this.kind = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.targetPath = const Value.absent(),
    this.format = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.enabled = const Value.absent(),
    this.position = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModelArtifactsCompanion.insert({
    required String id,
    required String modelId,
    required String externalPath,
    this.kind = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.targetPath = const Value.absent(),
    this.format = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.enabled = const Value.absent(),
    this.position = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       modelId = Value(modelId),
       externalPath = Value(externalPath),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ModelArtifact> custom({
    Expression<String>? id,
    Expression<String>? modelId,
    Expression<String>? externalPath,
    Expression<String>? kind,
    Expression<String>? sourceType,
    Expression<String>? targetPath,
    Expression<String>? format,
    Expression<int>? sizeBytes,
    Expression<bool>? enabled,
    Expression<int>? position,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (modelId != null) 'model_id': modelId,
      if (externalPath != null) 'external_path': externalPath,
      if (kind != null) 'kind': kind,
      if (sourceType != null) 'source_type': sourceType,
      if (targetPath != null) 'target_path': targetPath,
      if (format != null) 'format': format,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (enabled != null) 'enabled': enabled,
      if (position != null) 'position': position,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModelArtifactsCompanion copyWith({
    Value<String>? id,
    Value<String>? modelId,
    Value<String>? externalPath,
    Value<String>? kind,
    Value<String>? sourceType,
    Value<String?>? targetPath,
    Value<String?>? format,
    Value<int?>? sizeBytes,
    Value<bool>? enabled,
    Value<int>? position,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ModelArtifactsCompanion(
      id: id ?? this.id,
      modelId: modelId ?? this.modelId,
      externalPath: externalPath ?? this.externalPath,
      kind: kind ?? this.kind,
      sourceType: sourceType ?? this.sourceType,
      targetPath: targetPath ?? this.targetPath,
      format: format ?? this.format,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      enabled: enabled ?? this.enabled,
      position: position ?? this.position,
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
    if (modelId.present) {
      map['model_id'] = Variable<String>(modelId.value);
    }
    if (externalPath.present) {
      map['external_path'] = Variable<String>(externalPath.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (targetPath.present) {
      map['target_path'] = Variable<String>(targetPath.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModelArtifactsCompanion(')
          ..write('id: $id, ')
          ..write('modelId: $modelId, ')
          ..write('externalPath: $externalPath, ')
          ..write('kind: $kind, ')
          ..write('sourceType: $sourceType, ')
          ..write('targetPath: $targetPath, ')
          ..write('format: $format, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('enabled: $enabled, ')
          ..write('position: $position, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModelArtifactOverridesTable extends ModelArtifactOverrides
    with TableInfo<$ModelArtifactOverridesTable, ModelArtifactOverrideRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModelArtifactOverridesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _variantIdMeta = const VerificationMeta(
    'variantId',
  );
  @override
  late final GeneratedColumn<String> variantId = GeneratedColumn<String>(
    'variant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES models (id)',
    ),
  );
  static const VerificationMeta _baseArtifactIdMeta = const VerificationMeta(
    'baseArtifactId',
  );
  @override
  late final GeneratedColumn<String> baseArtifactId = GeneratedColumn<String>(
    'base_artifact_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES model_artifacts (id)',
    ),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    variantId,
    baseArtifactId,
    enabled,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'model_artifact_overrides';
  @override
  VerificationContext validateIntegrity(
    Insertable<ModelArtifactOverrideRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('variant_id')) {
      context.handle(
        _variantIdMeta,
        variantId.isAcceptableOrUnknown(data['variant_id']!, _variantIdMeta),
      );
    } else if (isInserting) {
      context.missing(_variantIdMeta);
    }
    if (data.containsKey('base_artifact_id')) {
      context.handle(
        _baseArtifactIdMeta,
        baseArtifactId.isAcceptableOrUnknown(
          data['base_artifact_id']!,
          _baseArtifactIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_baseArtifactIdMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {variantId, baseArtifactId},
  ];
  @override
  ModelArtifactOverrideRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ModelArtifactOverrideRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      variantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant_id'],
      )!,
      baseArtifactId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_artifact_id'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ModelArtifactOverridesTable createAlias(String alias) {
    return $ModelArtifactOverridesTable(attachedDatabase, alias);
  }
}

class ModelArtifactOverrideRow extends DataClass
    implements Insertable<ModelArtifactOverrideRow> {
  final String id;
  final String variantId;
  final String baseArtifactId;
  final bool enabled;
  final DateTime updatedAt;
  const ModelArtifactOverrideRow({
    required this.id,
    required this.variantId,
    required this.baseArtifactId,
    required this.enabled,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['variant_id'] = Variable<String>(variantId);
    map['base_artifact_id'] = Variable<String>(baseArtifactId);
    map['enabled'] = Variable<bool>(enabled);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ModelArtifactOverridesCompanion toCompanion(bool nullToAbsent) {
    return ModelArtifactOverridesCompanion(
      id: Value(id),
      variantId: Value(variantId),
      baseArtifactId: Value(baseArtifactId),
      enabled: Value(enabled),
      updatedAt: Value(updatedAt),
    );
  }

  factory ModelArtifactOverrideRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ModelArtifactOverrideRow(
      id: serializer.fromJson<String>(json['id']),
      variantId: serializer.fromJson<String>(json['variantId']),
      baseArtifactId: serializer.fromJson<String>(json['baseArtifactId']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'variantId': serializer.toJson<String>(variantId),
      'baseArtifactId': serializer.toJson<String>(baseArtifactId),
      'enabled': serializer.toJson<bool>(enabled),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ModelArtifactOverrideRow copyWith({
    String? id,
    String? variantId,
    String? baseArtifactId,
    bool? enabled,
    DateTime? updatedAt,
  }) => ModelArtifactOverrideRow(
    id: id ?? this.id,
    variantId: variantId ?? this.variantId,
    baseArtifactId: baseArtifactId ?? this.baseArtifactId,
    enabled: enabled ?? this.enabled,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ModelArtifactOverrideRow copyWithCompanion(
    ModelArtifactOverridesCompanion data,
  ) {
    return ModelArtifactOverrideRow(
      id: data.id.present ? data.id.value : this.id,
      variantId: data.variantId.present ? data.variantId.value : this.variantId,
      baseArtifactId: data.baseArtifactId.present
          ? data.baseArtifactId.value
          : this.baseArtifactId,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ModelArtifactOverrideRow(')
          ..write('id: $id, ')
          ..write('variantId: $variantId, ')
          ..write('baseArtifactId: $baseArtifactId, ')
          ..write('enabled: $enabled, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, variantId, baseArtifactId, enabled, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModelArtifactOverrideRow &&
          other.id == this.id &&
          other.variantId == this.variantId &&
          other.baseArtifactId == this.baseArtifactId &&
          other.enabled == this.enabled &&
          other.updatedAt == this.updatedAt);
}

class ModelArtifactOverridesCompanion
    extends UpdateCompanion<ModelArtifactOverrideRow> {
  final Value<String> id;
  final Value<String> variantId;
  final Value<String> baseArtifactId;
  final Value<bool> enabled;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ModelArtifactOverridesCompanion({
    this.id = const Value.absent(),
    this.variantId = const Value.absent(),
    this.baseArtifactId = const Value.absent(),
    this.enabled = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModelArtifactOverridesCompanion.insert({
    required String id,
    required String variantId,
    required String baseArtifactId,
    this.enabled = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       variantId = Value(variantId),
       baseArtifactId = Value(baseArtifactId),
       updatedAt = Value(updatedAt);
  static Insertable<ModelArtifactOverrideRow> custom({
    Expression<String>? id,
    Expression<String>? variantId,
    Expression<String>? baseArtifactId,
    Expression<bool>? enabled,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (variantId != null) 'variant_id': variantId,
      if (baseArtifactId != null) 'base_artifact_id': baseArtifactId,
      if (enabled != null) 'enabled': enabled,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModelArtifactOverridesCompanion copyWith({
    Value<String>? id,
    Value<String>? variantId,
    Value<String>? baseArtifactId,
    Value<bool>? enabled,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ModelArtifactOverridesCompanion(
      id: id ?? this.id,
      variantId: variantId ?? this.variantId,
      baseArtifactId: baseArtifactId ?? this.baseArtifactId,
      enabled: enabled ?? this.enabled,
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
    if (variantId.present) {
      map['variant_id'] = Variable<String>(variantId.value);
    }
    if (baseArtifactId.present) {
      map['base_artifact_id'] = Variable<String>(baseArtifactId.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModelArtifactOverridesCompanion(')
          ..write('id: $id, ')
          ..write('variantId: $variantId, ')
          ..write('baseArtifactId: $baseArtifactId, ')
          ..write('enabled: $enabled, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ModelSettingsTable extends ModelSettings
    with TableInfo<$ModelSettingsTable, ModelSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ModelSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modelIdMeta = const VerificationMeta(
    'modelId',
  );
  @override
  late final GeneratedColumn<String> modelId = GeneratedColumn<String>(
    'model_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES models (id)',
    ),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  @override
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _overridesJsonMeta = const VerificationMeta(
    'overridesJson',
  );
  @override
  late final GeneratedColumn<String> overridesJson = GeneratedColumn<String>(
    'overrides_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _maxThinkingTokensMeta = const VerificationMeta(
    'maxThinkingTokens',
  );
  @override
  late final GeneratedColumn<int> maxThinkingTokens = GeneratedColumn<int>(
    'max_thinking_tokens',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thinkingConfigJsonMeta =
      const VerificationMeta('thinkingConfigJson');
  @override
  late final GeneratedColumn<String> thinkingConfigJson =
      GeneratedColumn<String>(
        'thinking_config_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('{}'),
      );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    modelId,
    version,
    optionsJson,
    overridesJson,
    maxThinkingTokens,
    thinkingConfigJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'model_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ModelSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('model_id')) {
      context.handle(
        _modelIdMeta,
        modelId.isAcceptableOrUnknown(data['model_id']!, _modelIdMeta),
      );
    } else if (isInserting) {
      context.missing(_modelIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('overrides_json')) {
      context.handle(
        _overridesJsonMeta,
        overridesJson.isAcceptableOrUnknown(
          data['overrides_json']!,
          _overridesJsonMeta,
        ),
      );
    }
    if (data.containsKey('max_thinking_tokens')) {
      context.handle(
        _maxThinkingTokensMeta,
        maxThinkingTokens.isAcceptableOrUnknown(
          data['max_thinking_tokens']!,
          _maxThinkingTokensMeta,
        ),
      );
    }
    if (data.containsKey('thinking_config_json')) {
      context.handle(
        _thinkingConfigJsonMeta,
        thinkingConfigJson.isAcceptableOrUnknown(
          data['thinking_config_json']!,
          _thinkingConfigJsonMeta,
        ),
      );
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
  ModelSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ModelSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      modelId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      )!,
      overridesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}overrides_json'],
      )!,
      maxThinkingTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_thinking_tokens'],
      ),
      thinkingConfigJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}thinking_config_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ModelSettingsTable createAlias(String alias) {
    return $ModelSettingsTable(attachedDatabase, alias);
  }
}

class ModelSetting extends DataClass implements Insertable<ModelSetting> {
  final String id;
  final String modelId;
  final int version;
  final String optionsJson;
  final String overridesJson;
  final int? maxThinkingTokens;
  final String thinkingConfigJson;
  final DateTime updatedAt;
  const ModelSetting({
    required this.id,
    required this.modelId,
    required this.version,
    required this.optionsJson,
    required this.overridesJson,
    this.maxThinkingTokens,
    required this.thinkingConfigJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['model_id'] = Variable<String>(modelId);
    map['version'] = Variable<int>(version);
    map['options_json'] = Variable<String>(optionsJson);
    map['overrides_json'] = Variable<String>(overridesJson);
    if (!nullToAbsent || maxThinkingTokens != null) {
      map['max_thinking_tokens'] = Variable<int>(maxThinkingTokens);
    }
    map['thinking_config_json'] = Variable<String>(thinkingConfigJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ModelSettingsCompanion toCompanion(bool nullToAbsent) {
    return ModelSettingsCompanion(
      id: Value(id),
      modelId: Value(modelId),
      version: Value(version),
      optionsJson: Value(optionsJson),
      overridesJson: Value(overridesJson),
      maxThinkingTokens: maxThinkingTokens == null && nullToAbsent
          ? const Value.absent()
          : Value(maxThinkingTokens),
      thinkingConfigJson: Value(thinkingConfigJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory ModelSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ModelSetting(
      id: serializer.fromJson<String>(json['id']),
      modelId: serializer.fromJson<String>(json['modelId']),
      version: serializer.fromJson<int>(json['version']),
      optionsJson: serializer.fromJson<String>(json['optionsJson']),
      overridesJson: serializer.fromJson<String>(json['overridesJson']),
      maxThinkingTokens: serializer.fromJson<int?>(json['maxThinkingTokens']),
      thinkingConfigJson: serializer.fromJson<String>(
        json['thinkingConfigJson'],
      ),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'modelId': serializer.toJson<String>(modelId),
      'version': serializer.toJson<int>(version),
      'optionsJson': serializer.toJson<String>(optionsJson),
      'overridesJson': serializer.toJson<String>(overridesJson),
      'maxThinkingTokens': serializer.toJson<int?>(maxThinkingTokens),
      'thinkingConfigJson': serializer.toJson<String>(thinkingConfigJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ModelSetting copyWith({
    String? id,
    String? modelId,
    int? version,
    String? optionsJson,
    String? overridesJson,
    Value<int?> maxThinkingTokens = const Value.absent(),
    String? thinkingConfigJson,
    DateTime? updatedAt,
  }) => ModelSetting(
    id: id ?? this.id,
    modelId: modelId ?? this.modelId,
    version: version ?? this.version,
    optionsJson: optionsJson ?? this.optionsJson,
    overridesJson: overridesJson ?? this.overridesJson,
    maxThinkingTokens: maxThinkingTokens.present
        ? maxThinkingTokens.value
        : this.maxThinkingTokens,
    thinkingConfigJson: thinkingConfigJson ?? this.thinkingConfigJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ModelSetting copyWithCompanion(ModelSettingsCompanion data) {
    return ModelSetting(
      id: data.id.present ? data.id.value : this.id,
      modelId: data.modelId.present ? data.modelId.value : this.modelId,
      version: data.version.present ? data.version.value : this.version,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
      overridesJson: data.overridesJson.present
          ? data.overridesJson.value
          : this.overridesJson,
      maxThinkingTokens: data.maxThinkingTokens.present
          ? data.maxThinkingTokens.value
          : this.maxThinkingTokens,
      thinkingConfigJson: data.thinkingConfigJson.present
          ? data.thinkingConfigJson.value
          : this.thinkingConfigJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ModelSetting(')
          ..write('id: $id, ')
          ..write('modelId: $modelId, ')
          ..write('version: $version, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('overridesJson: $overridesJson, ')
          ..write('maxThinkingTokens: $maxThinkingTokens, ')
          ..write('thinkingConfigJson: $thinkingConfigJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    modelId,
    version,
    optionsJson,
    overridesJson,
    maxThinkingTokens,
    thinkingConfigJson,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ModelSetting &&
          other.id == this.id &&
          other.modelId == this.modelId &&
          other.version == this.version &&
          other.optionsJson == this.optionsJson &&
          other.overridesJson == this.overridesJson &&
          other.maxThinkingTokens == this.maxThinkingTokens &&
          other.thinkingConfigJson == this.thinkingConfigJson &&
          other.updatedAt == this.updatedAt);
}

class ModelSettingsCompanion extends UpdateCompanion<ModelSetting> {
  final Value<String> id;
  final Value<String> modelId;
  final Value<int> version;
  final Value<String> optionsJson;
  final Value<String> overridesJson;
  final Value<int?> maxThinkingTokens;
  final Value<String> thinkingConfigJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ModelSettingsCompanion({
    this.id = const Value.absent(),
    this.modelId = const Value.absent(),
    this.version = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.overridesJson = const Value.absent(),
    this.maxThinkingTokens = const Value.absent(),
    this.thinkingConfigJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ModelSettingsCompanion.insert({
    required String id,
    required String modelId,
    this.version = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.overridesJson = const Value.absent(),
    this.maxThinkingTokens = const Value.absent(),
    this.thinkingConfigJson = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       modelId = Value(modelId),
       updatedAt = Value(updatedAt);
  static Insertable<ModelSetting> custom({
    Expression<String>? id,
    Expression<String>? modelId,
    Expression<int>? version,
    Expression<String>? optionsJson,
    Expression<String>? overridesJson,
    Expression<int>? maxThinkingTokens,
    Expression<String>? thinkingConfigJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (modelId != null) 'model_id': modelId,
      if (version != null) 'version': version,
      if (optionsJson != null) 'options_json': optionsJson,
      if (overridesJson != null) 'overrides_json': overridesJson,
      if (maxThinkingTokens != null) 'max_thinking_tokens': maxThinkingTokens,
      if (thinkingConfigJson != null)
        'thinking_config_json': thinkingConfigJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ModelSettingsCompanion copyWith({
    Value<String>? id,
    Value<String>? modelId,
    Value<int>? version,
    Value<String>? optionsJson,
    Value<String>? overridesJson,
    Value<int?>? maxThinkingTokens,
    Value<String>? thinkingConfigJson,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ModelSettingsCompanion(
      id: id ?? this.id,
      modelId: modelId ?? this.modelId,
      version: version ?? this.version,
      optionsJson: optionsJson ?? this.optionsJson,
      overridesJson: overridesJson ?? this.overridesJson,
      maxThinkingTokens: maxThinkingTokens ?? this.maxThinkingTokens,
      thinkingConfigJson: thinkingConfigJson ?? this.thinkingConfigJson,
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
    if (modelId.present) {
      map['model_id'] = Variable<String>(modelId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (overridesJson.present) {
      map['overrides_json'] = Variable<String>(overridesJson.value);
    }
    if (maxThinkingTokens.present) {
      map['max_thinking_tokens'] = Variable<int>(maxThinkingTokens.value);
    }
    if (thinkingConfigJson.present) {
      map['thinking_config_json'] = Variable<String>(thinkingConfigJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ModelSettingsCompanion(')
          ..write('id: $id, ')
          ..write('modelId: $modelId, ')
          ..write('version: $version, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('overridesJson: $overridesJson, ')
          ..write('maxThinkingTokens: $maxThinkingTokens, ')
          ..write('thinkingConfigJson: $thinkingConfigJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomToolsTable extends CustomTools
    with TableInfo<$CustomToolsTable, CustomToolRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomToolsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parametersJsonMeta = const VerificationMeta(
    'parametersJson',
  );
  @override
  late final GeneratedColumn<String> parametersJson = GeneratedColumn<String>(
    'parameters_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _endpointOrActionMeta = const VerificationMeta(
    'endpointOrAction',
  );
  @override
  late final GeneratedColumn<String> endpointOrAction = GeneratedColumn<String>(
    'endpoint_or_action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    parametersJson,
    endpointOrAction,
    enabled,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_tools';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomToolRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('parameters_json')) {
      context.handle(
        _parametersJsonMeta,
        parametersJson.isAcceptableOrUnknown(
          data['parameters_json']!,
          _parametersJsonMeta,
        ),
      );
    }
    if (data.containsKey('endpoint_or_action')) {
      context.handle(
        _endpointOrActionMeta,
        endpointOrAction.isAcceptableOrUnknown(
          data['endpoint_or_action']!,
          _endpointOrActionMeta,
        ),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {name},
  ];
  @override
  CustomToolRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomToolRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      parametersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parameters_json'],
      )!,
      endpointOrAction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}endpoint_or_action'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $CustomToolsTable createAlias(String alias) {
    return $CustomToolsTable(attachedDatabase, alias);
  }
}

class CustomToolRow extends DataClass implements Insertable<CustomToolRow> {
  final String id;
  final String name;
  final String description;
  final String parametersJson;
  final String endpointOrAction;
  final bool enabled;
  final DateTime createdAt;
  final DateTime updatedAt;
  const CustomToolRow({
    required this.id,
    required this.name,
    required this.description,
    required this.parametersJson,
    required this.endpointOrAction,
    required this.enabled,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['parameters_json'] = Variable<String>(parametersJson);
    map['endpoint_or_action'] = Variable<String>(endpointOrAction);
    map['enabled'] = Variable<bool>(enabled);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  CustomToolsCompanion toCompanion(bool nullToAbsent) {
    return CustomToolsCompanion(
      id: Value(id),
      name: Value(name),
      description: Value(description),
      parametersJson: Value(parametersJson),
      endpointOrAction: Value(endpointOrAction),
      enabled: Value(enabled),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory CustomToolRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomToolRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      parametersJson: serializer.fromJson<String>(json['parametersJson']),
      endpointOrAction: serializer.fromJson<String>(json['endpointOrAction']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'parametersJson': serializer.toJson<String>(parametersJson),
      'endpointOrAction': serializer.toJson<String>(endpointOrAction),
      'enabled': serializer.toJson<bool>(enabled),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  CustomToolRow copyWith({
    String? id,
    String? name,
    String? description,
    String? parametersJson,
    String? endpointOrAction,
    bool? enabled,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => CustomToolRow(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    parametersJson: parametersJson ?? this.parametersJson,
    endpointOrAction: endpointOrAction ?? this.endpointOrAction,
    enabled: enabled ?? this.enabled,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  CustomToolRow copyWithCompanion(CustomToolsCompanion data) {
    return CustomToolRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      parametersJson: data.parametersJson.present
          ? data.parametersJson.value
          : this.parametersJson,
      endpointOrAction: data.endpointOrAction.present
          ? data.endpointOrAction.value
          : this.endpointOrAction,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomToolRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('parametersJson: $parametersJson, ')
          ..write('endpointOrAction: $endpointOrAction, ')
          ..write('enabled: $enabled, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    parametersJson,
    endpointOrAction,
    enabled,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomToolRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.parametersJson == this.parametersJson &&
          other.endpointOrAction == this.endpointOrAction &&
          other.enabled == this.enabled &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CustomToolsCompanion extends UpdateCompanion<CustomToolRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> description;
  final Value<String> parametersJson;
  final Value<String> endpointOrAction;
  final Value<bool> enabled;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const CustomToolsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.parametersJson = const Value.absent(),
    this.endpointOrAction = const Value.absent(),
    this.enabled = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomToolsCompanion.insert({
    required String id,
    required String name,
    required String description,
    this.parametersJson = const Value.absent(),
    this.endpointOrAction = const Value.absent(),
    this.enabled = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       description = Value(description),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<CustomToolRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? parametersJson,
    Expression<String>? endpointOrAction,
    Expression<bool>? enabled,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (parametersJson != null) 'parameters_json': parametersJson,
      if (endpointOrAction != null) 'endpoint_or_action': endpointOrAction,
      if (enabled != null) 'enabled': enabled,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomToolsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? description,
    Value<String>? parametersJson,
    Value<String>? endpointOrAction,
    Value<bool>? enabled,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return CustomToolsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      parametersJson: parametersJson ?? this.parametersJson,
      endpointOrAction: endpointOrAction ?? this.endpointOrAction,
      enabled: enabled ?? this.enabled,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (parametersJson.present) {
      map['parameters_json'] = Variable<String>(parametersJson.value);
    }
    if (endpointOrAction.present) {
      map['endpoint_or_action'] = Variable<String>(endpointOrAction.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomToolsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('parametersJson: $parametersJson, ')
          ..write('endpointOrAction: $endpointOrAction, ')
          ..write('enabled: $enabled, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ToolsTable extends Tools with TableInfo<$ToolsTable, ToolRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ToolsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parametersJsonMeta = const VerificationMeta(
    'parametersJson',
  );
  @override
  late final GeneratedColumn<String> parametersJson = GeneratedColumn<String>(
    'parameters_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _commonCommandsJsonMeta =
      const VerificationMeta('commonCommandsJson');
  @override
  late final GeneratedColumn<String> commonCommandsJson =
      GeneratedColumn<String>(
        'common_commands_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _isAbstractMeta = const VerificationMeta(
    'isAbstract',
  );
  @override
  late final GeneratedColumn<bool> isAbstract = GeneratedColumn<bool>(
    'is_abstract',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_abstract" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isInternalMeta = const VerificationMeta(
    'isInternal',
  );
  @override
  late final GeneratedColumn<bool> isInternal = GeneratedColumn<bool>(
    'is_internal',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_internal" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _regexPatternMeta = const VerificationMeta(
    'regexPattern',
  );
  @override
  late final GeneratedColumn<String> regexPattern = GeneratedColumn<String>(
    'regex_pattern',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actionTypeMeta = const VerificationMeta(
    'actionType',
  );
  @override
  late final GeneratedColumn<String> actionType = GeneratedColumn<String>(
    'action_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('native'),
  );
  static const VerificationMeta _actionConfigJsonMeta = const VerificationMeta(
    'actionConfigJson',
  );
  @override
  late final GeneratedColumn<String> actionConfigJson = GeneratedColumn<String>(
    'action_config_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _embeddingContentHashMeta =
      const VerificationMeta('embeddingContentHash');
  @override
  late final GeneratedColumn<String> embeddingContentHash =
      GeneratedColumn<String>(
        'embedding_content_hash',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _runningStatusMeta = const VerificationMeta(
    'runningStatus',
  );
  @override
  late final GeneratedColumn<String> runningStatus = GeneratedColumn<String>(
    'running_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _completedStatusMeta = const VerificationMeta(
    'completedStatus',
  );
  @override
  late final GeneratedColumn<String> completedStatus = GeneratedColumn<String>(
    'completed_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    description,
    parametersJson,
    commonCommandsJson,
    isAbstract,
    isBuiltIn,
    isInternal,
    enabled,
    regexPattern,
    actionType,
    actionConfigJson,
    embeddingContentHash,
    runningStatus,
    completedStatus,
    priority,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tools';
  @override
  VerificationContext validateIntegrity(
    Insertable<ToolRow> instance, {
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
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_descriptionMeta);
    }
    if (data.containsKey('parameters_json')) {
      context.handle(
        _parametersJsonMeta,
        parametersJson.isAcceptableOrUnknown(
          data['parameters_json']!,
          _parametersJsonMeta,
        ),
      );
    }
    if (data.containsKey('common_commands_json')) {
      context.handle(
        _commonCommandsJsonMeta,
        commonCommandsJson.isAcceptableOrUnknown(
          data['common_commands_json']!,
          _commonCommandsJsonMeta,
        ),
      );
    }
    if (data.containsKey('is_abstract')) {
      context.handle(
        _isAbstractMeta,
        isAbstract.isAcceptableOrUnknown(data['is_abstract']!, _isAbstractMeta),
      );
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    if (data.containsKey('is_internal')) {
      context.handle(
        _isInternalMeta,
        isInternal.isAcceptableOrUnknown(data['is_internal']!, _isInternalMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('regex_pattern')) {
      context.handle(
        _regexPatternMeta,
        regexPattern.isAcceptableOrUnknown(
          data['regex_pattern']!,
          _regexPatternMeta,
        ),
      );
    }
    if (data.containsKey('action_type')) {
      context.handle(
        _actionTypeMeta,
        actionType.isAcceptableOrUnknown(data['action_type']!, _actionTypeMeta),
      );
    }
    if (data.containsKey('action_config_json')) {
      context.handle(
        _actionConfigJsonMeta,
        actionConfigJson.isAcceptableOrUnknown(
          data['action_config_json']!,
          _actionConfigJsonMeta,
        ),
      );
    }
    if (data.containsKey('embedding_content_hash')) {
      context.handle(
        _embeddingContentHashMeta,
        embeddingContentHash.isAcceptableOrUnknown(
          data['embedding_content_hash']!,
          _embeddingContentHashMeta,
        ),
      );
    }
    if (data.containsKey('running_status')) {
      context.handle(
        _runningStatusMeta,
        runningStatus.isAcceptableOrUnknown(
          data['running_status']!,
          _runningStatusMeta,
        ),
      );
    }
    if (data.containsKey('completed_status')) {
      context.handle(
        _completedStatusMeta,
        completedStatus.isAcceptableOrUnknown(
          data['completed_status']!,
          _completedStatusMeta,
        ),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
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
  ToolRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ToolRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      parametersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parameters_json'],
      )!,
      commonCommandsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}common_commands_json'],
      )!,
      isAbstract: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_abstract'],
      )!,
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
      isInternal: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_internal'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      regexPattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}regex_pattern'],
      ),
      actionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_type'],
      )!,
      actionConfigJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_config_json'],
      ),
      embeddingContentHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}embedding_content_hash'],
      ),
      runningStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}running_status'],
      ),
      completedStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}completed_status'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ToolsTable createAlias(String alias) {
    return $ToolsTable(attachedDatabase, alias);
  }
}

class ToolRow extends DataClass implements Insertable<ToolRow> {
  final String id;
  final String displayName;
  final String description;
  final String parametersJson;
  final String commonCommandsJson;
  final bool isAbstract;
  final bool isBuiltIn;
  final bool isInternal;
  final bool enabled;
  final String? regexPattern;
  final String actionType;
  final String? actionConfigJson;
  final String? embeddingContentHash;
  final String? runningStatus;
  final String? completedStatus;
  final int priority;
  final DateTime createdAt;
  final DateTime updatedAt;
  const ToolRow({
    required this.id,
    required this.displayName,
    required this.description,
    required this.parametersJson,
    required this.commonCommandsJson,
    required this.isAbstract,
    required this.isBuiltIn,
    required this.isInternal,
    required this.enabled,
    this.regexPattern,
    required this.actionType,
    this.actionConfigJson,
    this.embeddingContentHash,
    this.runningStatus,
    this.completedStatus,
    required this.priority,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['description'] = Variable<String>(description);
    map['parameters_json'] = Variable<String>(parametersJson);
    map['common_commands_json'] = Variable<String>(commonCommandsJson);
    map['is_abstract'] = Variable<bool>(isAbstract);
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    map['is_internal'] = Variable<bool>(isInternal);
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || regexPattern != null) {
      map['regex_pattern'] = Variable<String>(regexPattern);
    }
    map['action_type'] = Variable<String>(actionType);
    if (!nullToAbsent || actionConfigJson != null) {
      map['action_config_json'] = Variable<String>(actionConfigJson);
    }
    if (!nullToAbsent || embeddingContentHash != null) {
      map['embedding_content_hash'] = Variable<String>(embeddingContentHash);
    }
    if (!nullToAbsent || runningStatus != null) {
      map['running_status'] = Variable<String>(runningStatus);
    }
    if (!nullToAbsent || completedStatus != null) {
      map['completed_status'] = Variable<String>(completedStatus);
    }
    map['priority'] = Variable<int>(priority);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ToolsCompanion toCompanion(bool nullToAbsent) {
    return ToolsCompanion(
      id: Value(id),
      displayName: Value(displayName),
      description: Value(description),
      parametersJson: Value(parametersJson),
      commonCommandsJson: Value(commonCommandsJson),
      isAbstract: Value(isAbstract),
      isBuiltIn: Value(isBuiltIn),
      isInternal: Value(isInternal),
      enabled: Value(enabled),
      regexPattern: regexPattern == null && nullToAbsent
          ? const Value.absent()
          : Value(regexPattern),
      actionType: Value(actionType),
      actionConfigJson: actionConfigJson == null && nullToAbsent
          ? const Value.absent()
          : Value(actionConfigJson),
      embeddingContentHash: embeddingContentHash == null && nullToAbsent
          ? const Value.absent()
          : Value(embeddingContentHash),
      runningStatus: runningStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(runningStatus),
      completedStatus: completedStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(completedStatus),
      priority: Value(priority),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ToolRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ToolRow(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['displayName']),
      description: serializer.fromJson<String>(json['description']),
      parametersJson: serializer.fromJson<String>(json['parametersJson']),
      commonCommandsJson: serializer.fromJson<String>(
        json['commonCommandsJson'],
      ),
      isAbstract: serializer.fromJson<bool>(json['isAbstract']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
      isInternal: serializer.fromJson<bool>(json['isInternal']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      regexPattern: serializer.fromJson<String?>(json['regexPattern']),
      actionType: serializer.fromJson<String>(json['actionType']),
      actionConfigJson: serializer.fromJson<String?>(json['actionConfigJson']),
      embeddingContentHash: serializer.fromJson<String?>(
        json['embeddingContentHash'],
      ),
      runningStatus: serializer.fromJson<String?>(json['runningStatus']),
      completedStatus: serializer.fromJson<String?>(json['completedStatus']),
      priority: serializer.fromJson<int>(json['priority']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'displayName': serializer.toJson<String>(displayName),
      'description': serializer.toJson<String>(description),
      'parametersJson': serializer.toJson<String>(parametersJson),
      'commonCommandsJson': serializer.toJson<String>(commonCommandsJson),
      'isAbstract': serializer.toJson<bool>(isAbstract),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
      'isInternal': serializer.toJson<bool>(isInternal),
      'enabled': serializer.toJson<bool>(enabled),
      'regexPattern': serializer.toJson<String?>(regexPattern),
      'actionType': serializer.toJson<String>(actionType),
      'actionConfigJson': serializer.toJson<String?>(actionConfigJson),
      'embeddingContentHash': serializer.toJson<String?>(embeddingContentHash),
      'runningStatus': serializer.toJson<String?>(runningStatus),
      'completedStatus': serializer.toJson<String?>(completedStatus),
      'priority': serializer.toJson<int>(priority),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ToolRow copyWith({
    String? id,
    String? displayName,
    String? description,
    String? parametersJson,
    String? commonCommandsJson,
    bool? isAbstract,
    bool? isBuiltIn,
    bool? isInternal,
    bool? enabled,
    Value<String?> regexPattern = const Value.absent(),
    String? actionType,
    Value<String?> actionConfigJson = const Value.absent(),
    Value<String?> embeddingContentHash = const Value.absent(),
    Value<String?> runningStatus = const Value.absent(),
    Value<String?> completedStatus = const Value.absent(),
    int? priority,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => ToolRow(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    description: description ?? this.description,
    parametersJson: parametersJson ?? this.parametersJson,
    commonCommandsJson: commonCommandsJson ?? this.commonCommandsJson,
    isAbstract: isAbstract ?? this.isAbstract,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    isInternal: isInternal ?? this.isInternal,
    enabled: enabled ?? this.enabled,
    regexPattern: regexPattern.present ? regexPattern.value : this.regexPattern,
    actionType: actionType ?? this.actionType,
    actionConfigJson: actionConfigJson.present
        ? actionConfigJson.value
        : this.actionConfigJson,
    embeddingContentHash: embeddingContentHash.present
        ? embeddingContentHash.value
        : this.embeddingContentHash,
    runningStatus: runningStatus.present
        ? runningStatus.value
        : this.runningStatus,
    completedStatus: completedStatus.present
        ? completedStatus.value
        : this.completedStatus,
    priority: priority ?? this.priority,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ToolRow copyWithCompanion(ToolsCompanion data) {
    return ToolRow(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      description: data.description.present
          ? data.description.value
          : this.description,
      parametersJson: data.parametersJson.present
          ? data.parametersJson.value
          : this.parametersJson,
      commonCommandsJson: data.commonCommandsJson.present
          ? data.commonCommandsJson.value
          : this.commonCommandsJson,
      isAbstract: data.isAbstract.present
          ? data.isAbstract.value
          : this.isAbstract,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
      isInternal: data.isInternal.present
          ? data.isInternal.value
          : this.isInternal,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      regexPattern: data.regexPattern.present
          ? data.regexPattern.value
          : this.regexPattern,
      actionType: data.actionType.present
          ? data.actionType.value
          : this.actionType,
      actionConfigJson: data.actionConfigJson.present
          ? data.actionConfigJson.value
          : this.actionConfigJson,
      embeddingContentHash: data.embeddingContentHash.present
          ? data.embeddingContentHash.value
          : this.embeddingContentHash,
      runningStatus: data.runningStatus.present
          ? data.runningStatus.value
          : this.runningStatus,
      completedStatus: data.completedStatus.present
          ? data.completedStatus.value
          : this.completedStatus,
      priority: data.priority.present ? data.priority.value : this.priority,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ToolRow(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('description: $description, ')
          ..write('parametersJson: $parametersJson, ')
          ..write('commonCommandsJson: $commonCommandsJson, ')
          ..write('isAbstract: $isAbstract, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('isInternal: $isInternal, ')
          ..write('enabled: $enabled, ')
          ..write('regexPattern: $regexPattern, ')
          ..write('actionType: $actionType, ')
          ..write('actionConfigJson: $actionConfigJson, ')
          ..write('embeddingContentHash: $embeddingContentHash, ')
          ..write('runningStatus: $runningStatus, ')
          ..write('completedStatus: $completedStatus, ')
          ..write('priority: $priority, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    description,
    parametersJson,
    commonCommandsJson,
    isAbstract,
    isBuiltIn,
    isInternal,
    enabled,
    regexPattern,
    actionType,
    actionConfigJson,
    embeddingContentHash,
    runningStatus,
    completedStatus,
    priority,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ToolRow &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.description == this.description &&
          other.parametersJson == this.parametersJson &&
          other.commonCommandsJson == this.commonCommandsJson &&
          other.isAbstract == this.isAbstract &&
          other.isBuiltIn == this.isBuiltIn &&
          other.isInternal == this.isInternal &&
          other.enabled == this.enabled &&
          other.regexPattern == this.regexPattern &&
          other.actionType == this.actionType &&
          other.actionConfigJson == this.actionConfigJson &&
          other.embeddingContentHash == this.embeddingContentHash &&
          other.runningStatus == this.runningStatus &&
          other.completedStatus == this.completedStatus &&
          other.priority == this.priority &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ToolsCompanion extends UpdateCompanion<ToolRow> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> description;
  final Value<String> parametersJson;
  final Value<String> commonCommandsJson;
  final Value<bool> isAbstract;
  final Value<bool> isBuiltIn;
  final Value<bool> isInternal;
  final Value<bool> enabled;
  final Value<String?> regexPattern;
  final Value<String> actionType;
  final Value<String?> actionConfigJson;
  final Value<String?> embeddingContentHash;
  final Value<String?> runningStatus;
  final Value<String?> completedStatus;
  final Value<int> priority;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ToolsCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.description = const Value.absent(),
    this.parametersJson = const Value.absent(),
    this.commonCommandsJson = const Value.absent(),
    this.isAbstract = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.isInternal = const Value.absent(),
    this.enabled = const Value.absent(),
    this.regexPattern = const Value.absent(),
    this.actionType = const Value.absent(),
    this.actionConfigJson = const Value.absent(),
    this.embeddingContentHash = const Value.absent(),
    this.runningStatus = const Value.absent(),
    this.completedStatus = const Value.absent(),
    this.priority = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ToolsCompanion.insert({
    required String id,
    required String displayName,
    required String description,
    this.parametersJson = const Value.absent(),
    this.commonCommandsJson = const Value.absent(),
    this.isAbstract = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.isInternal = const Value.absent(),
    this.enabled = const Value.absent(),
    this.regexPattern = const Value.absent(),
    this.actionType = const Value.absent(),
    this.actionConfigJson = const Value.absent(),
    this.embeddingContentHash = const Value.absent(),
    this.runningStatus = const Value.absent(),
    this.completedStatus = const Value.absent(),
    this.priority = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       description = Value(description),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ToolRow> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? description,
    Expression<String>? parametersJson,
    Expression<String>? commonCommandsJson,
    Expression<bool>? isAbstract,
    Expression<bool>? isBuiltIn,
    Expression<bool>? isInternal,
    Expression<bool>? enabled,
    Expression<String>? regexPattern,
    Expression<String>? actionType,
    Expression<String>? actionConfigJson,
    Expression<String>? embeddingContentHash,
    Expression<String>? runningStatus,
    Expression<String>? completedStatus,
    Expression<int>? priority,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (description != null) 'description': description,
      if (parametersJson != null) 'parameters_json': parametersJson,
      if (commonCommandsJson != null)
        'common_commands_json': commonCommandsJson,
      if (isAbstract != null) 'is_abstract': isAbstract,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
      if (isInternal != null) 'is_internal': isInternal,
      if (enabled != null) 'enabled': enabled,
      if (regexPattern != null) 'regex_pattern': regexPattern,
      if (actionType != null) 'action_type': actionType,
      if (actionConfigJson != null) 'action_config_json': actionConfigJson,
      if (embeddingContentHash != null)
        'embedding_content_hash': embeddingContentHash,
      if (runningStatus != null) 'running_status': runningStatus,
      if (completedStatus != null) 'completed_status': completedStatus,
      if (priority != null) 'priority': priority,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ToolsCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String>? description,
    Value<String>? parametersJson,
    Value<String>? commonCommandsJson,
    Value<bool>? isAbstract,
    Value<bool>? isBuiltIn,
    Value<bool>? isInternal,
    Value<bool>? enabled,
    Value<String?>? regexPattern,
    Value<String>? actionType,
    Value<String?>? actionConfigJson,
    Value<String?>? embeddingContentHash,
    Value<String?>? runningStatus,
    Value<String?>? completedStatus,
    Value<int>? priority,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return ToolsCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      description: description ?? this.description,
      parametersJson: parametersJson ?? this.parametersJson,
      commonCommandsJson: commonCommandsJson ?? this.commonCommandsJson,
      isAbstract: isAbstract ?? this.isAbstract,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      isInternal: isInternal ?? this.isInternal,
      enabled: enabled ?? this.enabled,
      regexPattern: regexPattern ?? this.regexPattern,
      actionType: actionType ?? this.actionType,
      actionConfigJson: actionConfigJson ?? this.actionConfigJson,
      embeddingContentHash: embeddingContentHash ?? this.embeddingContentHash,
      runningStatus: runningStatus ?? this.runningStatus,
      completedStatus: completedStatus ?? this.completedStatus,
      priority: priority ?? this.priority,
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
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (parametersJson.present) {
      map['parameters_json'] = Variable<String>(parametersJson.value);
    }
    if (commonCommandsJson.present) {
      map['common_commands_json'] = Variable<String>(commonCommandsJson.value);
    }
    if (isAbstract.present) {
      map['is_abstract'] = Variable<bool>(isAbstract.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    if (isInternal.present) {
      map['is_internal'] = Variable<bool>(isInternal.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (regexPattern.present) {
      map['regex_pattern'] = Variable<String>(regexPattern.value);
    }
    if (actionType.present) {
      map['action_type'] = Variable<String>(actionType.value);
    }
    if (actionConfigJson.present) {
      map['action_config_json'] = Variable<String>(actionConfigJson.value);
    }
    if (embeddingContentHash.present) {
      map['embedding_content_hash'] = Variable<String>(
        embeddingContentHash.value,
      );
    }
    if (runningStatus.present) {
      map['running_status'] = Variable<String>(runningStatus.value);
    }
    if (completedStatus.present) {
      map['completed_status'] = Variable<String>(completedStatus.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ToolsCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('description: $description, ')
          ..write('parametersJson: $parametersJson, ')
          ..write('commonCommandsJson: $commonCommandsJson, ')
          ..write('isAbstract: $isAbstract, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('isInternal: $isInternal, ')
          ..write('enabled: $enabled, ')
          ..write('regexPattern: $regexPattern, ')
          ..write('actionType: $actionType, ')
          ..write('actionConfigJson: $actionConfigJson, ')
          ..write('embeddingContentHash: $embeddingContentHash, ')
          ..write('runningStatus: $runningStatus, ')
          ..write('completedStatus: $completedStatus, ')
          ..write('priority: $priority, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ChatSessionsTable chatSessions = $ChatSessionsTable(this);
  late final $ChatEntriesTable chatEntries = $ChatEntriesTable(this);
  late final $ActionPreferencesTable actionPreferences =
      $ActionPreferencesTable(this);
  late final $ProvidersTable providers = $ProvidersTable(this);
  late final $ModelsTable models = $ModelsTable(this);
  late final $ModelArtifactsTable modelArtifacts = $ModelArtifactsTable(this);
  late final $ModelArtifactOverridesTable modelArtifactOverrides =
      $ModelArtifactOverridesTable(this);
  late final $ModelSettingsTable modelSettings = $ModelSettingsTable(this);
  late final $CustomToolsTable customTools = $CustomToolsTable(this);
  late final $ToolsTable tools = $ToolsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    chatSessions,
    chatEntries,
    actionPreferences,
    providers,
    models,
    modelArtifacts,
    modelArtifactOverrides,
    modelSettings,
    customTools,
    tools,
  ];
}

typedef $$ChatSessionsTableCreateCompanionBuilder =
    ChatSessionsCompanion Function({
      required String id,
      required String title,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<bool> pinned,
      Value<bool> archived,
      Value<int> rowid,
    });
typedef $$ChatSessionsTableUpdateCompanionBuilder =
    ChatSessionsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<bool> pinned,
      Value<bool> archived,
      Value<int> rowid,
    });

class $$ChatSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $ChatSessionsTable> {
  $$ChatSessionsTableFilterComposer({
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

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ChatSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ChatSessionsTable> {
  $$ChatSessionsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pinned => $composableBuilder(
    column: $table.pinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get archived => $composableBuilder(
    column: $table.archived,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChatSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChatSessionsTable> {
  $$ChatSessionsTableAnnotationComposer({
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

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get pinned =>
      $composableBuilder(column: $table.pinned, builder: (column) => column);

  GeneratedColumn<bool> get archived =>
      $composableBuilder(column: $table.archived, builder: (column) => column);
}

class $$ChatSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChatSessionsTable,
          SessionRow,
          $$ChatSessionsTableFilterComposer,
          $$ChatSessionsTableOrderingComposer,
          $$ChatSessionsTableAnnotationComposer,
          $$ChatSessionsTableCreateCompanionBuilder,
          $$ChatSessionsTableUpdateCompanionBuilder,
          (
            SessionRow,
            BaseReferences<_$AppDatabase, $ChatSessionsTable, SessionRow>,
          ),
          SessionRow,
          PrefetchHooks Function()
        > {
  $$ChatSessionsTableTableManager(_$AppDatabase db, $ChatSessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<bool> pinned = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatSessionsCompanion(
                id: id,
                title: title,
                createdAt: createdAt,
                updatedAt: updatedAt,
                pinned: pinned,
                archived: archived,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<bool> pinned = const Value.absent(),
                Value<bool> archived = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatSessionsCompanion.insert(
                id: id,
                title: title,
                createdAt: createdAt,
                updatedAt: updatedAt,
                pinned: pinned,
                archived: archived,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatSessionsTable, SessionRow>(table),
                  BaseReferences<_$AppDatabase, $ChatSessionsTable, SessionRow>(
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

typedef $$ChatSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChatSessionsTable,
      SessionRow,
      $$ChatSessionsTableFilterComposer,
      $$ChatSessionsTableOrderingComposer,
      $$ChatSessionsTableAnnotationComposer,
      $$ChatSessionsTableCreateCompanionBuilder,
      $$ChatSessionsTableUpdateCompanionBuilder,
      (
        SessionRow,
        BaseReferences<_$AppDatabase, $ChatSessionsTable, SessionRow>,
      ),
      SessionRow,
      PrefetchHooks Function()
    >;
typedef $$ChatEntriesTableCreateCompanionBuilder =
    ChatEntriesCompanion Function({
      required String id,
      Value<String> sessionId,
      required String role,
      required String content,
      required DateTime createdAt,
      Value<String> attachmentsJson,
      Value<String> segmentsJson,
      Value<int> rowid,
    });
typedef $$ChatEntriesTableUpdateCompanionBuilder =
    ChatEntriesCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String> role,
      Value<String> content,
      Value<DateTime> createdAt,
      Value<String> attachmentsJson,
      Value<String> segmentsJson,
      Value<int> rowid,
    });

class $$ChatEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $ChatEntriesTable> {
  $$ChatEntriesTableFilterComposer({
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

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get segmentsJson => $composableBuilder(
    column: $table.segmentsJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ChatEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $ChatEntriesTable> {
  $$ChatEntriesTableOrderingComposer({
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

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get segmentsJson => $composableBuilder(
    column: $table.segmentsJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ChatEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ChatEntriesTable> {
  $$ChatEntriesTableAnnotationComposer({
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

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get attachmentsJson => $composableBuilder(
    column: $table.attachmentsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get segmentsJson => $composableBuilder(
    column: $table.segmentsJson,
    builder: (column) => column,
  );
}

class $$ChatEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChatEntriesTable,
          ChatEntry,
          $$ChatEntriesTableFilterComposer,
          $$ChatEntriesTableOrderingComposer,
          $$ChatEntriesTableAnnotationComposer,
          $$ChatEntriesTableCreateCompanionBuilder,
          $$ChatEntriesTableUpdateCompanionBuilder,
          (
            ChatEntry,
            BaseReferences<_$AppDatabase, $ChatEntriesTable, ChatEntry>,
          ),
          ChatEntry,
          PrefetchHooks Function()
        > {
  $$ChatEntriesTableTableManager(_$AppDatabase db, $ChatEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ChatEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ChatEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChatEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> attachmentsJson = const Value.absent(),
                Value<String> segmentsJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatEntriesCompanion(
                id: id,
                sessionId: sessionId,
                role: role,
                content: content,
                createdAt: createdAt,
                attachmentsJson: attachmentsJson,
                segmentsJson: segmentsJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> sessionId = const Value.absent(),
                required String role,
                required String content,
                required DateTime createdAt,
                Value<String> attachmentsJson = const Value.absent(),
                Value<String> segmentsJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChatEntriesCompanion.insert(
                id: id,
                sessionId: sessionId,
                role: role,
                content: content,
                createdAt: createdAt,
                attachmentsJson: attachmentsJson,
                segmentsJson: segmentsJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChatEntriesTable, ChatEntry>(table),
                  BaseReferences<_$AppDatabase, $ChatEntriesTable, ChatEntry>(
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

typedef $$ChatEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChatEntriesTable,
      ChatEntry,
      $$ChatEntriesTableFilterComposer,
      $$ChatEntriesTableOrderingComposer,
      $$ChatEntriesTableAnnotationComposer,
      $$ChatEntriesTableCreateCompanionBuilder,
      $$ChatEntriesTableUpdateCompanionBuilder,
      (ChatEntry, BaseReferences<_$AppDatabase, $ChatEntriesTable, ChatEntry>),
      ChatEntry,
      PrefetchHooks Function()
    >;
typedef $$ActionPreferencesTableCreateCompanionBuilder =
    ActionPreferencesCompanion Function({
      required String actionKey,
      required String value,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ActionPreferencesTableUpdateCompanionBuilder =
    ActionPreferencesCompanion Function({
      Value<String> actionKey,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$ActionPreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $ActionPreferencesTable> {
  $$ActionPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get actionKey => $composableBuilder(
    column: $table.actionKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActionPreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $ActionPreferencesTable> {
  $$ActionPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get actionKey => $composableBuilder(
    column: $table.actionKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActionPreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActionPreferencesTable> {
  $$ActionPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get actionKey =>
      $composableBuilder(column: $table.actionKey, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ActionPreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActionPreferencesTable,
          ActionPreferenceRow,
          $$ActionPreferencesTableFilterComposer,
          $$ActionPreferencesTableOrderingComposer,
          $$ActionPreferencesTableAnnotationComposer,
          $$ActionPreferencesTableCreateCompanionBuilder,
          $$ActionPreferencesTableUpdateCompanionBuilder,
          (
            ActionPreferenceRow,
            BaseReferences<
              _$AppDatabase,
              $ActionPreferencesTable,
              ActionPreferenceRow
            >,
          ),
          ActionPreferenceRow,
          PrefetchHooks Function()
        > {
  $$ActionPreferencesTableTableManager(
    _$AppDatabase db,
    $ActionPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActionPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActionPreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActionPreferencesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> actionKey = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActionPreferencesCompanion(
                actionKey: actionKey,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String actionKey,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ActionPreferencesCompanion.insert(
                actionKey: actionKey,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActionPreferencesTable, ActionPreferenceRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $ActionPreferencesTable,
                    ActionPreferenceRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActionPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActionPreferencesTable,
      ActionPreferenceRow,
      $$ActionPreferencesTableFilterComposer,
      $$ActionPreferencesTableOrderingComposer,
      $$ActionPreferencesTableAnnotationComposer,
      $$ActionPreferencesTableCreateCompanionBuilder,
      $$ActionPreferencesTableUpdateCompanionBuilder,
      (
        ActionPreferenceRow,
        BaseReferences<
          _$AppDatabase,
          $ActionPreferencesTable,
          ActionPreferenceRow
        >,
      ),
      ActionPreferenceRow,
      PrefetchHooks Function()
    >;
typedef $$ProvidersTableCreateCompanionBuilder = ProvidersCompanion Function({
  required String id,
  required String alias,
  Value<String?> baseUrl,
  Value<String?> apiKey,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$ProvidersTableUpdateCompanionBuilder = ProvidersCompanion Function({
  Value<String> id,
  Value<String> alias,
  Value<String?> baseUrl,
  Value<String?> apiKey,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$ProvidersTableReferences
    extends BaseReferences<_$AppDatabase, $ProvidersTable, ProviderRow> {
  $$ProvidersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ModelsTable, List<Model>> _modelsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.models,
    aliasName: 'providers__id__models__provider_id',
  );

  $$ModelsTableProcessedTableManager get modelsRefs {
    final manager = $$ModelsTableTableManager(
      $_db,
      $_db.models,
    ).filter((f) => f.providerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_modelsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProvidersTableFilterComposer
    extends Composer<_$AppDatabase, $ProvidersTable> {
  $$ProvidersTableFilterComposer({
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

  ColumnFilters<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get apiKey => $composableBuilder(
    column: $table.apiKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> modelsRefs(
    Expression<bool> Function($$ModelsTableFilterComposer f) f,
  ) {
    final $$ModelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.providerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableFilterComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProvidersTableOrderingComposer
    extends Composer<_$AppDatabase, $ProvidersTable> {
  $$ProvidersTableOrderingComposer({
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

  ColumnOrderings<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get apiKey => $composableBuilder(
    column: $table.apiKey,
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

class $$ProvidersTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProvidersTable> {
  $$ProvidersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<String> get apiKey =>
      $composableBuilder(column: $table.apiKey, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> modelsRefs<T extends Object>(
    Expression<T> Function($$ModelsTableAnnotationComposer a) f,
  ) {
    final $$ModelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.providerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableAnnotationComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProvidersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProvidersTable,
          ProviderRow,
          $$ProvidersTableFilterComposer,
          $$ProvidersTableOrderingComposer,
          $$ProvidersTableAnnotationComposer,
          $$ProvidersTableCreateCompanionBuilder,
          $$ProvidersTableUpdateCompanionBuilder,
          (ProviderRow, $$ProvidersTableReferences),
          ProviderRow,
          PrefetchHooks Function({bool modelsRefs})
        > {
  $$ProvidersTableTableManager(_$AppDatabase db, $ProvidersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProvidersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProvidersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProvidersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> alias = const Value.absent(),
                Value<String?> baseUrl = const Value.absent(),
                Value<String?> apiKey = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProvidersCompanion(
                id: id,
                alias: alias,
                baseUrl: baseUrl,
                apiKey: apiKey,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String alias,
                Value<String?> baseUrl = const Value.absent(),
                Value<String?> apiKey = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ProvidersCompanion.insert(
                id: id,
                alias: alias,
                baseUrl: baseUrl,
                apiKey: apiKey,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProvidersTable, ProviderRow>(table),
                  $$ProvidersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({modelsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (modelsRefs) db.models],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (modelsRefs)
                    await $_getPrefetchedDataByColumns<
                      ProviderRow,
                      $ProvidersTable,
                      Model,
                      $ModelsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ProvidersTableReferences
                          ._modelsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ProvidersTableReferences(db, table, p0).modelsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'provider_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ProvidersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProvidersTable,
      ProviderRow,
      $$ProvidersTableFilterComposer,
      $$ProvidersTableOrderingComposer,
      $$ProvidersTableAnnotationComposer,
      $$ProvidersTableCreateCompanionBuilder,
      $$ProvidersTableUpdateCompanionBuilder,
      (ProviderRow, $$ProvidersTableReferences),
      ProviderRow,
      PrefetchHooks Function({bool modelsRefs})
    >;
typedef $$ModelsTableCreateCompanionBuilder = ModelsCompanion Function({
  required String id,
  required String providerId,
  required String externalModelId,
  required String displayName,
  Value<String?> parentModelId,
  Value<String?> suffix,
  Value<String?> publisher,
  Value<String> metadataJson,
  Value<String> taskJson,
  Value<bool> isSystemLocked,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$ModelsTableUpdateCompanionBuilder = ModelsCompanion Function({
  Value<String> id,
  Value<String> providerId,
  Value<String> externalModelId,
  Value<String> displayName,
  Value<String?> parentModelId,
  Value<String?> suffix,
  Value<String?> publisher,
  Value<String> metadataJson,
  Value<String> taskJson,
  Value<bool> isSystemLocked,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$ModelsTableReferences
    extends BaseReferences<_$AppDatabase, $ModelsTable, Model> {
  $$ModelsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProvidersTable _providerIdTable(_$AppDatabase db) =>
      db.providers.createAlias('models__provider_id__providers__id');

  $$ProvidersTableProcessedTableManager get providerId {
    final $_column = $_itemColumn<String>('provider_id')!;

    final manager = $$ProvidersTableTableManager(
      $_db,
      $_db.providers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_providerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ModelsTable _parentModelIdTable(_$AppDatabase db) =>
      db.models.createAlias('models__parent_model_id__models__id');

  $$ModelsTableProcessedTableManager? get parentModelId {
    final $_column = $_itemColumn<String>('parent_model_id');
    if ($_column == null) return null;
    final manager = $$ModelsTableTableManager(
      $_db,
      $_db.models,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentModelIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ModelArtifactsTable, List<ModelArtifact>>
  _modelArtifactsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.modelArtifacts,
    aliasName: 'models__id__model_artifacts__model_id',
  );

  $$ModelArtifactsTableProcessedTableManager get modelArtifactsRefs {
    final manager = $$ModelArtifactsTableTableManager(
      $_db,
      $_db.modelArtifacts,
    ).filter((f) => f.modelId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_modelArtifactsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ModelArtifactOverridesTable,
    List<ModelArtifactOverrideRow>
  >
  _modelArtifactOverridesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.modelArtifactOverrides,
        aliasName: 'models__id__model_artifact_overrides__variant_id',
      );

  $$ModelArtifactOverridesTableProcessedTableManager
  get modelArtifactOverridesRefs {
    final manager = $$ModelArtifactOverridesTableTableManager(
      $_db,
      $_db.modelArtifactOverrides,
    ).filter((f) => f.variantId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _modelArtifactOverridesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ModelSettingsTable, List<ModelSetting>>
  _modelSettingsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.modelSettings,
    aliasName: 'models__id__model_settings__model_id',
  );

  $$ModelSettingsTableProcessedTableManager get modelSettingsRefs {
    final manager = $$ModelSettingsTableTableManager(
      $_db,
      $_db.modelSettings,
    ).filter((f) => f.modelId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_modelSettingsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ModelsTableFilterComposer
    extends Composer<_$AppDatabase, $ModelsTable> {
  $$ModelsTableFilterComposer({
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

  ColumnFilters<String> get externalModelId => $composableBuilder(
    column: $table.externalModelId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get suffix => $composableBuilder(
    column: $table.suffix,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get taskJson => $composableBuilder(
    column: $table.taskJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSystemLocked => $composableBuilder(
    column: $table.isSystemLocked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ProvidersTableFilterComposer get providerId {
    final $$ProvidersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.providers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProvidersTableFilterComposer(
            $db: $db,
            $table: $db.providers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ModelsTableFilterComposer get parentModelId {
    final $$ModelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentModelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableFilterComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> modelArtifactsRefs(
    Expression<bool> Function($$ModelArtifactsTableFilterComposer f) f,
  ) {
    final $$ModelArtifactsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.modelArtifacts,
      getReferencedColumn: (t) => t.modelId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelArtifactsTableFilterComposer(
            $db: $db,
            $table: $db.modelArtifacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> modelArtifactOverridesRefs(
    Expression<bool> Function($$ModelArtifactOverridesTableFilterComposer f) f,
  ) {
    final $$ModelArtifactOverridesTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.modelArtifactOverrides,
          getReferencedColumn: (t) => t.variantId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ModelArtifactOverridesTableFilterComposer(
                $db: $db,
                $table: $db.modelArtifactOverrides,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> modelSettingsRefs(
    Expression<bool> Function($$ModelSettingsTableFilterComposer f) f,
  ) {
    final $$ModelSettingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.modelSettings,
      getReferencedColumn: (t) => t.modelId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelSettingsTableFilterComposer(
            $db: $db,
            $table: $db.modelSettings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ModelsTableOrderingComposer
    extends Composer<_$AppDatabase, $ModelsTable> {
  $$ModelsTableOrderingComposer({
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

  ColumnOrderings<String> get externalModelId => $composableBuilder(
    column: $table.externalModelId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get suffix => $composableBuilder(
    column: $table.suffix,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get taskJson => $composableBuilder(
    column: $table.taskJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSystemLocked => $composableBuilder(
    column: $table.isSystemLocked,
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

  $$ProvidersTableOrderingComposer get providerId {
    final $$ProvidersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.providers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProvidersTableOrderingComposer(
            $db: $db,
            $table: $db.providers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ModelsTableOrderingComposer get parentModelId {
    final $$ModelsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentModelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableOrderingComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModelsTable> {
  $$ModelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get externalModelId => $composableBuilder(
    column: $table.externalModelId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get suffix =>
      $composableBuilder(column: $table.suffix, builder: (column) => column);

  GeneratedColumn<String> get publisher =>
      $composableBuilder(column: $table.publisher, builder: (column) => column);

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get taskJson =>
      $composableBuilder(column: $table.taskJson, builder: (column) => column);

  GeneratedColumn<bool> get isSystemLocked => $composableBuilder(
    column: $table.isSystemLocked,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ProvidersTableAnnotationComposer get providerId {
    final $$ProvidersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.providers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProvidersTableAnnotationComposer(
            $db: $db,
            $table: $db.providers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ModelsTableAnnotationComposer get parentModelId {
    final $$ModelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentModelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableAnnotationComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> modelArtifactsRefs<T extends Object>(
    Expression<T> Function($$ModelArtifactsTableAnnotationComposer a) f,
  ) {
    final $$ModelArtifactsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.modelArtifacts,
      getReferencedColumn: (t) => t.modelId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelArtifactsTableAnnotationComposer(
            $db: $db,
            $table: $db.modelArtifacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> modelArtifactOverridesRefs<T extends Object>(
    Expression<T> Function($$ModelArtifactOverridesTableAnnotationComposer a) f,
  ) {
    final $$ModelArtifactOverridesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.modelArtifactOverrides,
          getReferencedColumn: (t) => t.variantId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ModelArtifactOverridesTableAnnotationComposer(
                $db: $db,
                $table: $db.modelArtifactOverrides,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> modelSettingsRefs<T extends Object>(
    Expression<T> Function($$ModelSettingsTableAnnotationComposer a) f,
  ) {
    final $$ModelSettingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.modelSettings,
      getReferencedColumn: (t) => t.modelId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelSettingsTableAnnotationComposer(
            $db: $db,
            $table: $db.modelSettings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ModelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModelsTable,
          Model,
          $$ModelsTableFilterComposer,
          $$ModelsTableOrderingComposer,
          $$ModelsTableAnnotationComposer,
          $$ModelsTableCreateCompanionBuilder,
          $$ModelsTableUpdateCompanionBuilder,
          (Model, $$ModelsTableReferences),
          Model,
          PrefetchHooks Function({
            bool providerId,
            bool parentModelId,
            bool modelArtifactsRefs,
            bool modelArtifactOverridesRefs,
            bool modelSettingsRefs,
          })
        > {
  $$ModelsTableTableManager(_$AppDatabase db, $ModelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ModelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ModelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> providerId = const Value.absent(),
                Value<String> externalModelId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> parentModelId = const Value.absent(),
                Value<String?> suffix = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<String> metadataJson = const Value.absent(),
                Value<String> taskJson = const Value.absent(),
                Value<bool> isSystemLocked = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModelsCompanion(
                id: id,
                providerId: providerId,
                externalModelId: externalModelId,
                displayName: displayName,
                parentModelId: parentModelId,
                suffix: suffix,
                publisher: publisher,
                metadataJson: metadataJson,
                taskJson: taskJson,
                isSystemLocked: isSystemLocked,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String providerId,
                required String externalModelId,
                required String displayName,
                Value<String?> parentModelId = const Value.absent(),
                Value<String?> suffix = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<String> metadataJson = const Value.absent(),
                Value<String> taskJson = const Value.absent(),
                Value<bool> isSystemLocked = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ModelsCompanion.insert(
                id: id,
                providerId: providerId,
                externalModelId: externalModelId,
                displayName: displayName,
                parentModelId: parentModelId,
                suffix: suffix,
                publisher: publisher,
                metadataJson: metadataJson,
                taskJson: taskJson,
                isSystemLocked: isSystemLocked,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ModelsTable, Model>(table),
                  $$ModelsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                providerId = false,
                parentModelId = false,
                modelArtifactsRefs = false,
                modelArtifactOverridesRefs = false,
                modelSettingsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (modelArtifactsRefs) db.modelArtifacts,
                    if (modelArtifactOverridesRefs) db.modelArtifactOverrides,
                    if (modelSettingsRefs) db.modelSettings,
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
                        if (providerId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.providerId,
                            referencedTable: $$ModelsTableReferences
                                ._providerIdTable(db),
                            referencedColumn: $$ModelsTableReferences
                                ._providerIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (parentModelId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.parentModelId,
                            referencedTable: $$ModelsTableReferences
                                ._parentModelIdTable(db),
                            referencedColumn: $$ModelsTableReferences
                                ._parentModelIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (modelArtifactsRefs)
                        await $_getPrefetchedDataByColumns<
                          Model,
                          $ModelsTable,
                          ModelArtifact,
                          $ModelArtifactsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ModelsTableReferences
                              ._modelArtifactsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ModelsTableReferences(
                                db,
                                table,
                                p0,
                              ).modelArtifactsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'model_id',
                          typedResults: items,
                        ),
                      if (modelArtifactOverridesRefs)
                        await $_getPrefetchedDataByColumns<
                          Model,
                          $ModelsTable,
                          ModelArtifactOverrideRow,
                          $ModelArtifactOverridesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ModelsTableReferences
                              ._modelArtifactOverridesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ModelsTableReferences(
                                db,
                                table,
                                p0,
                              ).modelArtifactOverridesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'variant_id',
                          typedResults: items,
                        ),
                      if (modelSettingsRefs)
                        await $_getPrefetchedDataByColumns<
                          Model,
                          $ModelsTable,
                          ModelSetting,
                          $ModelSettingsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ModelsTableReferences
                              ._modelSettingsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ModelsTableReferences(
                                db,
                                table,
                                p0,
                              ).modelSettingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'model_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ModelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModelsTable,
      Model,
      $$ModelsTableFilterComposer,
      $$ModelsTableOrderingComposer,
      $$ModelsTableAnnotationComposer,
      $$ModelsTableCreateCompanionBuilder,
      $$ModelsTableUpdateCompanionBuilder,
      (Model, $$ModelsTableReferences),
      Model,
      PrefetchHooks Function({
        bool providerId,
        bool parentModelId,
        bool modelArtifactsRefs,
        bool modelArtifactOverridesRefs,
        bool modelSettingsRefs,
      })
    >;
typedef $$ModelArtifactsTableCreateCompanionBuilder =
    ModelArtifactsCompanion Function({
      required String id,
      required String modelId,
      required String externalPath,
      Value<String> kind,
      Value<String> sourceType,
      Value<String?> targetPath,
      Value<String?> format,
      Value<int?> sizeBytes,
      Value<bool> enabled,
      Value<int> position,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ModelArtifactsTableUpdateCompanionBuilder =
    ModelArtifactsCompanion Function({
      Value<String> id,
      Value<String> modelId,
      Value<String> externalPath,
      Value<String> kind,
      Value<String> sourceType,
      Value<String?> targetPath,
      Value<String?> format,
      Value<int?> sizeBytes,
      Value<bool> enabled,
      Value<int> position,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ModelArtifactsTableReferences
    extends BaseReferences<_$AppDatabase, $ModelArtifactsTable, ModelArtifact> {
  $$ModelArtifactsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ModelsTable _modelIdTable(_$AppDatabase db) =>
      db.models.createAlias('model_artifacts__model_id__models__id');

  $$ModelsTableProcessedTableManager get modelId {
    final $_column = $_itemColumn<String>('model_id')!;

    final manager = $$ModelsTableTableManager(
      $_db,
      $_db.models,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_modelIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $ModelArtifactOverridesTable,
    List<ModelArtifactOverrideRow>
  >
  _modelArtifactOverridesRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.modelArtifactOverrides,
        aliasName:
            'model_artifacts__id__model_artifact_overrides__base_artifact_id',
      );

  $$ModelArtifactOverridesTableProcessedTableManager
  get modelArtifactOverridesRefs {
    final manager = $$ModelArtifactOverridesTableTableManager(
      $_db,
      $_db.modelArtifactOverrides,
    ).filter((f) => f.baseArtifactId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _modelArtifactOverridesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ModelArtifactsTableFilterComposer
    extends Composer<_$AppDatabase, $ModelArtifactsTable> {
  $$ModelArtifactsTableFilterComposer({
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

  ColumnFilters<String> get externalPath => $composableBuilder(
    column: $table.externalPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ModelsTableFilterComposer get modelId {
    final $$ModelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableFilterComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> modelArtifactOverridesRefs(
    Expression<bool> Function($$ModelArtifactOverridesTableFilterComposer f) f,
  ) {
    final $$ModelArtifactOverridesTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.modelArtifactOverrides,
          getReferencedColumn: (t) => t.baseArtifactId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ModelArtifactOverridesTableFilterComposer(
                $db: $db,
                $table: $db.modelArtifactOverrides,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ModelArtifactsTableOrderingComposer
    extends Composer<_$AppDatabase, $ModelArtifactsTable> {
  $$ModelArtifactsTableOrderingComposer({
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

  ColumnOrderings<String> get externalPath => $composableBuilder(
    column: $table.externalPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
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

  $$ModelsTableOrderingComposer get modelId {
    final $$ModelsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableOrderingComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelArtifactsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModelArtifactsTable> {
  $$ModelArtifactsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get externalPath => $composableBuilder(
    column: $table.externalPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetPath => $composableBuilder(
    column: $table.targetPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ModelsTableAnnotationComposer get modelId {
    final $$ModelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableAnnotationComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> modelArtifactOverridesRefs<T extends Object>(
    Expression<T> Function($$ModelArtifactOverridesTableAnnotationComposer a) f,
  ) {
    final $$ModelArtifactOverridesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.modelArtifactOverrides,
          getReferencedColumn: (t) => t.baseArtifactId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ModelArtifactOverridesTableAnnotationComposer(
                $db: $db,
                $table: $db.modelArtifactOverrides,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ModelArtifactsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModelArtifactsTable,
          ModelArtifact,
          $$ModelArtifactsTableFilterComposer,
          $$ModelArtifactsTableOrderingComposer,
          $$ModelArtifactsTableAnnotationComposer,
          $$ModelArtifactsTableCreateCompanionBuilder,
          $$ModelArtifactsTableUpdateCompanionBuilder,
          (ModelArtifact, $$ModelArtifactsTableReferences),
          ModelArtifact,
          PrefetchHooks Function({
            bool modelId,
            bool modelArtifactOverridesRefs,
          })
        > {
  $$ModelArtifactsTableTableManager(
    _$AppDatabase db,
    $ModelArtifactsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModelArtifactsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ModelArtifactsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ModelArtifactsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> modelId = const Value.absent(),
                Value<String> externalPath = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String?> targetPath = const Value.absent(),
                Value<String?> format = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModelArtifactsCompanion(
                id: id,
                modelId: modelId,
                externalPath: externalPath,
                kind: kind,
                sourceType: sourceType,
                targetPath: targetPath,
                format: format,
                sizeBytes: sizeBytes,
                enabled: enabled,
                position: position,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String modelId,
                required String externalPath,
                Value<String> kind = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String?> targetPath = const Value.absent(),
                Value<String?> format = const Value.absent(),
                Value<int?> sizeBytes = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int> position = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ModelArtifactsCompanion.insert(
                id: id,
                modelId: modelId,
                externalPath: externalPath,
                kind: kind,
                sourceType: sourceType,
                targetPath: targetPath,
                format: format,
                sizeBytes: sizeBytes,
                enabled: enabled,
                position: position,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ModelArtifactsTable, ModelArtifact>(table),
                  $$ModelArtifactsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({modelId = false, modelArtifactOverridesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (modelArtifactOverridesRefs) db.modelArtifactOverrides,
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
                        if (modelId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.modelId,
                            referencedTable: $$ModelArtifactsTableReferences
                                ._modelIdTable(db),
                            referencedColumn: $$ModelArtifactsTableReferences
                                ._modelIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (modelArtifactOverridesRefs)
                        await $_getPrefetchedDataByColumns<
                          ModelArtifact,
                          $ModelArtifactsTable,
                          ModelArtifactOverrideRow,
                          $ModelArtifactOverridesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ModelArtifactsTableReferences
                              ._modelArtifactOverridesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ModelArtifactsTableReferences(
                                db,
                                table,
                                p0,
                              ).modelArtifactOverridesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'base_artifact_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ModelArtifactsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModelArtifactsTable,
      ModelArtifact,
      $$ModelArtifactsTableFilterComposer,
      $$ModelArtifactsTableOrderingComposer,
      $$ModelArtifactsTableAnnotationComposer,
      $$ModelArtifactsTableCreateCompanionBuilder,
      $$ModelArtifactsTableUpdateCompanionBuilder,
      (ModelArtifact, $$ModelArtifactsTableReferences),
      ModelArtifact,
      PrefetchHooks Function({bool modelId, bool modelArtifactOverridesRefs})
    >;
typedef $$ModelArtifactOverridesTableCreateCompanionBuilder =
    ModelArtifactOverridesCompanion Function({
      required String id,
      required String variantId,
      required String baseArtifactId,
      Value<bool> enabled,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ModelArtifactOverridesTableUpdateCompanionBuilder =
    ModelArtifactOverridesCompanion Function({
      Value<String> id,
      Value<String> variantId,
      Value<String> baseArtifactId,
      Value<bool> enabled,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ModelArtifactOverridesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ModelArtifactOverridesTable,
          ModelArtifactOverrideRow
        > {
  $$ModelArtifactOverridesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ModelsTable _variantIdTable(_$AppDatabase db) =>
      db.models.createAlias('model_artifact_overrides__variant_id__models__id');

  $$ModelsTableProcessedTableManager get variantId {
    final $_column = $_itemColumn<String>('variant_id')!;

    final manager = $$ModelsTableTableManager(
      $_db,
      $_db.models,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_variantIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ModelArtifactsTable _baseArtifactIdTable(_$AppDatabase db) =>
      db.modelArtifacts.createAlias(
        'model_artifact_overrides__base_artifact_id__model_artifacts__id',
      );

  $$ModelArtifactsTableProcessedTableManager get baseArtifactId {
    final $_column = $_itemColumn<String>('base_artifact_id')!;

    final manager = $$ModelArtifactsTableTableManager(
      $_db,
      $_db.modelArtifacts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_baseArtifactIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ModelArtifactOverridesTableFilterComposer
    extends Composer<_$AppDatabase, $ModelArtifactOverridesTable> {
  $$ModelArtifactOverridesTableFilterComposer({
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

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ModelsTableFilterComposer get variantId {
    final $$ModelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.variantId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableFilterComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ModelArtifactsTableFilterComposer get baseArtifactId {
    final $$ModelArtifactsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.baseArtifactId,
      referencedTable: $db.modelArtifacts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelArtifactsTableFilterComposer(
            $db: $db,
            $table: $db.modelArtifacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelArtifactOverridesTableOrderingComposer
    extends Composer<_$AppDatabase, $ModelArtifactOverridesTable> {
  $$ModelArtifactOverridesTableOrderingComposer({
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

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ModelsTableOrderingComposer get variantId {
    final $$ModelsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.variantId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableOrderingComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ModelArtifactsTableOrderingComposer get baseArtifactId {
    final $$ModelArtifactsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.baseArtifactId,
      referencedTable: $db.modelArtifacts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelArtifactsTableOrderingComposer(
            $db: $db,
            $table: $db.modelArtifacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelArtifactOverridesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModelArtifactOverridesTable> {
  $$ModelArtifactOverridesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ModelsTableAnnotationComposer get variantId {
    final $$ModelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.variantId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableAnnotationComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ModelArtifactsTableAnnotationComposer get baseArtifactId {
    final $$ModelArtifactsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.baseArtifactId,
      referencedTable: $db.modelArtifacts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelArtifactsTableAnnotationComposer(
            $db: $db,
            $table: $db.modelArtifacts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelArtifactOverridesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModelArtifactOverridesTable,
          ModelArtifactOverrideRow,
          $$ModelArtifactOverridesTableFilterComposer,
          $$ModelArtifactOverridesTableOrderingComposer,
          $$ModelArtifactOverridesTableAnnotationComposer,
          $$ModelArtifactOverridesTableCreateCompanionBuilder,
          $$ModelArtifactOverridesTableUpdateCompanionBuilder,
          (ModelArtifactOverrideRow, $$ModelArtifactOverridesTableReferences),
          ModelArtifactOverrideRow,
          PrefetchHooks Function({bool variantId, bool baseArtifactId})
        > {
  $$ModelArtifactOverridesTableTableManager(
    _$AppDatabase db,
    $ModelArtifactOverridesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModelArtifactOverridesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ModelArtifactOverridesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ModelArtifactOverridesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> variantId = const Value.absent(),
                Value<String> baseArtifactId = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModelArtifactOverridesCompanion(
                id: id,
                variantId: variantId,
                baseArtifactId: baseArtifactId,
                enabled: enabled,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String variantId,
                required String baseArtifactId,
                Value<bool> enabled = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ModelArtifactOverridesCompanion.insert(
                id: id,
                variantId: variantId,
                baseArtifactId: baseArtifactId,
                enabled: enabled,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $ModelArtifactOverridesTable,
                    ModelArtifactOverrideRow
                  >(table),
                  $$ModelArtifactOverridesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({variantId = false, baseArtifactId = false}) {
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
                    if (variantId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.variantId,
                        referencedTable: $$ModelArtifactOverridesTableReferences
                            ._variantIdTable(db),
                        referencedColumn:
                            $$ModelArtifactOverridesTableReferences
                                ._variantIdTable(db)
                                .id,
                      ) as T;
                    }
                    if (baseArtifactId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.baseArtifactId,
                        referencedTable: $$ModelArtifactOverridesTableReferences
                            ._baseArtifactIdTable(db),
                        referencedColumn:
                            $$ModelArtifactOverridesTableReferences
                                ._baseArtifactIdTable(db)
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

typedef $$ModelArtifactOverridesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModelArtifactOverridesTable,
      ModelArtifactOverrideRow,
      $$ModelArtifactOverridesTableFilterComposer,
      $$ModelArtifactOverridesTableOrderingComposer,
      $$ModelArtifactOverridesTableAnnotationComposer,
      $$ModelArtifactOverridesTableCreateCompanionBuilder,
      $$ModelArtifactOverridesTableUpdateCompanionBuilder,
      (ModelArtifactOverrideRow, $$ModelArtifactOverridesTableReferences),
      ModelArtifactOverrideRow,
      PrefetchHooks Function({bool variantId, bool baseArtifactId})
    >;
typedef $$ModelSettingsTableCreateCompanionBuilder =
    ModelSettingsCompanion Function({
      required String id,
      required String modelId,
      Value<int> version,
      Value<String> optionsJson,
      Value<String> overridesJson,
      Value<int?> maxThinkingTokens,
      Value<String> thinkingConfigJson,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$ModelSettingsTableUpdateCompanionBuilder =
    ModelSettingsCompanion Function({
      Value<String> id,
      Value<String> modelId,
      Value<int> version,
      Value<String> optionsJson,
      Value<String> overridesJson,
      Value<int?> maxThinkingTokens,
      Value<String> thinkingConfigJson,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$ModelSettingsTableReferences
    extends BaseReferences<_$AppDatabase, $ModelSettingsTable, ModelSetting> {
  $$ModelSettingsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ModelsTable _modelIdTable(_$AppDatabase db) =>
      db.models.createAlias('model_settings__model_id__models__id');

  $$ModelsTableProcessedTableManager get modelId {
    final $_column = $_itemColumn<String>('model_id')!;

    final manager = $$ModelsTableTableManager(
      $_db,
      $_db.models,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_modelIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ModelSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $ModelSettingsTable> {
  $$ModelSettingsTableFilterComposer({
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

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get overridesJson => $composableBuilder(
    column: $table.overridesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxThinkingTokens => $composableBuilder(
    column: $table.maxThinkingTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get thinkingConfigJson => $composableBuilder(
    column: $table.thinkingConfigJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ModelsTableFilterComposer get modelId {
    final $$ModelsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableFilterComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $ModelSettingsTable> {
  $$ModelSettingsTableOrderingComposer({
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

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get overridesJson => $composableBuilder(
    column: $table.overridesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxThinkingTokens => $composableBuilder(
    column: $table.maxThinkingTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get thinkingConfigJson => $composableBuilder(
    column: $table.thinkingConfigJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ModelsTableOrderingComposer get modelId {
    final $$ModelsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableOrderingComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ModelSettingsTable> {
  $$ModelSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get overridesJson => $composableBuilder(
    column: $table.overridesJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxThinkingTokens => $composableBuilder(
    column: $table.maxThinkingTokens,
    builder: (column) => column,
  );

  GeneratedColumn<String> get thinkingConfigJson => $composableBuilder(
    column: $table.thinkingConfigJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$ModelsTableAnnotationComposer get modelId {
    final $$ModelsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.modelId,
      referencedTable: $db.models,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ModelsTableAnnotationComposer(
            $db: $db,
            $table: $db.models,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ModelSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ModelSettingsTable,
          ModelSetting,
          $$ModelSettingsTableFilterComposer,
          $$ModelSettingsTableOrderingComposer,
          $$ModelSettingsTableAnnotationComposer,
          $$ModelSettingsTableCreateCompanionBuilder,
          $$ModelSettingsTableUpdateCompanionBuilder,
          (ModelSetting, $$ModelSettingsTableReferences),
          ModelSetting,
          PrefetchHooks Function({bool modelId})
        > {
  $$ModelSettingsTableTableManager(_$AppDatabase db, $ModelSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ModelSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ModelSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ModelSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> modelId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<String> overridesJson = const Value.absent(),
                Value<int?> maxThinkingTokens = const Value.absent(),
                Value<String> thinkingConfigJson = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ModelSettingsCompanion(
                id: id,
                modelId: modelId,
                version: version,
                optionsJson: optionsJson,
                overridesJson: overridesJson,
                maxThinkingTokens: maxThinkingTokens,
                thinkingConfigJson: thinkingConfigJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String modelId,
                Value<int> version = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<String> overridesJson = const Value.absent(),
                Value<int?> maxThinkingTokens = const Value.absent(),
                Value<String> thinkingConfigJson = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ModelSettingsCompanion.insert(
                id: id,
                modelId: modelId,
                version: version,
                optionsJson: optionsJson,
                overridesJson: overridesJson,
                maxThinkingTokens: maxThinkingTokens,
                thinkingConfigJson: thinkingConfigJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ModelSettingsTable, ModelSetting>(table),
                  $$ModelSettingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({modelId = false}) {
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
                    if (modelId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.modelId,
                        referencedTable: $$ModelSettingsTableReferences
                            ._modelIdTable(db),
                        referencedColumn: $$ModelSettingsTableReferences
                            ._modelIdTable(db)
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

typedef $$ModelSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ModelSettingsTable,
      ModelSetting,
      $$ModelSettingsTableFilterComposer,
      $$ModelSettingsTableOrderingComposer,
      $$ModelSettingsTableAnnotationComposer,
      $$ModelSettingsTableCreateCompanionBuilder,
      $$ModelSettingsTableUpdateCompanionBuilder,
      (ModelSetting, $$ModelSettingsTableReferences),
      ModelSetting,
      PrefetchHooks Function({bool modelId})
    >;
typedef $$CustomToolsTableCreateCompanionBuilder =
    CustomToolsCompanion Function({
      required String id,
      required String name,
      required String description,
      Value<String> parametersJson,
      Value<String> endpointOrAction,
      Value<bool> enabled,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$CustomToolsTableUpdateCompanionBuilder =
    CustomToolsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> description,
      Value<String> parametersJson,
      Value<String> endpointOrAction,
      Value<bool> enabled,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$CustomToolsTableFilterComposer
    extends Composer<_$AppDatabase, $CustomToolsTable> {
  $$CustomToolsTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endpointOrAction => $composableBuilder(
    column: $table.endpointOrAction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CustomToolsTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomToolsTable> {
  $$CustomToolsTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endpointOrAction => $composableBuilder(
    column: $table.endpointOrAction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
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

class $$CustomToolsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomToolsTable> {
  $$CustomToolsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endpointOrAction => $composableBuilder(
    column: $table.endpointOrAction,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$CustomToolsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomToolsTable,
          CustomToolRow,
          $$CustomToolsTableFilterComposer,
          $$CustomToolsTableOrderingComposer,
          $$CustomToolsTableAnnotationComposer,
          $$CustomToolsTableCreateCompanionBuilder,
          $$CustomToolsTableUpdateCompanionBuilder,
          (
            CustomToolRow,
            BaseReferences<_$AppDatabase, $CustomToolsTable, CustomToolRow>,
          ),
          CustomToolRow,
          PrefetchHooks Function()
        > {
  $$CustomToolsTableTableManager(_$AppDatabase db, $CustomToolsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomToolsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomToolsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomToolsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> parametersJson = const Value.absent(),
                Value<String> endpointOrAction = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomToolsCompanion(
                id: id,
                name: name,
                description: description,
                parametersJson: parametersJson,
                endpointOrAction: endpointOrAction,
                enabled: enabled,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String description,
                Value<String> parametersJson = const Value.absent(),
                Value<String> endpointOrAction = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CustomToolsCompanion.insert(
                id: id,
                name: name,
                description: description,
                parametersJson: parametersJson,
                endpointOrAction: endpointOrAction,
                enabled: enabled,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomToolsTable, CustomToolRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CustomToolsTable,
                    CustomToolRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CustomToolsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomToolsTable,
      CustomToolRow,
      $$CustomToolsTableFilterComposer,
      $$CustomToolsTableOrderingComposer,
      $$CustomToolsTableAnnotationComposer,
      $$CustomToolsTableCreateCompanionBuilder,
      $$CustomToolsTableUpdateCompanionBuilder,
      (
        CustomToolRow,
        BaseReferences<_$AppDatabase, $CustomToolsTable, CustomToolRow>,
      ),
      CustomToolRow,
      PrefetchHooks Function()
    >;
typedef $$ToolsTableCreateCompanionBuilder = ToolsCompanion Function({
  required String id,
  required String displayName,
  required String description,
  Value<String> parametersJson,
  Value<String> commonCommandsJson,
  Value<bool> isAbstract,
  Value<bool> isBuiltIn,
  Value<bool> isInternal,
  Value<bool> enabled,
  Value<String?> regexPattern,
  Value<String> actionType,
  Value<String?> actionConfigJson,
  Value<String?> embeddingContentHash,
  Value<String?> runningStatus,
  Value<String?> completedStatus,
  Value<int> priority,
  required DateTime createdAt,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$ToolsTableUpdateCompanionBuilder = ToolsCompanion Function({
  Value<String> id,
  Value<String> displayName,
  Value<String> description,
  Value<String> parametersJson,
  Value<String> commonCommandsJson,
  Value<bool> isAbstract,
  Value<bool> isBuiltIn,
  Value<bool> isInternal,
  Value<bool> enabled,
  Value<String?> regexPattern,
  Value<String> actionType,
  Value<String?> actionConfigJson,
  Value<String?> embeddingContentHash,
  Value<String?> runningStatus,
  Value<String?> completedStatus,
  Value<int> priority,
  Value<DateTime> createdAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$ToolsTableFilterComposer extends Composer<_$AppDatabase, $ToolsTable> {
  $$ToolsTableFilterComposer({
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

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commonCommandsJson => $composableBuilder(
    column: $table.commonCommandsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isAbstract => $composableBuilder(
    column: $table.isAbstract,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isInternal => $composableBuilder(
    column: $table.isInternal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get regexPattern => $composableBuilder(
    column: $table.regexPattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionConfigJson => $composableBuilder(
    column: $table.actionConfigJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get embeddingContentHash => $composableBuilder(
    column: $table.embeddingContentHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get runningStatus => $composableBuilder(
    column: $table.runningStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get completedStatus => $composableBuilder(
    column: $table.completedStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ToolsTableOrderingComposer
    extends Composer<_$AppDatabase, $ToolsTable> {
  $$ToolsTableOrderingComposer({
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

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commonCommandsJson => $composableBuilder(
    column: $table.commonCommandsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isAbstract => $composableBuilder(
    column: $table.isAbstract,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isInternal => $composableBuilder(
    column: $table.isInternal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get regexPattern => $composableBuilder(
    column: $table.regexPattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionConfigJson => $composableBuilder(
    column: $table.actionConfigJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get embeddingContentHash => $composableBuilder(
    column: $table.embeddingContentHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get runningStatus => $composableBuilder(
    column: $table.runningStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get completedStatus => $composableBuilder(
    column: $table.completedStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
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

class $$ToolsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ToolsTable> {
  $$ToolsTableAnnotationComposer({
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

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parametersJson => $composableBuilder(
    column: $table.parametersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get commonCommandsJson => $composableBuilder(
    column: $table.commonCommandsJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isAbstract => $composableBuilder(
    column: $table.isAbstract,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isBuiltIn =>
      $composableBuilder(column: $table.isBuiltIn, builder: (column) => column);

  GeneratedColumn<bool> get isInternal => $composableBuilder(
    column: $table.isInternal,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get regexPattern => $composableBuilder(
    column: $table.regexPattern,
    builder: (column) => column,
  );

  GeneratedColumn<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get actionConfigJson => $composableBuilder(
    column: $table.actionConfigJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get embeddingContentHash => $composableBuilder(
    column: $table.embeddingContentHash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get runningStatus => $composableBuilder(
    column: $table.runningStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get completedStatus => $composableBuilder(
    column: $table.completedStatus,
    builder: (column) => column,
  );

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ToolsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ToolsTable,
          ToolRow,
          $$ToolsTableFilterComposer,
          $$ToolsTableOrderingComposer,
          $$ToolsTableAnnotationComposer,
          $$ToolsTableCreateCompanionBuilder,
          $$ToolsTableUpdateCompanionBuilder,
          (ToolRow, BaseReferences<_$AppDatabase, $ToolsTable, ToolRow>),
          ToolRow,
          PrefetchHooks Function()
        > {
  $$ToolsTableTableManager(_$AppDatabase db, $ToolsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ToolsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ToolsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ToolsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> parametersJson = const Value.absent(),
                Value<String> commonCommandsJson = const Value.absent(),
                Value<bool> isAbstract = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<bool> isInternal = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String?> regexPattern = const Value.absent(),
                Value<String> actionType = const Value.absent(),
                Value<String?> actionConfigJson = const Value.absent(),
                Value<String?> embeddingContentHash = const Value.absent(),
                Value<String?> runningStatus = const Value.absent(),
                Value<String?> completedStatus = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ToolsCompanion(
                id: id,
                displayName: displayName,
                description: description,
                parametersJson: parametersJson,
                commonCommandsJson: commonCommandsJson,
                isAbstract: isAbstract,
                isBuiltIn: isBuiltIn,
                isInternal: isInternal,
                enabled: enabled,
                regexPattern: regexPattern,
                actionType: actionType,
                actionConfigJson: actionConfigJson,
                embeddingContentHash: embeddingContentHash,
                runningStatus: runningStatus,
                completedStatus: completedStatus,
                priority: priority,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String displayName,
                required String description,
                Value<String> parametersJson = const Value.absent(),
                Value<String> commonCommandsJson = const Value.absent(),
                Value<bool> isAbstract = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<bool> isInternal = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String?> regexPattern = const Value.absent(),
                Value<String> actionType = const Value.absent(),
                Value<String?> actionConfigJson = const Value.absent(),
                Value<String?> embeddingContentHash = const Value.absent(),
                Value<String?> runningStatus = const Value.absent(),
                Value<String?> completedStatus = const Value.absent(),
                Value<int> priority = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ToolsCompanion.insert(
                id: id,
                displayName: displayName,
                description: description,
                parametersJson: parametersJson,
                commonCommandsJson: commonCommandsJson,
                isAbstract: isAbstract,
                isBuiltIn: isBuiltIn,
                isInternal: isInternal,
                enabled: enabled,
                regexPattern: regexPattern,
                actionType: actionType,
                actionConfigJson: actionConfigJson,
                embeddingContentHash: embeddingContentHash,
                runningStatus: runningStatus,
                completedStatus: completedStatus,
                priority: priority,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ToolsTable, ToolRow>(table),
                  BaseReferences<_$AppDatabase, $ToolsTable, ToolRow>(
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

typedef $$ToolsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ToolsTable,
      ToolRow,
      $$ToolsTableFilterComposer,
      $$ToolsTableOrderingComposer,
      $$ToolsTableAnnotationComposer,
      $$ToolsTableCreateCompanionBuilder,
      $$ToolsTableUpdateCompanionBuilder,
      (ToolRow, BaseReferences<_$AppDatabase, $ToolsTable, ToolRow>),
      ToolRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ChatSessionsTableTableManager get chatSessions =>
      $$ChatSessionsTableTableManager(_db, _db.chatSessions);
  $$ChatEntriesTableTableManager get chatEntries =>
      $$ChatEntriesTableTableManager(_db, _db.chatEntries);
  $$ActionPreferencesTableTableManager get actionPreferences =>
      $$ActionPreferencesTableTableManager(_db, _db.actionPreferences);
  $$ProvidersTableTableManager get providers =>
      $$ProvidersTableTableManager(_db, _db.providers);
  $$ModelsTableTableManager get models =>
      $$ModelsTableTableManager(_db, _db.models);
  $$ModelArtifactsTableTableManager get modelArtifacts =>
      $$ModelArtifactsTableTableManager(_db, _db.modelArtifacts);
  $$ModelArtifactOverridesTableTableManager get modelArtifactOverrides =>
      $$ModelArtifactOverridesTableTableManager(
        _db,
        _db.modelArtifactOverrides,
      );
  $$ModelSettingsTableTableManager get modelSettings =>
      $$ModelSettingsTableTableManager(_db, _db.modelSettings);
  $$CustomToolsTableTableManager get customTools =>
      $$CustomToolsTableTableManager(_db, _db.customTools);
  $$ToolsTableTableManager get tools =>
      $$ToolsTableTableManager(_db, _db.tools);
}
