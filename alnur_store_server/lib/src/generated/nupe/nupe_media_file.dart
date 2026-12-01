/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:serverpod/serverpod.dart' as _i1;

/// A song or image uploaded from Nupe Studio. Its bytes are in NupeMediaChunk.
abstract class NupeMediaFile
    implements _i1.TableRow<int?>, _i1.ProtocolSerialization {
  NupeMediaFile._({
    this.id,
    required this.uploadId,
    required this.kind,
    required this.size,
    required this.chunkSize,
    this.path,
    String? storage,
    required this.createdAt,
  }) : storage = storage ?? 'database';

  factory NupeMediaFile({
    int? id,
    required String uploadId,
    required String kind,
    required int size,
    required int chunkSize,
    String? path,
    String? storage,
    required DateTime createdAt,
  }) = _NupeMediaFileImpl;

  factory NupeMediaFile.fromJson(Map<String, dynamic> jsonSerialization) {
    return NupeMediaFile(
      id: jsonSerialization['id'] as int?,
      uploadId: jsonSerialization['uploadId'] as String,
      kind: jsonSerialization['kind'] as String,
      size: jsonSerialization['size'] as int,
      chunkSize: jsonSerialization['chunkSize'] as int,
      path: jsonSerialization['path'] as String?,
      storage: jsonSerialization['storage'] as String?,
      createdAt: _i1.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = NupeMediaFileTable();

  static const db = NupeMediaFileRepository._();

  @override
  int? id;

  /// Upload id used by the Studio while the file is being sent.
  String uploadId;

  /// "audio" or "image".
  String kind;

  int size;

  int chunkSize;

  /// Where the file is served under /media. Null until the upload completes.
  String? path;

  /// "database" (NupeMediaChunk) or "r2".
  String storage;

  DateTime createdAt;

  @override
  _i1.Table<int?> get table => t;

  /// Returns a shallow copy of this [NupeMediaFile]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  NupeMediaFile copyWith({
    int? id,
    String? uploadId,
    String? kind,
    int? size,
    int? chunkSize,
    String? path,
    String? storage,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NupeMediaFile',
      if (id != null) 'id': id,
      'uploadId': uploadId,
      'kind': kind,
      'size': size,
      'chunkSize': chunkSize,
      if (path != null) 'path': path,
      'storage': storage,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static NupeMediaFileInclude include() {
    return NupeMediaFileInclude._();
  }

  static NupeMediaFileIncludeList includeList({
    _i1.WhereExpressionBuilder<NupeMediaFileTable>? where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeMediaFileTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeMediaFileTable>? orderByList,
    NupeMediaFileInclude? include,
  }) {
    return NupeMediaFileIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NupeMediaFile.t),
      orderDescending: orderDescending,
      orderByList: orderByList?.call(NupeMediaFile.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _i1.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NupeMediaFileImpl extends NupeMediaFile {
  _NupeMediaFileImpl({
    int? id,
    required String uploadId,
    required String kind,
    required int size,
    required int chunkSize,
    String? path,
    String? storage,
    required DateTime createdAt,
  }) : super._(
         id: id,
         uploadId: uploadId,
         kind: kind,
         size: size,
         chunkSize: chunkSize,
         path: path,
         storage: storage,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [NupeMediaFile]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  @override
  NupeMediaFile copyWith({
    Object? id = _Undefined,
    String? uploadId,
    String? kind,
    int? size,
    int? chunkSize,
    Object? path = _Undefined,
    String? storage,
    DateTime? createdAt,
  }) {
    return NupeMediaFile(
      id: id is int? ? id : this.id,
      uploadId: uploadId ?? this.uploadId,
      kind: kind ?? this.kind,
      size: size ?? this.size,
      chunkSize: chunkSize ?? this.chunkSize,
      path: path is String? ? path : this.path,
      storage: storage ?? this.storage,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class NupeMediaFileUpdateTable extends _i1.UpdateTable<NupeMediaFileTable> {
  NupeMediaFileUpdateTable(super.table);

  _i1.ColumnValue<String, String> uploadId(String value) => _i1.ColumnValue(
    table.uploadId,
    value,
  );

  _i1.ColumnValue<String, String> kind(String value) => _i1.ColumnValue(
    table.kind,
    value,
  );

  _i1.ColumnValue<int, int> size(int value) => _i1.ColumnValue(
    table.size,
    value,
  );

  _i1.ColumnValue<int, int> chunkSize(int value) => _i1.ColumnValue(
    table.chunkSize,
    value,
  );

  _i1.ColumnValue<String, String> path(String? value) => _i1.ColumnValue(
    table.path,
    value,
  );

  _i1.ColumnValue<String, String> storage(String value) => _i1.ColumnValue(
    table.storage,
    value,
  );

  _i1.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _i1.ColumnValue(
        table.createdAt,
        value,
      );
}

class NupeMediaFileTable extends _i1.Table<int?> {
  NupeMediaFileTable({super.tableRelation})
    : super(tableName: 'nupe_media_file') {
    updateTable = NupeMediaFileUpdateTable(this);
    uploadId = _i1.ColumnString(
      'uploadId',
      this,
    );
    kind = _i1.ColumnString(
      'kind',
      this,
    );
    size = _i1.ColumnInt(
      'size',
      this,
    );
    chunkSize = _i1.ColumnInt(
      'chunkSize',
      this,
    );
    path = _i1.ColumnString(
      'path',
      this,
    );
    storage = _i1.ColumnString(
      'storage',
      this,
      hasDefault: true,
    );
    createdAt = _i1.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final NupeMediaFileUpdateTable updateTable;

  /// Upload id used by the Studio while the file is being sent.
  late final _i1.ColumnString uploadId;

  /// "audio" or "image".
  late final _i1.ColumnString kind;

  late final _i1.ColumnInt size;

  late final _i1.ColumnInt chunkSize;

  /// Where the file is served under /media. Null until the upload completes.
  late final _i1.ColumnString path;

  /// "database" (NupeMediaChunk) or "r2".
  late final _i1.ColumnString storage;

  late final _i1.ColumnDateTime createdAt;

  @override
  List<_i1.Column> get columns => [
    id,
    uploadId,
    kind,
    size,
    chunkSize,
    path,
    storage,
    createdAt,
  ];
}

class NupeMediaFileInclude extends _i1.IncludeObject {
  NupeMediaFileInclude._();

  @override
  Map<String, _i1.Include?> get includes => {};

  @override
  _i1.Table<int?> get table => NupeMediaFile.t;
}

class NupeMediaFileIncludeList extends _i1.IncludeList {
  NupeMediaFileIncludeList._({
    _i1.WhereExpressionBuilder<NupeMediaFileTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderDescending,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NupeMediaFile.t);
  }

  @override
  Map<String, _i1.Include?> get includes => include?.includes ?? {};

  @override
  _i1.Table<int?> get table => NupeMediaFile.t;
}

class NupeMediaFileRepository {
  const NupeMediaFileRepository._();

  /// Returns a list of [NupeMediaFile]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<NupeMediaFile>> find(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeMediaFileTable>? where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeMediaFileTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeMediaFileTable>? orderByList,
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NupeMediaFile>(
      where: where?.call(NupeMediaFile.t),
      orderBy: orderBy?.call(NupeMediaFile.t),
      orderByList: orderByList?.call(NupeMediaFile.t),
      orderDescending: orderDescending,
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Returns the first matching [NupeMediaFile] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<NupeMediaFile?> findFirstRow(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeMediaFileTable>? where,
    int? offset,
    _i1.OrderByBuilder<NupeMediaFileTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeMediaFileTable>? orderByList,
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NupeMediaFile>(
      where: where?.call(NupeMediaFile.t),
      orderBy: orderBy?.call(NupeMediaFile.t),
      orderByList: orderByList?.call(NupeMediaFile.t),
      orderDescending: orderDescending,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NupeMediaFile] by its [id] or null if no such row exists.
  Future<NupeMediaFile?> findById(
    _i1.DatabaseSession session,
    int id, {
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NupeMediaFile>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NupeMediaFile]s in the list and returns the inserted rows.
  ///
  /// The returned [NupeMediaFile]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  Future<List<NupeMediaFile>> insert(
    _i1.DatabaseSession session,
    List<NupeMediaFile> rows, {
    _i1.Transaction? transaction,
    bool ignoreConflicts = false,
  }) async {
    return session.db.insert<NupeMediaFile>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
    );
  }

  /// Inserts a single [NupeMediaFile] and returns the inserted row.
  ///
  /// The returned [NupeMediaFile] will have its `id` field set.
  Future<NupeMediaFile> insertRow(
    _i1.DatabaseSession session,
    NupeMediaFile row, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.insertRow<NupeMediaFile>(
      row,
      transaction: transaction,
    );
  }

  /// Updates all [NupeMediaFile]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  Future<List<NupeMediaFile>> update(
    _i1.DatabaseSession session,
    List<NupeMediaFile> rows, {
    _i1.ColumnSelections<NupeMediaFileTable>? columns,
    _i1.Transaction? transaction,
  }) async {
    return session.db.update<NupeMediaFile>(
      rows,
      columns: columns?.call(NupeMediaFile.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NupeMediaFile]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NupeMediaFile> updateRow(
    _i1.DatabaseSession session,
    NupeMediaFile row, {
    _i1.ColumnSelections<NupeMediaFileTable>? columns,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateRow<NupeMediaFile>(
      row,
      columns: columns?.call(NupeMediaFile.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NupeMediaFile] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NupeMediaFile?> updateById(
    _i1.DatabaseSession session,
    int id, {
    required _i1.ColumnValueListBuilder<NupeMediaFileUpdateTable> columnValues,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateById<NupeMediaFile>(
      id,
      columnValues: columnValues(NupeMediaFile.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NupeMediaFile]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  Future<List<NupeMediaFile>> updateWhere(
    _i1.DatabaseSession session, {
    required _i1.ColumnValueListBuilder<NupeMediaFileUpdateTable> columnValues,
    required _i1.WhereExpressionBuilder<NupeMediaFileTable> where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeMediaFileTable>? orderBy,
    _i1.OrderByListBuilder<NupeMediaFileTable>? orderByList,
    bool orderDescending = false,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateWhere<NupeMediaFile>(
      columnValues: columnValues(NupeMediaFile.t.updateTable),
      where: where(NupeMediaFile.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NupeMediaFile.t),
      orderByList: orderByList?.call(NupeMediaFile.t),
      orderDescending: orderDescending,
      transaction: transaction,
    );
  }

  /// Deletes all [NupeMediaFile]s in the list and returns the deleted rows.
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  Future<List<NupeMediaFile>> delete(
    _i1.DatabaseSession session,
    List<NupeMediaFile> rows, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.delete<NupeMediaFile>(
      rows,
      transaction: transaction,
    );
  }

  /// Deletes a single [NupeMediaFile].
  Future<NupeMediaFile> deleteRow(
    _i1.DatabaseSession session,
    NupeMediaFile row, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NupeMediaFile>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  Future<List<NupeMediaFile>> deleteWhere(
    _i1.DatabaseSession session, {
    required _i1.WhereExpressionBuilder<NupeMediaFileTable> where,
    _i1.Transaction? transaction,
  }) async {
    return session.db.deleteWhere<NupeMediaFile>(
      where: where(NupeMediaFile.t),
      transaction: transaction,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeMediaFileTable>? where,
    int? limit,
    _i1.Transaction? transaction,
  }) async {
    return session.db.count<NupeMediaFile>(
      where: where?.call(NupeMediaFile.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NupeMediaFile] rows matching the [where] expression.
  Future<void> lockRows(
    _i1.DatabaseSession session, {
    required _i1.WhereExpressionBuilder<NupeMediaFileTable> where,
    required _i1.LockMode lockMode,
    required _i1.Transaction transaction,
    _i1.LockBehavior lockBehavior = _i1.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NupeMediaFile>(
      where: where(NupeMediaFile.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
