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

/// One song, album, artist, genre or playlist of the Nupe Songs catalog.
abstract class NupeCatalogItem
    implements _i1.TableRow<int?>, _i1.ProtocolSerialization {
  NupeCatalogItem._({
    this.id,
    required this.kind,
    required this.itemId,
    required this.data,
    int? streams,
    int? downloads,
    required this.updatedAt,
  }) : streams = streams ?? 0,
       downloads = downloads ?? 0;

  factory NupeCatalogItem({
    int? id,
    required String kind,
    required int itemId,
    required String data,
    int? streams,
    int? downloads,
    required DateTime updatedAt,
  }) = _NupeCatalogItemImpl;

  factory NupeCatalogItem.fromJson(Map<String, dynamic> jsonSerialization) {
    return NupeCatalogItem(
      id: jsonSerialization['id'] as int?,
      kind: jsonSerialization['kind'] as String,
      itemId: jsonSerialization['itemId'] as int,
      data: jsonSerialization['data'] as String,
      streams: jsonSerialization['streams'] as int?,
      downloads: jsonSerialization['downloads'] as int?,
      updatedAt: _i1.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  static final t = NupeCatalogItemTable();

  static const db = NupeCatalogItemRepository._();

  @override
  int? id;

  /// "song", "album", "artist", "genre", "playlist", or "meta" (bookkeeping).
  String kind;

  /// Public id of the item, unique within its kind.
  int itemId;

  /// The item as JSON, in the shape served by the REST API.
  String data;

  /// Play / download totals (songs only).
  int streams;

  int downloads;

  DateTime updatedAt;

  @override
  _i1.Table<int?> get table => t;

  /// Returns a shallow copy of this [NupeCatalogItem]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  NupeCatalogItem copyWith({
    int? id,
    String? kind,
    int? itemId,
    String? data,
    int? streams,
    int? downloads,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NupeCatalogItem',
      if (id != null) 'id': id,
      'kind': kind,
      'itemId': itemId,
      'data': data,
      'streams': streams,
      'downloads': downloads,
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static NupeCatalogItemInclude include() {
    return NupeCatalogItemInclude._();
  }

  static NupeCatalogItemIncludeList includeList({
    _i1.WhereExpressionBuilder<NupeCatalogItemTable>? where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeCatalogItemTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeCatalogItemTable>? orderByList,
    NupeCatalogItemInclude? include,
  }) {
    return NupeCatalogItemIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NupeCatalogItem.t),
      orderDescending: orderDescending,
      orderByList: orderByList?.call(NupeCatalogItem.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _i1.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NupeCatalogItemImpl extends NupeCatalogItem {
  _NupeCatalogItemImpl({
    int? id,
    required String kind,
    required int itemId,
    required String data,
    int? streams,
    int? downloads,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         kind: kind,
         itemId: itemId,
         data: data,
         streams: streams,
         downloads: downloads,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [NupeCatalogItem]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  @override
  NupeCatalogItem copyWith({
    Object? id = _Undefined,
    String? kind,
    int? itemId,
    String? data,
    int? streams,
    int? downloads,
    DateTime? updatedAt,
  }) {
    return NupeCatalogItem(
      id: id is int? ? id : this.id,
      kind: kind ?? this.kind,
      itemId: itemId ?? this.itemId,
      data: data ?? this.data,
      streams: streams ?? this.streams,
      downloads: downloads ?? this.downloads,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class NupeCatalogItemUpdateTable extends _i1.UpdateTable<NupeCatalogItemTable> {
  NupeCatalogItemUpdateTable(super.table);

  _i1.ColumnValue<String, String> kind(String value) => _i1.ColumnValue(
    table.kind,
    value,
  );

  _i1.ColumnValue<int, int> itemId(int value) => _i1.ColumnValue(
    table.itemId,
    value,
  );

  _i1.ColumnValue<String, String> data(String value) => _i1.ColumnValue(
    table.data,
    value,
  );

  _i1.ColumnValue<int, int> streams(int value) => _i1.ColumnValue(
    table.streams,
    value,
  );

  _i1.ColumnValue<int, int> downloads(int value) => _i1.ColumnValue(
    table.downloads,
    value,
  );

  _i1.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _i1.ColumnValue(
        table.updatedAt,
        value,
      );
}

class NupeCatalogItemTable extends _i1.Table<int?> {
  NupeCatalogItemTable({super.tableRelation})
    : super(tableName: 'nupe_catalog_item') {
    updateTable = NupeCatalogItemUpdateTable(this);
    kind = _i1.ColumnString(
      'kind',
      this,
    );
    itemId = _i1.ColumnInt(
      'itemId',
      this,
    );
    data = _i1.ColumnString(
      'data',
      this,
    );
    streams = _i1.ColumnInt(
      'streams',
      this,
      hasDefault: true,
    );
    downloads = _i1.ColumnInt(
      'downloads',
      this,
      hasDefault: true,
    );
    updatedAt = _i1.ColumnDateTime(
      'updatedAt',
      this,
    );
  }

  late final NupeCatalogItemUpdateTable updateTable;

  /// "song", "album", "artist", "genre", "playlist", or "meta" (bookkeeping).
  late final _i1.ColumnString kind;

  /// Public id of the item, unique within its kind.
  late final _i1.ColumnInt itemId;

  /// The item as JSON, in the shape served by the REST API.
  late final _i1.ColumnString data;

  /// Play / download totals (songs only).
  late final _i1.ColumnInt streams;

  late final _i1.ColumnInt downloads;

  late final _i1.ColumnDateTime updatedAt;

  @override
  List<_i1.Column> get columns => [
    id,
    kind,
    itemId,
    data,
    streams,
    downloads,
    updatedAt,
  ];
}

class NupeCatalogItemInclude extends _i1.IncludeObject {
  NupeCatalogItemInclude._();

  @override
  Map<String, _i1.Include?> get includes => {};

  @override
  _i1.Table<int?> get table => NupeCatalogItem.t;
}

class NupeCatalogItemIncludeList extends _i1.IncludeList {
  NupeCatalogItemIncludeList._({
    _i1.WhereExpressionBuilder<NupeCatalogItemTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderDescending,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NupeCatalogItem.t);
  }

  @override
  Map<String, _i1.Include?> get includes => include?.includes ?? {};

  @override
  _i1.Table<int?> get table => NupeCatalogItem.t;
}

class NupeCatalogItemRepository {
  const NupeCatalogItemRepository._();

  /// Returns a list of [NupeCatalogItem]s matching the given query parameters.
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
  Future<List<NupeCatalogItem>> find(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeCatalogItemTable>? where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeCatalogItemTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeCatalogItemTable>? orderByList,
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NupeCatalogItem>(
      where: where?.call(NupeCatalogItem.t),
      orderBy: orderBy?.call(NupeCatalogItem.t),
      orderByList: orderByList?.call(NupeCatalogItem.t),
      orderDescending: orderDescending,
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Returns the first matching [NupeCatalogItem] matching the given query parameters.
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
  Future<NupeCatalogItem?> findFirstRow(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeCatalogItemTable>? where,
    int? offset,
    _i1.OrderByBuilder<NupeCatalogItemTable>? orderBy,
    bool orderDescending = false,
    _i1.OrderByListBuilder<NupeCatalogItemTable>? orderByList,
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NupeCatalogItem>(
      where: where?.call(NupeCatalogItem.t),
      orderBy: orderBy?.call(NupeCatalogItem.t),
      orderByList: orderByList?.call(NupeCatalogItem.t),
      orderDescending: orderDescending,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NupeCatalogItem] by its [id] or null if no such row exists.
  Future<NupeCatalogItem?> findById(
    _i1.DatabaseSession session,
    int id, {
    _i1.Transaction? transaction,
    _i1.LockMode? lockMode,
    _i1.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NupeCatalogItem>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NupeCatalogItem]s in the list and returns the inserted rows.
  ///
  /// The returned [NupeCatalogItem]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  Future<List<NupeCatalogItem>> insert(
    _i1.DatabaseSession session,
    List<NupeCatalogItem> rows, {
    _i1.Transaction? transaction,
    bool ignoreConflicts = false,
  }) async {
    return session.db.insert<NupeCatalogItem>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
    );
  }

  /// Inserts a single [NupeCatalogItem] and returns the inserted row.
  ///
  /// The returned [NupeCatalogItem] will have its `id` field set.
  Future<NupeCatalogItem> insertRow(
    _i1.DatabaseSession session,
    NupeCatalogItem row, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.insertRow<NupeCatalogItem>(
      row,
      transaction: transaction,
    );
  }

  /// Updates all [NupeCatalogItem]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  Future<List<NupeCatalogItem>> update(
    _i1.DatabaseSession session,
    List<NupeCatalogItem> rows, {
    _i1.ColumnSelections<NupeCatalogItemTable>? columns,
    _i1.Transaction? transaction,
  }) async {
    return session.db.update<NupeCatalogItem>(
      rows,
      columns: columns?.call(NupeCatalogItem.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NupeCatalogItem]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NupeCatalogItem> updateRow(
    _i1.DatabaseSession session,
    NupeCatalogItem row, {
    _i1.ColumnSelections<NupeCatalogItemTable>? columns,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateRow<NupeCatalogItem>(
      row,
      columns: columns?.call(NupeCatalogItem.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NupeCatalogItem] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NupeCatalogItem?> updateById(
    _i1.DatabaseSession session,
    int id, {
    required _i1.ColumnValueListBuilder<NupeCatalogItemUpdateTable>
    columnValues,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateById<NupeCatalogItem>(
      id,
      columnValues: columnValues(NupeCatalogItem.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NupeCatalogItem]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  Future<List<NupeCatalogItem>> updateWhere(
    _i1.DatabaseSession session, {
    required _i1.ColumnValueListBuilder<NupeCatalogItemUpdateTable>
    columnValues,
    required _i1.WhereExpressionBuilder<NupeCatalogItemTable> where,
    int? limit,
    int? offset,
    _i1.OrderByBuilder<NupeCatalogItemTable>? orderBy,
    _i1.OrderByListBuilder<NupeCatalogItemTable>? orderByList,
    bool orderDescending = false,
    _i1.Transaction? transaction,
  }) async {
    return session.db.updateWhere<NupeCatalogItem>(
      columnValues: columnValues(NupeCatalogItem.t.updateTable),
      where: where(NupeCatalogItem.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NupeCatalogItem.t),
      orderByList: orderByList?.call(NupeCatalogItem.t),
      orderDescending: orderDescending,
      transaction: transaction,
    );
  }

  /// Deletes all [NupeCatalogItem]s in the list and returns the deleted rows.
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  Future<List<NupeCatalogItem>> delete(
    _i1.DatabaseSession session,
    List<NupeCatalogItem> rows, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.delete<NupeCatalogItem>(
      rows,
      transaction: transaction,
    );
  }

  /// Deletes a single [NupeCatalogItem].
  Future<NupeCatalogItem> deleteRow(
    _i1.DatabaseSession session,
    NupeCatalogItem row, {
    _i1.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NupeCatalogItem>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  Future<List<NupeCatalogItem>> deleteWhere(
    _i1.DatabaseSession session, {
    required _i1.WhereExpressionBuilder<NupeCatalogItemTable> where,
    _i1.Transaction? transaction,
  }) async {
    return session.db.deleteWhere<NupeCatalogItem>(
      where: where(NupeCatalogItem.t),
      transaction: transaction,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _i1.DatabaseSession session, {
    _i1.WhereExpressionBuilder<NupeCatalogItemTable>? where,
    int? limit,
    _i1.Transaction? transaction,
  }) async {
    return session.db.count<NupeCatalogItem>(
      where: where?.call(NupeCatalogItem.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NupeCatalogItem] rows matching the [where] expression.
  Future<void> lockRows(
    _i1.DatabaseSession session, {
    required _i1.WhereExpressionBuilder<NupeCatalogItemTable> where,
    required _i1.LockMode lockMode,
    required _i1.Transaction transaction,
    _i1.LockBehavior lockBehavior = _i1.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NupeCatalogItem>(
      where: where(NupeCatalogItem.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
