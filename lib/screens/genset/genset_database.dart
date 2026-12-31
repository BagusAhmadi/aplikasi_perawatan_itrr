import 'dart:convert'; 
import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'genset_model.dart';

class GensetDatabase {
  static Database? _db;

  // ==========================================
  // BAGIAN 1: INISIALISASI DATABASE
  // ==========================================
  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'genset.db');

    return await openDatabase(
      path,
      version: 2, 
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE genset_pengujian (
            id TEXT PRIMARY KEY,
            tanggal TEXT,
            gedung TEXT,
            radio_sebelum TEXT,
            angka_saat TEXT,
            pelaksana TEXT,
            catatan TEXT,
            jenis_pengujian TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE genset_pengujian ADD COLUMN jenis_pengujian TEXT DEFAULT "Genset"');
        }
      },
    );
  }

  // ==========================================
  // BAGIAN 2: SIMPAN DATA
  // ==========================================
  static Future<void> simpan(GensetModel data) async {
    final db = await database;
    await db.insert(
      'genset_pengujian',
      {
        'id': data.id,
        'tanggal': data.tanggal.toIso8601String(),
        'gedung': data.gedung,
        'radio_sebelum': jsonEncode(data.radioSebelum), 
        'angka_saat': jsonEncode(data.angkaSaat),       
        'pelaksana': data.pelaksana.join('|'),
        'catatan': data.catatan,
        'jenis_pengujian': data.jenisPengujian,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ==========================================
  // BAGIAN 3: BACA SEMUA DATA
  // ==========================================
  static Future<List<GensetModel>> bacaSemua() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'genset_pengujian',
      orderBy: 'tanggal DESC',
    );

    return List.generate(maps.length, (i) {
      // Parse manual untuk menghindari error Object pada Map
      final Map<String, dynamic> radioRaw = jsonDecode(maps[i]['radio_sebelum'] ?? '{}');
      final Map<String, dynamic> angkaRaw = jsonDecode(maps[i]['angka_saat'] ?? '{}');

      Map<String, String> radioMap = {};
      radioRaw.forEach((key, value) {
        radioMap[key.toString()] = value.toString();
      });

      Map<String, String> angkaMap = {};
      angkaRaw.forEach((key, value) {
        angkaMap[key.toString()] = value.toString();
      });

      return GensetModel(
        id: maps[i]['id'].toString(),
        tanggal: DateTime.parse(maps[i]['tanggal'].toString()),
        gedung: maps[i]['gedung'].toString(),
        radioSebelum: radioMap,
        angkaSaat: angkaMap,
        pelaksana: maps[i]['pelaksana'].toString().split('|').where((s) => s.isNotEmpty).toList(),
        catatan: maps[i]['catatan']?.toString() ?? '',
        jenisPengujian: maps[i]['jenis_pengujian']?.toString() ?? 'Genset',
      );
    });
  }

  // ==========================================
  // BAGIAN 4: HAPUS DATA
  // ==========================================
  static Future<void> hapus(String id) async {
    final db = await database;
    await db.delete(
      'genset_pengujian',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // BAGIAN 5: CEK DUPLIKASI
  // ==========================================
  static Future<bool> cekIdExists(String id) async {
    final db = await database;
    final result = await db.query(
      'genset_pengujian',
      where: 'id = ?',
      whereArgs: [id],
    );
    return result.isNotEmpty;
  }

  // ==========================================
  // BAGIAN 6: AMBIL HOUR METER OFF TERAKHIR
  // ==========================================
  static Future<String?> getHourMeterOffSebelumnya({
    required String gedung,
    required DateTime tanggal,
  }) async {
    final db = await database;
    
    final result = await db.query(
      'genset_pengujian',
      where: 'gedung = ? AND tanggal < ? AND jenis_pengujian = ?',
      whereArgs: [gedung, tanggal.toIso8601String(), 'Genset'],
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
  // BAGIAN 7: EKSPOR DATABASE
  // ==========================================
  static Future<File?> eksporDatabase({
    DateTime? filterTanggal,
    int? filterBulan,
    int? filterTahun,
    List<String>? filterGedungList,
  }) async {
    final db = await database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    List<String> conditions = [];

    // Filter Tanggal
    if (filterTanggal != null) {
      final start = DateTime(filterTanggal.year, filterTanggal.month, filterTanggal.day);
      final end = start.add(const Duration(days: 1));
      conditions.add('tanggal >= ? AND tanggal < ?');
      whereArgs.add(start.toIso8601String());
      whereArgs.add(end.toIso8601String());
    }

    // Filter Bulan
    if (filterBulan != null && filterTahun != null) {
      final start = DateTime(filterTahun, filterBulan, 1);
      final end = DateTime(filterTahun, filterBulan + 1, 1);
      conditions.add('tanggal >= ? AND tanggal < ?');
      whereArgs.add(start.toIso8601String());
      whereArgs.add(end.toIso8601String());
    }

    // Filter Gedung / Jenis Pengujian
    if (filterGedungList != null && filterGedungList.isNotEmpty) {
      if (!filterGedungList.contains('semua')) {
        List<String> tempatList = [];
        bool isFumeHood = false;

        for (String filter in filterGedungList) {
          if (filter.contains('fume hood')) {
            isFumeHood = true;
          } else {
            tempatList.add(filter);
          }
        }

        // Jika ada filter Fume Hood
        if (isFumeHood) {
          conditions.add('jenis_pengujian = ?');
          whereArgs.add('Fume Hood');
        }

        // Jika ada filter Gedung Genset (GD 11 / GD 13)
        if (tempatList.isNotEmpty) {
          final placeholders = List.filled(tempatList.length, '?').join(',');
          conditions.add('gedung IN ($placeholders)');
          whereArgs.addAll(tempatList);
        }
      }
    }

    if (conditions.isNotEmpty) {
      whereClause = 'WHERE ${conditions.join(' AND ')}';
    }

    final List<Map<String, dynamic>> maps = await db.rawQuery(
      'SELECT * FROM genset_pengujian $whereClause ORDER BY tanggal ASC',
      whereArgs,
    );

    if (maps.isEmpty) return null;

    // Membuat file database sementara untuk diekspor
    final tempDir = await getTemporaryDirectory();
    final tempPath = join(tempDir.path, 'ekspor_genset.db');
    
    final tempFile = File(tempPath);
    if (await tempFile.exists()) await tempFile.delete();

    final tempDb = await openDatabase(tempPath, version: 1, onCreate: (db, version) async {
      await db.execute('''
          CREATE TABLE genset_pengujian (
            id TEXT PRIMARY KEY,
            tanggal TEXT,
            gedung TEXT,
            radio_sebelum TEXT,
            angka_saat TEXT,
            pelaksana TEXT,
            catatan TEXT,
            jenis_pengujian TEXT
          )
        ''');
    });

    for (var map in maps) {
      await tempDb.insert('genset_pengujian', map);
    }
    await tempDb.close();

    return tempFile;
  }
}