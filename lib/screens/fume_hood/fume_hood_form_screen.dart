import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import '../../widgets/global_widgets.dart';

class FumeHoodFormScreen extends StatefulWidget {
  const FumeHoodFormScreen({super.key});

  @override
  State<FumeHoodFormScreen> createState() => _FumeHoodFormScreenState();
}

class _FumeHoodFormScreenState extends State<FumeHoodFormScreen> {
  // ==========================================
  // STATE & DATA
  // ==========================================
  DateTime _tanggalTerpilih = DateTime.now();

  // Struktur data untuk ruangan dan fume hood
  final List<Map<String, dynamic>> _ruanganList = [
    {
      'nama': 'Lab. Senyawa Bertanda 13.01.12',
      'fumeHoods': ['1', '2'],
    },
    {
      'nama': 'Lab. Preparasi Target RI 13.01.10',
      'fumeHoods': ['3'],
    },
    {
      'nama': 'Lab. Preparasi Hotcell 13.01.09',
      'fumeHoods': ['4', '5'],
    },
    {
      'nama': 'Kendali Mutu Aktif 13.01.08',
      'fumeHoods': ['6'],
    },
    {
      'nama': 'Glove Box 13.01.06',
      'fumeHoods': ['7'],
    },
    {
      'nama': 'Lab. Sintesa 13.02.18',
      'fumeHoods': ['8', '9'],
    },
  ];

  // Controller untuk setiap input
  // Key: 'fh_1_flow_0', 'fh_1_tekanan', 'ket_0', dll.
  final Map<String, TextEditingController> _controllers = {};
  
  // Menyimpan hasil rata-rata sementara
  final Map<String, String> _rataRata = {};

  // Petugas
  final List<TextEditingController> _petugasControllers = List.generate(3, (_) => TextEditingController());
  final TextEditingController _koordinatorController = TextEditingController();

  @override
  void initState() {
    super.initState();
    
    // Inisialisasi controller untuk semua input
    for (int i = 0; i < _ruanganList.length; i++) {
      // Controller Keterangan Ruang
      _controllers['ket_$i'] = TextEditingController();
      
      // Controller Fume Hood
      for (var fh in _ruanganList[i]['fumeHoods']) {
        for (int j = 0; j < 3; j++) {
          _controllers['fh_${fh}_flow_$j'] = TextEditingController();
        }
        _controllers['fh_${fh}_tekanan'] = TextEditingController();
        _rataRata['fh_$fh'] = '0,00';
      }
    }
  }

  @override
  void dispose() {
    for (var c in _controllers.values) { c.dispose(); }
    for (var c in _petugasControllers) { c.dispose(); }
    _koordinatorController.dispose();
    super.dispose();
  }

  // ==========================================
  // LOGIKA INPUT & RATA-RATA
  // ==========================================
  void _handleInput(String fhId, String value, {int? flowIndex}) {
    // Jika yang diubah adalah Flow, hitung rata-rata
    if (flowIndex != null) {
      double total = 0;
      int count = 0;
      
      for (int i = 0; i < 3; i++) {
        final text = _controllers['fh_${fhId}_flow_$i']?.text ?? '';
        final val = double.tryParse(text.replaceAll(',', '.'));
        if (val != null) {
          total += val;
          count++;
        }
      }
      
      double avg = count > 0 ? total / count : 0;
      setState(() {
        _rataRata['fh_$fhId'] = avg.toStringAsFixed(2).replaceAll('.', ',');
      });
    }
  }

  // Formatter untuk input (Hanya Angka, Koma, Minus)
  final List<TextInputFormatter> _inputFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9,-]')),
  ];

  // ==========================================
  // TAMPILAN UI
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // --- SECTION TANGGAL ---
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GlobalFormLabel('PILIH TANGGAL'),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _tanggalTerpilih,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        setState(() => _tanggalTerpilih = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(
                      DateFormat('EEEE, dd/MM/yyyy', 'id_ID').format(_tanggalTerpilih),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      foregroundColor: const Color(0xFF3F51B5),
                      side: const BorderSide(color: Color(0xFF3F51B5)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // --- LOOPING RUANGAN ---
          ..._ruanganList.asMap().entries.map((entry) {
            int ruangIndex = entry.key;
            Map<String, dynamic> ruang = entry.value;
            List<String> fumeHoods = ruang['fumeHoods'];

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nama Ruang
                  const GlobalFormLabel('NAMA RUANG'),
                  Text(
                    ruang['nama'],
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),
                  const Divider(), // Garis pemisah di bawah nama ruang
                  const SizedBox(height: 8),

                  // Looping Fume Hood di ruangan ini
                  ...fumeHoods.map((fhId) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FUME HOOD $fhId',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF3F51B5)),
                        ),
                        const SizedBox(height: 8),
                        
                        // Pengukuran Flow
                        const GlobalFormLabel('Pengukuran Flow (m/s)'),
                        Row(
                          children: List.generate(3, (index) {
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(right: index < 2 ? 8.0 : 0),
                                child: TextFormField(
                                  controller: _controllers['fh_${fhId}_flow_$index'],
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  inputFormatters: _inputFormatters,
                                  textAlign: TextAlign.center,
                                  decoration: InputDecoration(
                                    hintText: '${index + 1}',
                                    filled: true,
                                    fillColor: Colors.grey[50],
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                  onChanged: (val) {
                                    // Ubah titik jadi koma secara manual (jika user mengetik titik)
                                    if (val.contains('.')) {
                                      final newText = val.replaceAll('.', ',');
                                      _controllers['fh_${fhId}_flow_$index']?.value = TextEditingValue(
                                        text: newText,
                                        selection: TextSelection.collapsed(offset: newText.length),
                                      );
                                    }
                                    _handleInput(fhId, newTextSafe(val), flowIndex: index);
                                  },
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Rata-rata Flow: ${_rataRata['fh_$fhId']} m/s',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF546E7A)),
                        ),
                        const SizedBox(height: 12),

                        // Tekanan Filter
                        GlobalNumberField(
                          label: 'Tekanan Medium Filter (Pa)',
                          controller: _controllers['fh_${fhId}_tekanan'],
                          onChanged: (val) {
                            // Logika ubah titik ke koma
                            if (val.contains('.')) {
                              final newText = val.replaceAll('.', ',');
                              _controllers['fh_${fhId}_tekanan']?.value = TextEditingValue(
                                text: newText,
                                selection: TextSelection.collapsed(offset: newText.length),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: 24), // Jarak antar fume hood
                      ],
                    );
                  }),

                  // Keterangan Ruang
                  GlobalFormLabel('Keterangan'),
                  TextFormField(
                    controller: _controllers['ket_$ruangIndex'],
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Tambahkan catatan untuk ruang ini...',
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            );
          }),

          // --- SECTION PETUGAS ---
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GlobalFormLabel('PETUGAS'),
                const SizedBox(height: 8),
                const Divider(),
                const SizedBox(height: 8),

                for (int i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Petugas ${i + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _petugasControllers[i],
                          decoration: InputDecoration(
                            hintText: 'Nama Petugas ${i + 1}',
                            filled: true,
                            fillColor: Colors.grey[50],
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Koordinator
                const Text('Koordinator Pelaksana Fungsi Operasi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _koordinatorController,
                  decoration: InputDecoration(
                    hintText: 'Nama Koordinator',
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // Fungsi bantuan untuk menangani nilai aman (jika text diganti)
  String newTextSafe(String original) {
    return original.replaceAll('.', ',');
  }
}