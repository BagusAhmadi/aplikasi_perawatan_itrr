import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../genset/genset_model.dart';
import '../genset/genset_database.dart';
import '../genset/genset_riwayat_logic.dart';
import '../genset/pdf_preview_screen.dart';
import 'fume_hood_html_generator.dart'; // Import generator HTML Fume Hood

class FumeHoodRiwayatScreen extends StatefulWidget {
  const FumeHoodRiwayatScreen({super.key});

  @override
  State<FumeHoodRiwayatScreen> createState() => _FumeHoodRiwayatScreenState();
}

class _FumeHoodRiwayatScreenState extends State<FumeHoodRiwayatScreen> {
  List<GensetModel> _allData = [];
  bool _isLoading = true;
  bool _isProcessingPdf = false;

  DateTime _currentMonth = DateTime.now();
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _loadData();
    _selectedDate = DateTime.now();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    // Ambil semua data dari database
    final data = await GensetDatabase.bacaSemua();
    
    setState(() {
      // Filter HANYA yang jenisPengujian-nya 'Fume Hood'
      _allData = data.where((item) => item.jenisPengujian == 'Fume Hood').toList();
      _isLoading = false;
    });
  }

  void _hapusData(GensetModel item) async {
    final berhasil = await GensetRiwayatLogic.konfirmasiHapus(context, item);
    if (berhasil) _loadData();
  }

  // ==========================================
  // BUKA PRATINJAU PDF FUME HOOD
  // ==========================================
  Future<void> _bukaPratinjauPdf(GensetModel item) async {
    try {
      // Rekonstruksi data dari database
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
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membuka PDF: $e'), backgroundColor: Colors.red),
      );
    }
  }

  // ==========================================
  // LOGIKA KALENDER
  // ==========================================
  bool _hasDataOnDate(DateTime date) {
    return _allData.any((item) => 
      item.tanggal.year == date.year &&
      item.tanggal.month == date.month &&
      item.tanggal.day == date.day
    );
  }

  List<GensetModel> _getDataForSelectedDate() {
    if (_selectedDate == null) return [];
    return _allData.where((item) => 
      item.tanggal.year == _selectedDate!.year &&
      item.tanggal.month == _selectedDate!.month &&
      item.tanggal.day == _selectedDate!.day
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // KOTAK KALENDER
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, 2))],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () => setState(() => _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1)),
                    ),
                    Text(
                      DateFormat('MMMM yyyy', 'id_ID').format(_currentMonth),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () => setState(() => _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'].map((day) => 
                        SizedBox(
                          width: 44, 
                          child: Text(day, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold))
                        )
                      ).toList(),
                    ),
                  ),
                ),
                
                const Divider(),
                _buildCalendarGrid(),
              ],
            ),
          ),
          
          const SizedBox(height: 24),

          // DAFTAR PERBAIKAN
          if (_selectedDate != null) ...[
            Text(
              'Tanggal Terpilih: ${DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate!)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            
            if (_getDataForSelectedDate().isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                child: const Text('Tidak ada perbaikan Fume Hood pada tanggal ini.', style: TextStyle(color: Colors.grey)),
              )
            else
              ..._getDataForSelectedDate().map((item) => _buildRiwayatCard(item)),
          ],
        ],
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDayOfMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    
    int firstWeekday = firstDayOfMonth.weekday; 
    int totalDays = lastDayOfMonth.day;
    
    List<Widget> dayWidgets = [];

    for (int i = 1; i < firstWeekday; i++) {
      dayWidgets.add(const SizedBox(width: 44, height: 44));
    }

    for (int i = 1; i <= totalDays; i++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, i);
      final hasData = _hasDataOnDate(date);
      final isSelected = _selectedDate != null && 
                         _selectedDate!.day == i && 
                         _selectedDate!.month == _currentMonth.month &&
                         _selectedDate!.year == _currentMonth.year;

      dayWidgets.add(
        Container(
          width: 44, 
          height: 44, 
          alignment: Alignment.center,
          child: GestureDetector(
            onTap: () => setState(() => _selectedDate = date),
            child: Container(
              width: 36, 
              height: 36,
              decoration: BoxDecoration(
                color: isSelected 
                  ? const Color(0xFF3F51B5)
                  : hasData 
                    ? Colors.green 
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? const Color(0xFF3F51B5) : Colors.transparent,
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                '$i',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isSelected || hasData ? Colors.white : Colors.black87,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 308), 
        child: Wrap(
          alignment: WrapAlignment.start,
          children: dayWidgets,
        ),
      ),
    );
  }

  Widget _buildRiwayatCard(GensetModel item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => _bukaPratinjauPdf(item),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.science, size: 20, color: Colors.blue),
                              const SizedBox(width: 8),
                              Text(
                                item.gedung, 
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('Pelaksana: ${item.pelaksana.isNotEmpty ? item.pelaksana.join(", ") : "-"}', style: const TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          const Text('(Ketuk untuk melihat PDF)', style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.blue)),
                        ],
                      ),
                    ),
                    const Icon(Icons.picture_as_pdf, color: Colors.red, size: 28),
                  ],
                ),
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: _isProcessingPdf ? null : () => _hapusData(item),
                  icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                  label: const Text('Hapus', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}