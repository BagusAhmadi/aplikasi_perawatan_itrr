import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../screens/genset/genset_model.dart';

class GlobalRiwayatWidget extends StatefulWidget {
  final List<GensetModel> dataList;
  final Future<void> Function(GensetModel) onBukaPdf;
  final Future<void> Function(GensetModel) onHapus;
  final VoidCallback onRefresh;

  const GlobalRiwayatWidget({
    super.key,
    required this.dataList,
    required this.onBukaPdf,
    required this.onHapus,
    required this.onRefresh,
  });

  @override
  State<GlobalRiwayatWidget> createState() => _GlobalRiwayatWidgetState();
}

class _GlobalRiwayatWidgetState extends State<GlobalRiwayatWidget> {
  DateTime _currentMonth = DateTime.now();
  DateTime? _selectedDate;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  bool _hasDataOnDate(DateTime date) {
    return widget.dataList.any((item) => 
      item.tanggal.year == date.year &&
      item.tanggal.month == date.month &&
      item.tanggal.day == date.day
    );
  }

  List<GensetModel> _getDataForSelectedDate() {
    if (_selectedDate == null) return [];
    return widget.dataList.where((item) => 
      item.tanggal.year == _selectedDate!.year &&
      item.tanggal.month == _selectedDate!.month &&
      item.tanggal.day == _selectedDate!.day
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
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

        // DAFTAR KARTU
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
              child: const Text('Tidak ada perawatan pada tanggal ini.', style: TextStyle(color: Colors.grey)),
            )
          else
            ..._getDataForSelectedDate().map((item) => _buildCard(item)),
        ],
      ],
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

  Widget _buildCard(GensetModel item) {
    bool isFumeHood = item.jenisPengujian == 'Fume Hood';
    Color cardColor = isFumeHood ? Colors.blue.shade50 : Colors.white;
    IconData icon = isFumeHood ? Icons.science : Icons.electrical_services;
    Color iconColor = isFumeHood ? Colors.blue : Colors.orange;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: _isProcessing ? null : () async {
                setState(() => _isProcessing = true);
                await widget.onBukaPdf(item);
                if (mounted) setState(() => _isProcessing = false);
              },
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
                              Icon(icon, size: 20, color: iconColor),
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
                  onPressed: _isProcessing ? null : () => widget.onHapus(item),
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