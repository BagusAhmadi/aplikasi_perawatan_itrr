import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'genset/genset_model.dart';
import 'genset/genset_database.dart';
import 'genset/genset_riwayat_logic.dart';
import 'genset/genset_html_generator.dart'; // <-- Import generator HTML Genset
import 'fume_hood/fume_hood_html_generator.dart'; 
import 'genset/pdf_preview_screen.dart';
import 'cetak_blanko_screen.dart';
import '../widgets/global_riwayat_widget.dart'; 

class GlobalRiwayatScreen extends StatefulWidget {
  const GlobalRiwayatScreen({super.key});

  @override
  State<GlobalRiwayatScreen> createState() => _GlobalRiwayatScreenState();
}

class _GlobalRiwayatScreenState extends State<GlobalRiwayatScreen> {
  List<GensetModel> _allData = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    // Mengambil semua data dari database (Genset & Fume Hood)
    final data = await GensetDatabase.bacaSemua();
    setState(() {
      _allData = data;
      _isLoading = false;
    });
  }

  Future<void> _hapusData(GensetModel item) async {
    final berhasil = await GensetRiwayatLogic.konfirmasiHapus(context, item);
    if (berhasil) _loadData();
  }

  // ==========================================
  // BUKA PRATINJAU PDF (MENDUKUNG GENSET & FUME HOOD)
  // ==========================================
  Future<void> _bukaPratinjauPdf(GensetModel item) async {
    try {
      if (item.jenisPengujian == 'Fume Hood') {
        // --- LOGIKA FUME HOOD ---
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
          isBlanko: false,
        );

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
      } else {
        // --- LOGIKA GENSET (SEKARANG PAKAI HTML GENERATOR) ---
        final pdfBytes = await GensetHtmlGenerator.generatePdf(data: item);
        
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
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka PDF: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return PopScope(
      canPop: false, 
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.popUntil(context, (route) => route.isFirst);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6FA),
        // ==========================================
        // DRAWER / SIDEBAR
        // ==========================================
        drawer: Drawer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const DrawerHeader(
                decoration: BoxDecoration(color: Color(0xFF3F51B5)),
                child: Text(
                  'Menu Utama',
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: const Text('Pengisian'),
                onTap: () {
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Riwayat Semua Perawatan'),
                selected: true,
                selectedTileColor: const Color(0xFFE8EAF6),
                selectedColor: const Color(0xFF3F51B5),
                onTap: () {
                  Navigator.pop(context); 
                },
              ),
              ListTile(
                leading: const Icon(Icons.print),
                title: const Text('Cetak Tabel Kosong'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CetakBlankoScreen()),
                  );
                },
              ),
            ],
          ),
        ),
        // ==========================================
        // APPBAR DENGAN MENU HAMBURGER
        // ==========================================
        appBar: AppBar(
          title: const Text('Riwayat Semua Perawatan'),
          backgroundColor: const Color(0xFF3F51B5),
          foregroundColor: Colors.white,
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu), 
              onPressed: () => Scaffold.of(context).openDrawer(), 
            ),
          ),
        ),
        // ==========================================
        // ISI HALAMAN (MENGGUNAKAN WIDGET GLOBAL)
        // ==========================================
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    _eksporSemuaData();
                  },
                  icon: const Icon(Icons.save_alt),
                  label: const Text('Ekspor Semua Data'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueGrey[700],
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // PANGGIL WIDGET KALENDER GLOBAL
              GlobalRiwayatWidget(
                dataList: _allData, 
                onBukaPdf: _bukaPratinjauPdf, 
                onHapus: _hapusData,
                onRefresh: _loadData,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _eksporSemuaData() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Pilih Waktu Ekspor (Semua Gedung)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.all_inbox),
                  title: const Text('Semua Data'),
                  onTap: () { 
                    Navigator.pop(ctx); 
                    GensetRiwayatLogic.mulaiEksporDatabase(context, _loadData, filterGedung: 'semua');
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_month),
                  title: const Text('Per Bulan'),
                  onTap: () async {
                    Navigator.pop(ctx); 
                    final picked = await showDatePicker(
                      context: context, initialDate: DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2030),
                      helpText: 'Pilih Bulan (Tanggal tidak penting)',
                    );
                    if (picked != null) {
                      // Bisa disesuaikan untuk filter bulan dengan 'semua'
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}