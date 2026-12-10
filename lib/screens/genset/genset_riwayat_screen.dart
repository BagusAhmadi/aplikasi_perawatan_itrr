import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'genset_model.dart';
import 'genset_database.dart';
import 'genset_riwayat_logic.dart';
import 'genset_html_generator.dart'; // <-- Import generator HTML Genset
import 'pdf_preview_screen.dart';
import '../../widgets/global_riwayat_widget.dart'; // <-- Import Widget Global

class GensetRiwayatScreen extends StatefulWidget {
  final String gedungSSK; 
  const GensetRiwayatScreen({super.key, required this.gedungSSK});

  @override
  State<GensetRiwayatScreen> createState() => _GensetRiwayatScreenState();
}

class _GensetRiwayatScreenState extends State<GensetRiwayatScreen> {
  List<GensetModel> _data = [];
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
      // Filter HANYA menampilkan data dari gedung yang dipilih dan jenis Genset
      _data = data.where((item) => 
        item.gedung.toLowerCase() == widget.gedungSSK.toLowerCase() &&
        item.jenisPengujian == 'Genset'
      ).toList();
      _isLoading = false;
    });
  }

  // Fungsi Hapus
  Future<void> _hapusData(GensetModel item) async {
    final berhasil = await GensetRiwayatLogic.konfirmasiHapus(context, item);
    if (berhasil) _loadData();
  }

  // Fungsi Buka PDF (Menggunakan HTML Generator)
  Future<void> _bukaPratinjauPdf(GensetModel item) async {
    try {
      // GANTI DARI PdfGenerator.buatPdf menjadi GensetHtmlGenerator
      final Uint8List pdfBytes = await GensetHtmlGenerator.generatePdf(data: item);
      
      if (!mounted) return;
      
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PdfPreviewScreen(
            pdfBytes: pdfBytes,
            fileName: 'Laporan_${item.id}.pdf',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka PDF: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    String namaGedung = widget.gedungSSK == 'gedung 11' ? 'GD 11' : 'GD 13';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () => GensetRiwayatLogic.mulaiEksporDatabase(
                context, 
                _loadData,
                filterGedung: widget.gedungSSK, 
              ),
              icon: const Icon(Icons.save_alt),
              label: Text('Ekspor DB ($namaGedung)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueGrey[700],
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // PANGGIL WIDGET KALENDER GLOBAL
          GlobalRiwayatWidget(
            dataList: _data,
            onBukaPdf: _bukaPratinjauPdf,
            onHapus: _hapusData,
            onRefresh: _loadData,
          ),
        ],
      ),
    );
  }
}