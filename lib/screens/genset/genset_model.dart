class GensetModel {
  final String id;
  final DateTime tanggal;
  final String gedung; 
  final Map<String, String> radioSebelum;
  final Map<String, String> angkaSaat;
  final List<String> pelaksana;
  final String catatan;
  final String jenisPengujian; 

  GensetModel({
    required this.id,
    required this.tanggal,
    required this.gedung,
    required this.radioSebelum,
    required this.angkaSaat,
    required this.pelaksana,
    required this.catatan,
    this.jenisPengujian = 'Genset',
  });

  // ==========================================
  // BAGIAN 1: KONVERSI JSON (UNTUK DATABASE)
  // ==========================================
  Map<String, dynamic> toJson() => {
    'id': id,
    'tanggal': tanggal.toIso8601String(),
    'gedung': gedung,
    'radio_sebelum': radioSebelum,
    'angka_saat': angkaSaat,
    'pelaksana': pelaksana,
    'catatan': catatan,
    'jenis_pengujian': jenisPengujian, 
  };

  factory GensetModel.fromJson(Map<String, dynamic> json) => GensetModel(
    id: json['id']?.toString() ?? '',
    tanggal: DateTime.parse(json['tanggal']?.toString() ?? DateTime.now().toIso8601String()),
    gedung: json['gedung']?.toString() ?? '',
    
    // PERBAIKAN: Memaksa map menjadi Map<String, String>
    radioSebelum: (json['radio_sebelum'] as Map?)?.map(
      (key, value) => MapEntry(key.toString(), value.toString())
    ) ?? {},
    
    angkaSaat: (json['angka_saat'] as Map?)?.map(
      (key, value) => MapEntry(key.toString(), value.toString())
    ) ?? {},
    
    pelaksana: (json['pelaksana'] as List?)?.map((e) => e.toString()).toList() ?? [],
    catatan: json['catatan']?.toString() ?? '',
    jenisPengujian: json['jenis_pengujian']?.toString() ?? 'Genset', 
  );
}