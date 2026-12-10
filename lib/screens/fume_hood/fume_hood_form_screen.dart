import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../widgets/global_widgets.dart';
import 'fume_hood_html_generator.dart';
import '../genset/pdf_preview_screen.dart';
import '../genset/genset_database.dart'; // Import Database
import '../genset/genset_model.dart'; // Import Model

class FumeHoodFormScreen extends StatefulWidget {
  const FumeHoodFormScreen({super.key});

  @override
  State<FumeHoodFormScreen> createState() => _FumeHoodFormScreenState();
}

class _FumeHoodFormScreenState extends State<FumeHoodFormScreen> {
  DateTime _tanggalTerpilih = DateTime.now();

  final List<Map<String, dynamic>> _ruanganList = [
    {'nama': 'LAB. SENYAWA BERTANDA 13.01.12', 'fumeHoods': ['1', '2']},
    {'nama': 'LAB. PREPARASI TARGET RI 13.01.10', 'fumeHoods': ['3']},
    {'nama': 'LAB. PREPARASI HOTCELL 13.01.09', 'fumeHoods': ['4', '5']},
    {'nama': 'KENDALI MUTU AKTIF 13.01.08', 'fumeHoods': ['6']},
    {'nama': 'GLOVE BOX 13.01.06', 'fumeHoods': ['7']},
    {'nama': 'RUANG LAB. SINTESA 13.02.18', 'fumeHoods': ['8', '9']},
  ];

  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _rataRata = {};
  
  final List<TextEditingController> _petugasControllers = List.generate(3, (_) => TextEditingController());
  final TextEditingController _koordinatorController = TextEditingController();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < _ruanganList.length; i++) {
      _controllers['ket_$i'] = TextEditingController();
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

  // Formatter HANYA angka, koma, minus
  final List<TextInputFormatter> _inputFormatters = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9,-]')),
  ];

  // Fungsi validasi & rata-rata
  void _handleInput(String fhId, String value, {int? flowIndex}) {
    if (flowIndex != null) {
      double total = 0;
      int count = 0;
      for (int i = 0; i < 3; i++) {
        final text = _controllers['fh_${fhId}_flow_$i']?.text ?? '';
        final val = double.tryParse(text.replaceAll(',', '.'));
        if (val != null) { total += val; count++; }
      }
      double avg = count > 0 ? total / count : 0;
      setState(() {
        _rataRata['fh_$fhId'] = avg.toStringAsFixed(2).replaceAll('.', ',');
      });
    }
    setState(() {}); // Trigger rebuild untuk validasi tombol
  }

  bool _isFormValid() {
    for (var ruang in _ruanganList) {
      for (var fh in ruang['fumeHoods']) {
        for (int i = 0; i < 3; i++) {
          if ((_controllers['fh_${fh}_flow_$i']?.text ?? '').isEmpty) return false;
        }
        if ((_controllers['fh_${fh}_tekanan']?.text ?? '').isEmpty) return false;
      }
    }
    if (_petugasControllers.any((c) => c.text.trim().isEmpty)) return false;
    if (_koordinatorController.text.trim().isEmpty) return false;
    return true;
  }

  Future<void> _simpanDanPreview() async {
    setState(() => _isSaving = true);
    try {
      // 1. Kumpulkan Data ke Map<String, String> (Aman dari error Object)
      Map<String, String> dataIsian = {};
      
      for (var entry in _controllers.entries) {
        dataIsian[entry.key] = entry.value.text;
      }
      for (var entry in _rataRata.entries) {
        dataIsian[entry.key] = entry.value;
      }
      
      dataIsian['petugas_1'] = _petugasControllers[0].text;
      dataIsian['petugas_2'] = _petugasControllers[1].text;
      dataIsian['petugas_3'] = _petugasControllers[2].text;
      dataIsian['koordinator'] = _koordinatorController.text;
      dataIsian['tanggal'] = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(_tanggalTerpilih);

      // ==========================================
      // 2. SIMPAN KE DATABASE SQLITE
      // ==========================================
      String idFumeHood = 'FumeHood_${DateFormat('yyyy-MM-dd').format(_tanggalTerpilih)}';
      
      // Cek duplikasi
      final isExist = await GensetDatabase.cekIdExists(idFumeHood);
      if (isExist) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Gagal Menyimpan'),
            content: Text('Data Fume Hood untuk tanggal ${DateFormat('dd/MM/yyyy').format(_tanggalTerpilih)} sudah ada di riwayat.'),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
          ),
        );
        setState(() => _isSaving = false);
        return;
      }

      List<String> daftarPelaksana = [
        'Petugas 1: ${_petugasControllers[0].text}',
        'Petugas 2: ${_petugasControllers[1].text}',
        'Petugas 3: ${_petugasControllers[2].text}',
        'Koordinator: ${_koordinatorController.text}',
      ];

      final dataBaru = GensetModel(
        id: idFumeHood,
        tanggal: _tanggalTerpilih,
        gedung: 'Fume Hood Gedung 13',
        radioSebelum: {}, 
        angkaSaat: dataIsian, // Simpan semua data fume hood di sini
        pelaksana: daftarPelaksana,
        catatan: 'Data pengujian Fume Hood',
        jenisPengujian: 'Fume Hood',
      );

      await GensetDatabase.simpan(dataBaru);

      // ==========================================
      // 3. GENERATE PDF & PREVIEW
      // ==========================================
      final pdfBytes = await FumeHoodHtmlGenerator.generatePdf(
        dataIsian: dataIsian, 
        isBlanko: false,
      );

      if (!mounted) return;
      setState(() => _isSaving = false);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfPreviewScreen(
            pdfBytes: pdfBytes,
            fileName: 'Laporan_FumeHood_${DateFormat('yyyyMMdd').format(_tanggalTerpilih)}.pdf',
          ),
        ),
      );

      _resetForm();

    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _resetForm() {
    for (var c in _controllers.values) { c.clear(); }
    for (var c in _petugasControllers) { c.clear(); }
    _koordinatorController.clear();
    setState(() {
      _tanggalTerpilih = DateTime.now();
      for (var key in _rataRata.keys) { _rataRata[key] = '0,00'; }
    });
  }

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
                  const GlobalFormLabel('NAMA RUANG'),
                  Text(
                    ruang['nama'],
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),
                  const Divider(), 
                  const SizedBox(height: 8),

                  // Fume Hood Loop
                  ...fumeHoods.map((fhId) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FUME HOOD $fhId',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF3F51B5)),
                        ),
                        const SizedBox(height: 8),
                        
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
                                    if (val.contains('.')) {
                                      final newText = val.replaceAll('.', ',');
                                      _controllers['fh_${fhId}_flow_$index']?.value = TextEditingValue(
                                        text: newText,
                                        selection: TextSelection.collapsed(offset: newText.length),
                                      );
                                    }
                                    _handleInput(fhId, val, flowIndex: index);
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

                        GlobalNumberField(
                          label: 'Tekanan Medium Filter (Pa)',
                          controller: _controllers['fh_${fhId}_tekanan'],
                          onChanged: (val) {
                            if (val.contains('.')) {
                              final newText = val.replaceAll('.', ',');
                              _controllers['fh_${fhId}_tekanan']?.value = TextEditingValue(
                                text: newText,
                                selection: TextSelection.collapsed(offset: newText.length),
                              );
                            }
                            _handleInput(fhId, val); // Validasi
                          },
                        ),
                        const SizedBox(height: 24),
                      ],
                    );
                  }),

                  // Keterangan
                  const GlobalFormLabel('Keterangan'),
                  TextFormField(
                    controller: _controllers['ket_$ruangIndex'],
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Tambahkan catatan (opsional)...',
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
                const GlobalFormLabel('PETUGAS & KOORDINATOR'),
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
                          onChanged: (_) => setState(() {}),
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
                const Text('Koordinator Pelaksana Fungsi Operasi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _koordinatorController,
                  onChanged: (_) => setState(() {}),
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
          
          const SizedBox(height: 24),
          // Tombol Simpan
          GlobalSubmitButton(
            text: 'Simpan & Preview PDF',
            isLoading: _isSaving,
            onPressed: _isFormValid() ? _simpanDanPreview : null,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}