import 'package:flutter/material.dart';
import 'genset/pdf_blanko_generator.dart';
import 'genset/pdf_preview_screen.dart';
import 'global_riwayat_screen.dart';

class CetakBlankoScreen extends StatefulWidget {
  const CetakBlankoScreen({super.key});

  @override
  State<CetakBlankoScreen> createState() => _CetakBlankoScreenState();
}

class _CetakBlankoScreenState extends State<CetakBlankoScreen> {
  // State untuk menyimpan nilai yang dipilih
  String? _selectedInstalasi;
  String? _selectedPeriode;
  String? _selectedSSK;
  String? _selectedJenis;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    // Cek apakah semua form sudah terisi
    bool isFormComplete = _selectedInstalasi != null &&
        _selectedPeriode != null &&
        _selectedSSK != null &&
        _selectedJenis != null;

    // ==========================================
    // POP SCOPE: MENANGKAP TOMBOL BACK ANDROID
    // ==========================================
    return PopScope(
      canPop: false, // Mencegah pop otomatis
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Jika tombol back ditekan, langsung lompat ke halaman pertama (Pengisian)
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
                  // Kembali ke halaman paling awal (Home)
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Riwayat Semua Perawatan'),
                onTap: () {
                  Navigator.pop(context); // Tutup sidebar
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const GlobalRiwayatScreen()),
                  );
                },
              ),
              // Garis Pemisah (Divider) sudah dihapus
              
              ListTile(
                leading: const Icon(Icons.print),
                title: const Text('Cetak Tabel Kosong'),
                selected: true, // Menandakan sedang di halaman ini
                selectedTileColor: const Color(0xFFE8EAF6),
                selectedColor: const Color(0xFF3F51B5),
                onTap: () {
                  Navigator.pop(context); // Tutup drawer saja karena sudah di halaman ini
                },
              ),
            ],
          ),
        ),
        // ==========================================
        // APPBAR: IKON GARIS TIGA
        // ==========================================
        appBar: AppBar(
          leading: Builder(
            builder: (context) => IconButton(
              icon: const Icon(Icons.menu), // Ikon Garis Tiga
              onPressed: () => Scaffold.of(context).openDrawer(), // Membuka sidebar
            ),
          ),
          title: const Text('Cetak Tabel Kosong'),
          backgroundColor: const Color(0xFF3F51B5),
          foregroundColor: Colors.white,
        ),
        // ==========================================
        // ISI HALAMAN
        // ==========================================
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Dropdown Instalasi
              _buildLabel('Pilih Instalasi / Kawasan'),
              _buildDropdown(
                hint: '-- Pilih Instalasi --',
                value: _selectedInstalasi,
                items: ['ITRR'],
                enabled: true,
                onChanged: (val) {
                  setState(() {
                    _selectedInstalasi = val;
                    _selectedPeriode = null;
                    _selectedSSK = null;
                    _selectedJenis = null;
                  });
                },
              ),

              // 2. Dropdown Periode
              _buildLabel('Periode'),
              _buildDropdown(
                hint: _selectedInstalasi == null ? '-- Pilih Instalasi Dulu --' : '-- Pilih Periode --',
                value: _selectedPeriode,
                items: _selectedInstalasi != null ? ['1 Mingguan', '1 Bulanan'] : [],
                enabled: _selectedInstalasi != null,
                onChanged: (val) {
                  setState(() {
                    _selectedPeriode = val;
                    _selectedSSK = null;
                    _selectedJenis = null;
                  });
                },
              ),

              // 3. Dropdown SSK
              _buildLabel('SSK'),
              _buildDropdown(
                hint: _selectedPeriode == null ? '-- Pilih Periode Dulu --' : '-- Pilih SSK --',
                value: _selectedSSK,
                items: _selectedPeriode != null
                    ? (_selectedPeriode == '1 Mingguan'
                        ? [
                            'Sistem Catudaya Listrik Emergency GD 11',
                            'Sistem Catudaya Listrik Emergency GD 13'
                          ]
                        : [
                            'Fume Hood Gedung 13'
                          ])
                    : [],
                enabled: _selectedPeriode != null,
                onChanged: (val) {
                  setState(() {
                    _selectedSSK = val;
                    _selectedJenis = null;
                  });
                },
              ),

              // 4. Dropdown Jenis Pengujian
              _buildLabel('Jenis Pengujian / Perawatan'),
              _buildDropdown(
                hint: _selectedSSK == null ? '-- Pilih SSK Dulu --' : '-- Pilih Jenis Pengujian --',
                value: _selectedJenis,
                // PERBAIKAN: Menambahkan tanda seru (!) pada _selectedSSK
                items: _selectedSSK != null
                    ? (_selectedSSK!.contains('Fume Hood')
                        ? ['Laju aliran udara']
                        : ['Uji running tanpa beban 15 menit'])
                    : [],
                enabled: _selectedSSK != null,
                onChanged: (val) {
                  setState(() {
                    _selectedJenis = val;
                  });
                },
              ),

              const SizedBox(height: 20),

              // Tombol Cetak Tabel
              ElevatedButton(
                onPressed: (isFormComplete && !_isLoading)
                    ? () async {
                        // PERBAIKAN: Menambahkan tanda seru (!) pada _selectedSSK
                        if (_selectedJenis == 'Uji running tanpa beban 15 menit') {
                          setState(() => _isLoading = true);
                          
                          String gedung = _selectedSSK!.contains('GD 11') ? 'Gedung 11' : 'Gedung 13';

                          try {
                            final pdfBytes = await PdfBlankoGenerator.buatBlanko(gedung: gedung);
                            if (!mounted) return;
                            setState(() => _isLoading = false);

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PdfPreviewScreen(
                                  pdfBytes: pdfBytes,
                                  fileName: 'Tabel_Kosong_$gedung.pdf',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;
                            setState(() => _isLoading = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Gagal membuat PDF: $e'), backgroundColor: Colors.red),
                            );
                          }
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Fitur cetak blanko Fume Hood belum tersedia.'), backgroundColor: Colors.orange),
                          );
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3F51B5),
                  disabledBackgroundColor: const Color(0xFFB0BEC5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: isFormComplete ? 4 : 0,
                ),
                child: _isLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Text(
                            'Cetak Tabel',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.print, size: 20),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET HELPER UNTUK LABEL
  // ==========================================
  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Color(0xFF333333),
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET HELPER UNTUK DROPDOWN
  // ==========================================
  Widget _buildDropdown({
    required String hint,
    required String? value,
    required List<String> items,
    required bool enabled,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        hint: Text(
          hint,
          style: TextStyle(
            fontSize: 14,
            color: enabled ? Colors.grey[600] : Colors.grey[400],
          ),
        ),
        icon: Icon(
          Icons.keyboard_arrow_down,
          color: enabled ? Colors.grey[800] : Colors.grey[400],
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: enabled ? Colors.white : const Color(0xFFEEEEEE),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF3F51B5), width: 2),
          ),
        ),
        onChanged: enabled ? onChanged : null,
        items: items.map((String item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(
              item,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          );
        }).toList(),
      ),
    );
  }
}