import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../genset/genset_model.dart';
import '../genset/genset_database.dart';
import '../genset/genset_riwayat_logic.dart';
import '../genset/pdf_preview_screen.dart';
import 'fume_hood_html_generator.dart'; 
import '../../widgets/global_riwayat_widget.dart'; 

class FumeHoodRiwayatScreen extends StatefulWidget {
  const FumeHoodRiwayatScreen({super.key});

  @override
  State<FumeHoodRiwayatScreen> createState() => _FumeHoodRiwayatScreenState();
}

class _FumeHoodRiwayatScreenState extends State<FumeHoodRiwayatScreen> {
  List<GensetModel> _dataFumeHood = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final data = await GensetDatabase.bacaSemua();
    setState(() {
      // Filter khusus Fume Hood
      _dataFumeHood = data.where((item) => item.jenisPengujian == 'Fume Hood').toList();
      _isLoading = false;
    });
  }

  // Fungsi Buka PDF (Dipanggil oleh Widget Global)
  Future<void> _bukaPdf(GensetModel item) async {
    try {
      Map<String, String> dataIsian = Map<String, String>.from(item.angkaSaat);
      dataIsian['tanggal'] = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(item.tanggal);
      
      for (int i = 0; i < item.pelaksana.length; i++) {
        if (item.pelaksana[i].startsWith('Petugas')) {
          dataIsian['petugas_${i+1}'] = item.pelaksana[i].split(': ')[1];
        } else if (item.pelaksana[i].startsWith('Koordinator')) {
          dataIsian['koordinator'] = item.pelaksana[i].split(': ')[1];
        }
      }

      final pdfBytes = await FumeHoodHtmlGenerator.generatePdf(
        dataIsian: dataIsian, 
        isBlanko: false
      );

      if (!mounted) return;
      await Navigator.push(
        context, 
        MaterialPageRoute(
          builder: (context) => PdfPreviewScreen(
            pdfBytes: pdfBytes, 
            fileName: 'Laporan_${item.id}.pdf'
          )
        )
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka PDF: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // Fungsi Hapus (Dipanggil oleh Widget Global)
  Future<void> _hapusData(GensetModel item) async {
    final berhasil = await GensetRiwayatLogic.konfirmasiHapus(context, item);
    if (berhasil) _loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // TOMBOL EKSPOR
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () => GensetRiwayatLogic.mulaiEksporDatabase(
                context, 
                _loadData,
                filterGedung: 'fume hood gedung 13', // <-- Filter Spesifik
              ),
              icon: const Icon(Icons.save_alt),
              label: const Text('Ekspor DB (Fume Hood)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueGrey[700],
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // KALENDER GLOBAL
          GlobalRiwayatWidget(
            dataList: _dataFumeHood,
            onBukaPdf: _bukaPdf,
            onHapus: _hapusData,
            onRefresh: _loadData,
          ),
        ],
      ),
    );
  }
}