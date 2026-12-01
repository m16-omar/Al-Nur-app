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
import 'dart:typed_data' as _i2;

/// One piece of an uploaded file. All pieces are chunkSize long but the last.
abstract class NupeMediaChunk
    implements _i1.TableRow<int?>, _i1.ProtocolSerialization {
  NupeMediaChunk._({
    this.id,
    required this.fileId,
    required this.chunkIndex,
    required this.data,
  });

  factory NupeMediaChunk({
    int? id,
    required int fileId,
    required int chunkIndex,
    required _i2.ByteData data,
  }) = _NupeMediaChunkImpl;

  factory NupeMediaChunk.fromJson(Map<String, dynamic> jsonSerialization) {
    return NupeMediaChunk(
      id: jsonSerialization['id'] as int?,
      fileId: jsonSerialization['fileId'] as int,
      chunkIndex: jsonSerialization['chunkIndex'] as int,
      data: _i1.ByteDataJsonExtension.fromJson(jsonSerialization['data']),
    );
  }

  static final t = NupeMediaChunkTable();

  static const db = NupeMediaChunkRepository._();

  @override
  int? id;

  int fileId;

  int chunkIndex;

  _i2.ByteData data;

  @override
  _i1.Table<int?> get table => t;

  /// Returns a shallow copy of this [NupeMediaChunk]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  NupeMediaChunk copyWith({
    int? id,
    int? fileId,
    int? chunkIndex,
    _i2.ByteData? data,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NupeMediaChunk',
      if (id != null) 'id': id,
      'fileId': fileId,
      'chunkIndex': chunkIndex,
      'data': data.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static NupeMediaChunkInclude include() {
    return NupeMediaChunkInclude._();
  }

  static NupeMediaChunkIncludeList includeList({
    _i1.WhereExpressionBuilder<NupeMediaChunkTable>? where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeMediaChunkTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeMediaChunkTable>? orderByList,
    NupeMediaChunkInclude? include,
  }) {
    return NupeMediaChunkIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NupeMediaChunk.t),
      orderDescending: orderDescending,
      orderByList: orderByList?.call(NupeMediaChunk.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _i1.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NupeMediaChunkImpl extends NupeMediaChunk {
  _NupeMediaChunkImpl({
    int? id,
    required int fileId,
    required int chunkIndex,
    required _i2.ByteData data,
  }) : super._(
         id: id,
         fileId: fileId,
         chunkIndex: chunkIndex,
         data: data,
       );

  /// Returns a shallow copy of this [NupeMediaChunk]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  @override
  NupeMediaChunk copyWith({
    Object? id = _Undefined,
    int? fileId,
    int? chunkIndex,
    _i2.ByteData? data,
  }) {
    return NupeMediaChunk(
      id: id is int? ? id : this.id,
      fileId: fileId ?? this.fileId,
      chunkIndex: chunkIndex ?? this.chunkIndex,
      data: data ?? this.data.clone(),
    );
  }
}

class NupeMediaChunkUpdateTable extends _i1.UpdateTable<NupeMediaChunkTable> {
  NupeMediaChunkUpdateTable(super.table);

  _i1.ColumnValue<int, int> fileId(int value) => _i1.ColumnValue(
    table.fileId,
    value,
  );

  _i1.ColumnValue<int, int> chunkIndex(int value) => _i1.ColumnValue(
    table.chunkIndex,
    value,
  );

  _i1.ColumnValue<_i2.ByteData, _i2.ByteData> data(_i2.ByteData value) =>
      _i1.ColumnValue(
        table.data,
        value,
      );
}

class NupeMediaChunkTable extends _i1.Table<int?> {
  NupeMediaChunkTable({super.tableRelation})
    : super(tableName: 'nupe_media_chunk') {
    updateTable = NupeMediaChunkUpdateTable(this);
    fileId = _i1.ColumnInt(
      'fileId',
      this,
    );
    chunkIndex = _i1.ColumnInt(
      'chunkIndex',
      this,
    );
    data = _i1.ColumnByteData(
      'data',
      this,
    );
  }

  late final NupeMediaChunkUpdateTable updateTable;

  late final _i1.ColumnInt fileId;

  late final _i1.ColumnInt chunkIndex;

  late final _i1.ColumnByteData data;

  @override
  List<_i1.Column> get columns => [
    id,
    fileId,
    chunkIndex,
    data,
  ];
}

class NupeMediaChunkInclude extends _i1.IncludeObject {
  NupeMediaChunkInclude._();

  @override
  Map<String, _i1.Include?> get includes => {};

  @override
  _i1.Table<int?> get table => NupeMediaChunk.t;
}

class NupeMediaChunkIncludeList extends _i1.IncludeList {
  NupeMediaChunkIncludeList._({
    _i1.WhereExpressionBuilder<NupeMediaChunkTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderDescending,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NupeMediaChunk.t);
  }

  @override
  Map<String, _i1.Include?> get includes => include?.includes ?? {};

  @override
  _i1.Table<int?> get table => NupeMediaChunk.t;
}

class NupeMediaChunkRepository {
  const NupeMediaChunkRepository._();

  /// Returns a list of [NupeMediaChunk]s matching the given query parameters.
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
  Future<List<NupeMediaChunk>> find(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeMediaChunkTable>? where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeMediaChunkTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeMediaChunkTable>? orderByList,
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NupeMediaChunk>(
      where: where?.call(NupeMediaChunk.t),
      orderBy: orderBy?.call(NupeMediaChunk.t),
      orderByList: orderByList?.call(NupeMediaChunk.t),
      orderDescending: orderDescending,
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Returns the first matching [NupeMediaChunk] matching the given query parameters.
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
  Future<NupeMediaChunk?> findFirstRow(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeMediaChunkTable>? where,
    int? offset,
    _i1.OrderByBuilder<NupeMediaChunkTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeMediaChunkTable>? orderByList,
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NupeMediaChunk>(
      where: where?.call(NupeMediaChunk.t),
      orderBy: orderBy?.call(NupeMediaChunk.t),
      orderByList: orderByList?.call(NupeMediaChunk.t),
      orderDescending: orderDescending,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NupeMediaChunk] by its [id] or null if no such row exists.
  Future<NupeMediaChunk?> findById(
    _i1.DatabaseSession session,
    int id, {
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NupeMediaChunk>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NupeMediaChunk]s in the list and returns the inserted rows.
  ///
  /// The returned [NupeMediaChunk]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  Future<List<NupeMediaChunk>> insert(
    _i1.DatabaseSession session,
    List<NupeMediaChunk> rows, {
    _i1.Transaction? transaction,
    bool ignoreConflicts = false,
  }) async {
    return session.db.insert<NupeMediaChunk>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
    );
  }

  /// Inserts a single [NupeMediaChunk] and returns the inserted row.
  ///
  /// The returned [NupeMediaChunk] will have its `id` field set.
  Future<NupeMediaChunk> insertRow(
    _i1.DatabaseSession session,
    NupeMediaChunk row, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.insertRow<NupeMediaChunk>(
      row,
      transaction: transaction,
    );
  }

  /// Updates all [NupeMediaChunk]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  Future<List<NupeMediaChunk>> update(
    _i1.DatabaseSession session,
    List<NupeMediaChunk> rows, {
    _i1.ColumnSelections<NupeMediaChunkTable>? columns,
    _i1.Transaction? transaction,
  }) async {
    return session.db.update<NupeMediaChunk>(
      rows,
      columns: columns?.call(NupeMediaChunk.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NupeMediaChunk]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NupeMediaChunk> updateRow(
    _i1.DatabaseSession session,
    NupeMediaChunk row, {
    _i1.ColumnSelections<NupeMediaChunkTable>? columns,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateRow<NupeMediaChunk>(
      row,
      columns: columns?.call(NupeMediaChunk.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NupeMediaChunk] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NupeMediaChunk?> updateById(
    _i1.DatabaseSession session,
    int id, {
    required _i1.ColumnValueListBuilder<NupeMediaChunkUpdateTable> columnValues,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateById<NupeMediaChunk>(
      id,
      columnValues: columnValues(NupeMediaChunk.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NupeMediaChunk]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  Future<List<NupeMediaChunk>> updateWhere(
    _i1.DatabaseSession session, {
    required _i1.ColumnValueListBuilder<NupeMediaChunkUpdateTable> columnValues,
    required _i1.WhereExpressionBuilder<NupeMediaChunkTable> where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeMediaChunkTable>? orderBy,
    _i1.OrderByListBuilder<NupeMediaChunkTable>? orderByList,
    bool orderDescending = false,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateWhere<NupeMediaChunk>(
      columnValues: columnValues(NupeMediaChunk.t.updateTable),
      where: where(NupeMediaChunk.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NupeMediaChunk.t),
      orderByList: orderByList?.call(NupeMediaChunk.t),
      orderDescending: orderDescending,
      transaction: transaction,
    );
  }

  /// Deletes all [NupeMediaChunk]s in the list and returns the deleted rows.
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  Future<List<NupeMediaChunk>> delete(
    _i1.DatabaseSession session,
    List<NupeMediaChunk> rows, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.delete<NupeMediaChunk>(
      rows,
      transaction: transaction,
    );
  }

  /// Deletes a single [NupeMediaChunk].
  Future<NupeMediaChunk> deleteRow(
    _i1.DatabaseSession session,
    NupeMediaChunk row, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NupeMediaChunk>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  Future<List<NupeMediaChunk>> deleteWhere(
    _i1.DatabaseSession session, {
    required _i1.WhereExpressionBuilder<NupeMediaChunkTable> where,
    _i1.Transaction? transaction,
  }) async {
    return session.db.deleteWhere<NupeMediaChunk>(
      where: where(NupeMediaChunk.t),
      transaction: transaction,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeMediaChunkTable>? where,
    int? limit,
    _i1.Transaction? transaction,
  }) async {
    return session.db.count<NupeMediaChunk>(
      where: where?.call(NupeMediaChunk.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NupeMediaChunk] rows matching the [where] expression.
  Future<void> lockRows(
    _i1.DatabaseSession session, {
    required _i1.WhereExpressionBuilder<NupeMediaChunkTable> where,
    required _i1.LockMode lockMode,
    required _i1.Transaction transaction,
    _i1.LockBehavior lockBehavior = _i1.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NupeMediaChunk>(
      where: where(NupeMediaChunk.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
