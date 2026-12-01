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

/// A song a listener asked for, reviewed in Nupe Studio.
abstract class NupeSongRequest
    implements _i1.TableRow<int?>, _i1.ProtocolSerialization {
  NupeSongRequest._({
    this.id,
    required this.title,
    this.artist,
    this.note,
    required this.listenerId,
    String? status,
    required this.createdAt,
    this.resolvedAt,
  }) : status = status ?? 'pending';

  factory NupeSongRequest({
    int? id,
    required String title,
    String? artist,
    String? note,
    required int listenerId,
    String? status,
    required DateTime createdAt,
    DateTime? resolvedAt,
  }) = _NupeSongRequestImpl;

  factory NupeSongRequest.fromJson(Map<String, dynamic> jsonSerialization) {
    return NupeSongRequest(
      id: jsonSerialization['id'] as int?,
      title: jsonSerialization['title'] as String,
      artist: jsonSerialization['artist'] as String?,
      note: jsonSerialization['note'] as String?,
      listenerId: jsonSerialization['listenerId'] as int,
      status: jsonSerialization['status'] as String?,
      createdAt: _i1.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      resolvedAt: jsonSerialization['resolvedAt'] == null
          ? null
          : _i1.DateTimeJsonExtension.fromJson(jsonSerialization['resolvedAt']),
    );
  }

  static final t = NupeSongRequestTable();

  static const db = NupeSongRequestRepository._();

  @override
  int? id;

  String title;

  String? artist;

  String? note;

  int listenerId;

  /// "pending", "added" or "declined".
  String status;

  DateTime createdAt;

  DateTime? resolvedAt;

  @override
  _i1.Table<int?> get table => t;

  /// Returns a shallow copy of this [NupeSongRequest]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  NupeSongRequest copyWith({
    int? id,
    String? title,
    String? artist,
    String? note,
    int? listenerId,
    String? status,
    DateTime? createdAt,
    DateTime? resolvedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NupeSongRequest',
      if (id != null) 'id': id,
      'title': title,
      if (artist != null) 'artist': artist,
      if (note != null) 'note': note,
      'listenerId': listenerId,
      'status': status,
      'createdAt': createdAt.toJson(),
      if (resolvedAt != null) 'resolvedAt': resolvedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static NupeSongRequestInclude include() {
    return NupeSongRequestInclude._();
  }

  static NupeSongRequestIncludeList includeList({
    _i1.WhereExpressionBuilder<NupeSongRequestTable>? where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeSongRequestTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeSongRequestTable>? orderByList,
    NupeSongRequestInclude? include,
  }) {
    return NupeSongRequestIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NupeSongRequest.t),
      orderDescending: orderDescending,
      orderByList: orderByList?.call(NupeSongRequest.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _i1.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NupeSongRequestImpl extends NupeSongRequest {
  _NupeSongRequestImpl({
    int? id,
    required String title,
    String? artist,
    String? note,
    required int listenerId,
    String? status,
    required DateTime createdAt,
    DateTime? resolvedAt,
  }) : super._(
         id: id,
         title: title,
         artist: artist,
         note: note,
         listenerId: listenerId,
         status: status,
         createdAt: createdAt,
         resolvedAt: resolvedAt,
       );

  /// Returns a shallow copy of this [NupeSongRequest]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  @override
  NupeSongRequest copyWith({
    Object? id = _Undefined,
    String? title,
    Object? artist = _Undefined,
    Object? note = _Undefined,
    int? listenerId,
    String? status,
    DateTime? createdAt,
    Object? resolvedAt = _Undefined,
  }) {
    return NupeSongRequest(
      id: id is int? ? id : this.id,
      title: title ?? this.title,
      artist: artist is String? ? artist : this.artist,
      note: note is String? ? note : this.note,
      listenerId: listenerId ?? this.listenerId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt is DateTime? ? resolvedAt : this.resolvedAt,
    );
  }
}

class NupeSongRequestUpdateTable extends _i1.UpdateTable<NupeSongRequestTable> {
  NupeSongRequestUpdateTable(super.table);

  _i1.ColumnValue<String, String> title(String value) => _i1.ColumnValue(
    table.title,
    value,
  );

  _i1.ColumnValue<String, String> artist(String? value) => _i1.ColumnValue(
    table.artist,
    value,
  );

  _i1.ColumnValue<String, String> note(String? value) => _i1.ColumnValue(
    table.note,
    value,
  );

  _i1.ColumnValue<int, int> listenerId(int value) => _i1.ColumnValue(
    table.listenerId,
    value,
  );

  _i1.ColumnValue<String, String> status(String value) => _i1.ColumnValue(
    table.status,
    value,
  );

  _i1.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _i1.ColumnValue(
        table.createdAt,
        value,
      );

  _i1.ColumnValue<DateTime, DateTime> resolvedAt(DateTime? value) =>
      _i1.ColumnValue(
        table.resolvedAt,
        value,
      );
}

class NupeSongRequestTable extends _i1.Table<int?> {
  NupeSongRequestTable({super.tableRelation})
    : super(tableName: 'nupe_song_request') {
    updateTable = NupeSongRequestUpdateTable(this);
    title = _i1.ColumnString(
      'title',
      this,
    );
    artist = _i1.ColumnString(
      'artist',
      this,
    );
    note = _i1.ColumnString(
      'note',
      this,
    );
    listenerId = _i1.ColumnInt(
      'listenerId',
      this,
    );
    status = _i1.ColumnString(
      'status',
      this,
      hasDefault: true,
    );
    createdAt = _i1.ColumnDateTime(
      'createdAt',
      this,
    );
    resolvedAt = _i1.ColumnDateTime(
      'resolvedAt',
      this,
    );
  }

  late final NupeSongRequestUpdateTable updateTable;

  late final _i1.ColumnString title;

  late final _i1.ColumnString artist;

  late final _i1.ColumnString note;

  late final _i1.ColumnInt listenerId;

  /// "pending", "added" or "declined".
  late final _i1.ColumnString status;

  late final _i1.ColumnDateTime createdAt;

  late final _i1.ColumnDateTime resolvedAt;

  @override
  List<_i1.Column> get columns => [
    id,
    title,
    artist,
    note,
    listenerId,
    status,
    createdAt,
    resolvedAt,
  ];
}

class NupeSongRequestInclude extends _i1.IncludeObject {
  NupeSongRequestInclude._();

  @override
  Map<String, _i1.Include?> get includes => {};

  @override
  _i1.Table<int?> get table => NupeSongRequest.t;
}

class NupeSongRequestIncludeList extends _i1.IncludeList {
  NupeSongRequestIncludeList._({
    _i1.WhereExpressionBuilder<NupeSongRequestTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderDescending,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NupeSongRequest.t);
  }

  @override
  Map<String, _i1.Include?> get includes => include?.includes ?? {};

  @override
  _i1.Table<int?> get table => NupeSongRequest.t;
}

class NupeSongRequestRepository {
  const NupeSongRequestRepository._();

  /// Returns a list of [NupeSongRequest]s matching the given query parameters.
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
  Future<List<NupeSongRequest>> find(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeSongRequestTable>? where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeSongRequestTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeSongRequestTable>? orderByList,
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NupeSongRequest>(
      where: where?.call(NupeSongRequest.t),
      orderBy: orderBy?.call(NupeSongRequest.t),
      orderByList: orderByList?.call(NupeSongRequest.t),
      orderDescending: orderDescending,
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Returns the first matching [NupeSongRequest] matching the given query parameters.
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
  Future<NupeSongRequest?> findFirstRow(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeSongRequestTable>? where,
    int? offset,
    _i1.OrderByBuilder<NupeSongRequestTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeSongRequestTable>? orderByList,
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NupeSongRequest>(
      where: where?.call(NupeSongRequest.t),
      orderBy: orderBy?.call(NupeSongRequest.t),
      orderByList: orderByList?.call(NupeSongRequest.t),
      orderDescending: orderDescending,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NupeSongRequest] by its [id] or null if no such row exists.
  Future<NupeSongRequest?> findById(
    _i1.DatabaseSession session,
    int id, {
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NupeSongRequest>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NupeSongRequest]s in the list and returns the inserted rows.
  ///
  /// The returned [NupeSongRequest]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  Future<List<NupeSongRequest>> insert(
    _i1.DatabaseSession session,
    List<NupeSongRequest> rows, {
    _i1.Transaction? transaction,
    bool ignoreConflicts = false,
  }) async {
    return session.db.insert<NupeSongRequest>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
    );
  }

  /// Inserts a single [NupeSongRequest] and returns the inserted row.
  ///
  /// The returned [NupeSongRequest] will have its `id` field set.
  Future<NupeSongRequest> insertRow(
    _i1.DatabaseSession session,
    NupeSongRequest row, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.insertRow<NupeSongRequest>(
      row,
      transaction: transaction,
    );
  }

  /// Updates all [NupeSongRequest]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  Future<List<NupeSongRequest>> update(
    _i1.DatabaseSession session,
    List<NupeSongRequest> rows, {
    _i1.ColumnSelections<NupeSongRequestTable>? columns,
    _i1.Transaction? transaction,
  }) async {
    return session.db.update<NupeSongRequest>(
      rows,
      columns: columns?.call(NupeSongRequest.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NupeSongRequest]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NupeSongRequest> updateRow(
    _i1.DatabaseSession session,
    NupeSongRequest row, {
    _i1.ColumnSelections<NupeSongRequestTable>? columns,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateRow<NupeSongRequest>(
      row,
      columns: columns?.call(NupeSongRequest.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NupeSongRequest] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NupeSongRequest?> updateById(
    _i1.DatabaseSession session,
    int id, {
    required _i1.ColumnValueListBuilder<NupeSongRequestUpdateTable>
    columnValues,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateById<NupeSongRequest>(
      id,
      columnValues: columnValues(NupeSongRequest.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NupeSongRequest]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  Future<List<NupeSongRequest>> updateWhere(
    _i1.DatabaseSession session, {
    required _i1.ColumnValueListBuilder<NupeSongRequestUpdateTable>
    columnValues,
    required _i1.WhereExpressionBuilder<NupeSongRequestTable> where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeSongRequestTable>? orderBy,
    _i1.OrderByListBuilder<NupeSongRequestTable>? orderByList,
    bool orderDescending = false,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateWhere<NupeSongRequest>(
      columnValues: columnValues(NupeSongRequest.t.updateTable),
      where: where(NupeSongRequest.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NupeSongRequest.t),
      orderByList: orderByList?.call(NupeSongRequest.t),
      orderDescending: orderDescending,
      transaction: transaction,
    );
  }

  /// Deletes all [NupeSongRequest]s in the list and returns the deleted rows.
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  Future<List<NupeSongRequest>> delete(
    _i1.DatabaseSession session,
    List<NupeSongRequest> rows, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.delete<NupeSongRequest>(
      rows,
      transaction: transaction,
    );
  }

  /// Deletes a single [NupeSongRequest].
  Future<NupeSongRequest> deleteRow(
    _i1.DatabaseSession session,
    NupeSongRequest row, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NupeSongRequest>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  Future<List<NupeSongRequest>> deleteWhere(
    _i1.DatabaseSession session, {
    required _i1.WhereExpressionBuilder<NupeSongRequestTable> where,
    _i1.Transaction? transaction,
  }) async {
    return session.db.deleteWhere<NupeSongRequest>(
      where: where(NupeSongRequest.t),
      transaction: transaction,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeSongRequestTable>? where,
    int? limit,
    _i1.Transaction? transaction,
  }) async {
    return session.db.count<NupeSongRequest>(
      where: where?.call(NupeSongRequest.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NupeSongRequest] rows matching the [where] expression.
  Future<void> lockRows(
    _i1.DatabaseSession session, {
    required _i1.WhereExpressionBuilder<NupeSongRequestTable> where,
    required _i1.LockMode lockMode,
    required _i1.Transaction transaction,
    _i1.LockBehavior lockBehavior = _i1.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NupeSongRequest>(
      where: where(NupeSongRequest.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
