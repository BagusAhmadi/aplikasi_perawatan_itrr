import 'dart:convert';
import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'genset_model.dart';

class GensetDatabase {
  // Menyimpan instance database per nama DB
  static final Map<String, Database> _dbMap = {};

  // Mendapatkan database sesuai nama
  static Future<Database> getDatabase(String namaDB) async {
    if (_dbMap.containsKey(namaDB) && _dbMap[namaDB]!.isOpen) {
      return _dbMap[namaDB]!;
    }
    final db = await _initDb(namaDB);
    _dbMap[namaDB] = db;
    return db;
  }

  static Future<Database> _initDb(String namaDB) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, '$namaDB.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE pengujian (
            id TEXT PRIMARY KEY,
            tanggal TEXT,
            gedung TEXT,
            radio_sebelum TEXT,
            angka_saat TEXT,
            pelaksana TEXT,
            catatan TEXT
          )
        ''');
      },
    );
  }

  // ==========================================
  // SIMPAN DATA
  // ==========================================
  static Future<void> simpan(String namaDB, GensetModel data) async {
    final db = await getDatabase(namaDB);
    await db.insert(
      'pengujian',
      {
        'id': data.id,
        'tanggal': data.tanggal.toIso8601String(),
        'gedung': data.gedung,
        'radio_sebelum': jsonEncode(data.radioSebelum),
        'angka_saat': jsonEncode(data.angkaSaat),
        'pelaksana': data.pelaksana.join('|'),
        'catatan': data.catatan,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ==========================================
  // BACA SEMUA DATA
  // ==========================================
  static Future<List<GensetModel>> bacaSemua(String namaDB) async {
    final db = await getDatabase(namaDB);
    final List<Map<String, dynamic>> maps = await db.query(
      'pengujian',
      orderBy: 'tanggal DESC',
    );

    return List.generate(maps.length, (i) {
      final Map<String, dynamic> radioRaw = jsonDecode(maps[i]['radio_sebelum']?.toString() ?? '{}');
      final Map<String, dynamic> angkaRaw = jsonDecode(maps[i]['angka_saat']?.toString() ?? '{}');

      Map<String, String> radioMap = {};
      radioRaw.forEach((key, value) => radioMap[key.toString()] = value.toString());
      
      Map<String, String> angkaMap = {};
      angkaRaw.forEach((key, value) => angkaMap[key.toString()] = value.toString());

      return GensetModel(
        id: maps[i]['id'].toString(),
        tanggal: DateTime.parse(maps[i]['tanggal'].toString()),
        gedung: maps[i]['gedung'].toString(),
        radioSebelum: radioMap,
        angkaSaat: angkaMap,
        pelaksana: maps[i]['pelaksana'].toString().split('|').where((s) => s.isNotEmpty).toList(),
        catatan: maps[i]['catatan']?.toString() ?? '',
        jenisPengujian: namaDB.contains('fumehood') ? 'Fume Hood' : 'Genset',
      );
    });
  }

  // ==========================================
  // HAPUS DATA
  // ==========================================
  static Future<void> hapus(String namaDB, String id) async {
    final db = await getDatabase(namaDB);
    await db.delete('pengujian', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================
  // CEK DUPLIKASI
  // ==========================================
  static Future<bool> cekIdExists(String namaDB, String id) async {
    final db = await getDatabase(namaDB);
    final result = await db.query('pengujian', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty;
  }

  // ==========================================
  // AMBIL HOUR METER OFF TERAKHIR
  // ==========================================
  static Future<String?> getHourMeterOffSebelumnya(String namaDB, {
    required String gedung,
    required DateTime tanggal,
  }) async {
    final db = await getDatabase(namaDB);
    
    final result = await db.query(
      'pengujian',
      where: 'gedung = ? AND tanggal < ?',
      whereArgs: [gedung, tanggal.toIso8601String()],
      orderBy: 'tanggal DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      final Map<String, dynamic> angkaJson = jsonDecode(result.first['angka_saat']?.toString() ?? '{}');
      final hourOff = angkaJson['Hour meter OFF']?.toString();
      if (hourOff != null && hourOff.trim().isNotEmpty && hourOff != '-') {
        return hourOff;
      }
    }
    return null;
  }

  // ==========================================
  // EKSPOR DATABASE
  // ==========================================
  static Future<File?> eksporDatabase({
    required String namaDB,
    required String namaFileEkspor,
    DateTime? filterTanggal,
    int? filterBulan,
    int? filterTahun,
  }) async {
    final db = await getDatabase(namaDB);
    String whereClause = '';
    List<dynamic> whereArgs = [];
    List<String> conditions = [];

    if (filterTanggal != null) {
      final start = DateTime(filterTanggal.year, filterTanggal.month, filterTanggal.day);
      final end = start.add(const Duration(days: 1));
      conditions.add('tanggal >= ? AND tanggal < ?');
      whereArgs.add(start.toIso8601String());
      whereArgs.add(end.toIso8601String());
    }

    if (filterBulan != null && filterTahun != null) {
      final start = DateTime(filterTahun, filterBulan, 1);
      final end = DateTime(filterTahun, filterBulan + 1, 1);
      conditions.add('tanggal >= ? AND tanggal < ?');
      whereArgs.add(start.toIso8601String());
      whereArgs.add(end.toIso8601String());
    }

    if (conditions.isNotEmpty) {
      whereClause = 'WHERE ${conditions.join(' AND ')}';
    }

    final List<Map<String, dynamic>> maps = await db.rawQuery(
      'SELECT * FROM pengujian $whereClause ORDER BY tanggal ASC',
      whereArgs,
    );

    if (maps.isEmpty) return null;

    // Buat file database sementara
    final tempDir = await getTemporaryDirectory();
    final tempPath = join(tempDir.path, '$namaFileEkspor.db');
    
    final tempFile = File(tempPath);
    if (await tempFile.exists()) await tempFile.delete();

    final tempDb = await openDatabase(tempPath, version: 1, onCreate: (db, version) async {
      await db.execute('''
          CREATE TABLE pengujian (
            id TEXT PRIMARY KEY,
            tanggal TEXT,
            gedung TEXT,
            radio_sebelum TEXT,
            angka_saat TEXT,
            pelaksana TEXT,
            catatan TEXT
          )
        ''');
    });

    for (var map in maps) {
      await tempDb.insert('pengujian', map);
    }
    await tempDb.close();

    return tempFile;
  }
}