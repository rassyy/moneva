// CRUD dasar per tabel. Tiap file DAO di folder ini extends BaseDao,
// isi table name + query khusus fitur kalau perlu.

import 'package:sqflite/sqflite.dart';

export 'package:sqflite/sqflite.dart' show Database;

class BaseDao {
  BaseDao(this.db, this.table);

  final Database db;
  final String table;

  Future<int> insert(Map<String, Object?> row) => db.insert(table, row);

  Future<int> update(int id, Map<String, Object?> row) =>
      db.update(table, row, where: 'id = ?', whereArgs: [id]);

  Future<int> delete(int id) =>
      db.delete(table, where: 'id = ?', whereArgs: [id]);

  Future<Map<String, Object?>?> byId(int id) async {
    final rows = await db.query(
      table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<Map<String, Object?>>> all({String? orderBy}) =>
      db.query(table, orderBy: orderBy);

  Future<int> count() async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    return (rows.first['c'] as int?) ?? 0;
  }
}
