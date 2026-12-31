import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'genset/genset_layout.dart';
import 'fume_hood/fume_hood_layout.dart';
import 'global_riwayat_screen.dart';
import 'cetak_blanko_screen.dart';
import '../widgets/global_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedInstalasi;
  String? _selectedPeriode;
  String? _selectedSSK;
  String? _selectedJenis;
  DateTime? _lastBackPressTime;

  @override
  Widget build(BuildContext context) {
    bool isFormComplete = _selectedInstalasi != null &&
        _selectedPeriode != null &&
        _selectedSSK != null &&
        _selectedJenis != null;

    // PERBAIKAN: Cek null sebelum menggunakan !
    String gedungTerpilih = _selectedSSK == null 
        ? '' 
        : (_selectedSSK!.contains('GD 11') ? 'gedung 11' : 'gedung 13');

    VoidCallback? onBukaForm;
    if (isFormComplete) {
      onBukaForm = () {
        if (_selectedJenis == 'Uji running tanpa beban 15 menit') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => GensetLayout(gedungSSK: gedungTerpilih),
            ),
          ).then((_) => _resetForm());
        } else if (_selectedJenis == 'Laju aliran udara') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FumeHoodLayout()),
          ).then((_) => _resetForm());
        }
      };
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackPressTime == null || now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
          _lastBackPressTime = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tekan sekali lagi untuk keluar'), duration: Duration(seconds: 2), behavior: SnackBarBehavior.floating),
          );
        } else {
          SystemNavigator.pop(); 
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F6FA),
        drawer: Drawer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const DrawerHeader(
                decoration: BoxDecoration(color: Color(0xFF3F51B5)),
                child: Text('Menu Utama', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.home),
                title: const Text('Pengisian'),
                selected: true,
                selectedTileColor: const Color(0xFFE8EAF6),
                selectedColor: const Color(0xFF3F51B5),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.history),
                title: const Text('Riwayat Semua Perawatan'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const GlobalRiwayatScreen()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.print),
                title: const Text('Cetak Tabel Kosong'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const CetakBlankoScreen()));
                },
              ),
            ],
          ),
        ),
        appBar: AppBar(
          title: const Text('Aplikasi Perawatan DPFK'),
          backgroundColor: const Color(0xFF3F51B5),
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const GlobalFormLabel('Pilih Instalasi / Kawasan'),
                GlobalDropdown(
                  hint: '-- Pilih Instalasi --',
                  value: _selectedInstalasi,
                  items: const ['ITRR'],
                  enabled: true,
                  onChanged: (val) => setState(() {
                    _selectedInstalasi = val;
                    _selectedPeriode = null;
                    _selectedSSK = null;
                    _selectedJenis = null;
                  }),
                ),

                const GlobalFormLabel('Periode'),
                GlobalDropdown(
                  hint: _selectedInstalasi == null ? '-- Pilih Instalasi Dulu --' : '-- Pilih Periode --',
                  value: _selectedPeriode,
                  items: _selectedInstalasi != null ? const ['1 Mingguan', '1 Bulanan'] : [],
                  enabled: _selectedInstalasi != null,
                  onChanged: (val) => setState(() {
                    _selectedPeriode = val;
                    _selectedSSK = null;
                    _selectedJenis = null;
                  }),
                ),

                const GlobalFormLabel('SSK'),
                GlobalDropdown(
                  hint: _selectedPeriode == null ? '-- Pilih Periode Dulu --' : '-- Pilih SSK --',
                  value: _selectedSSK,
                  items: _selectedPeriode != null 
                      ? (_selectedPeriode == '1 Mingguan' 
                          ? const [
                              'Sistem Catudaya Listrik Emergency GD 11', 
                              'Sistem Catudaya Listrik Emergency GD 13'
                            ]
                          : const [
                              'Fume Hood Gedung 13'
                            ])
                      : [],
                  enabled: _selectedPeriode != null,
                  onChanged: (val) => setState(() {
                    _selectedSSK = val;
                    _selectedJenis = null;
                  }),
                ),

                const GlobalFormLabel('Jenis Pengujian / Perawatan'),
                GlobalDropdown(
                  hint: _selectedSSK == null ? '-- Pilih SSK Dulu --' : '-- Pilih Jenis Pengujian --',
                  value: _selectedJenis,
                  items: _selectedSSK != null 
                      ? (_selectedSSK!.contains('Fume Hood')
                          ? const ['Laju aliran udara']
                          : const ['Uji running tanpa beban 15 menit'])
                      : [],
                  enabled: _selectedSSK != null,
                  onChanged: (val) => setState(() => _selectedJenis = val),
                ),

                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: onBukaForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3F51B5),
                    disabledBackgroundColor: const Color(0xFFB0BEC5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: isFormComplete ? 4 : 0,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Buka Form Pengujian', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_ios, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _resetForm() {
    setState(() {
      _selectedInstalasi = null;
      _selectedPeriode = null;
      _selectedSSK = null;
      _selectedJenis = null;
    });
  }
}