import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class FumeHoodPdfGenerator {
  static Future<Uint8List> buatPdf({
    required DateTime tanggal,
    required bool isBlanko,
    Map<String, dynamic>? dataIsian,
  }) async {
    final doc = pw.Document();

    // 1. Memuat Font Times New Roman
    final fontData = await rootBundle.load('assets/fonts/TIMES.TTF');
    final ttf = pw.Font.ttf(fontData);
    
    final theme = pw.ThemeData.withFont(base: ttf, bold: ttf);
    final textStyle = pw.TextStyle(font: ttf, fontSize: 9); // Font diperkecil agar muat
    final headerStyle = textStyle.copyWith(fontWeight: pw.FontWeight.bold);

    // Memuat Logo
    pw.ImageProvider? logoImage;
    try {
      final ByteData logoData = await rootBundle.load('assets/logo.png');
      logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (e) {}

    final data = dataIsian ?? {};
    
    // List Ruangan
    final List<Map<String, dynamic>> ruanganList = [
      {'nama': 'LAB. SENYAWA BERTANDA 13.01.12', 'fh': ['1', '2']},
      {'nama': 'LAB. PREPARASI TARGET RI 13.01.10', 'fh': ['3']},
      {'nama': 'LAB. PREPARASI HOTCELL 13.01.09', 'fh': ['4', '5']},
      {'nama': 'KENDALI MUTU AKTIF 13.01.08', 'fh': ['6']},
      {'nama': 'GLOVE BOX 13.01.06', 'fh': ['7']},
      {'nama': 'RUANG LAB. SINTESA 13.02.18', 'fh': ['8', '9']},
    ];

    // Lebar kolom yang ditentukan secara manual
    const double wNo = 25;
    const double wRuang = 150;
    const double wFh = 100;
    const double wFlow = 35;
    const double wRata = 45;
    const double wTekanan = 55;
    const double wKet = 100;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(20),
        theme: theme,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // KOP SURAT
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (logoImage != null) pw.Image(logoImage, width: 40, height: 40),
                  pw.SizedBox(width: 12),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('BADAN RISET DAN INOVASI NASIONAL', style: textStyle.copyWith(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                      pw.Text('FORM PENGUJIAN FUME HOOD', style: textStyle.copyWith(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                    ],
                  ),
                ],
              ),
              pw.Divider(thickness: 1),
              pw.SizedBox(height: 8),

              pw.Row(
                children: [
                  pw.Text('Hari / Tanggal : ', style: textStyle),
                  pw.Text(
                    isBlanko ? '..................................................' : DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(tanggal),
                    style: textStyle.copyWith(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),

              // ==========================================
              // HEADER TABEL (MANUAL)
              // ==========================================
              pw.Row(
                children: [
                  _buildCell('NO.', wNo, headerStyle, isHeader: true),
                  _buildCell('NAMA RUANG', wRuang, headerStyle, isHeader: true),
                  _buildCell('NAMA FUME HOOD', wFh, headerStyle, isHeader: true),
                  
                  // PENGUKURAN FLOW (Custom Box)
                  pw.Container(
                    width: wFlow * 3,
                    decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.5)),
                    child: pw.Column(
                      children: [
                        _buildCell('PENGUKURAN FLOW (M/S)', wFlow * 3, headerStyle, isHeader: true, hideBorder: true),
                        pw.Divider(height: 0.5, thickness: 0.5, color: PdfColors.black),
                        pw.Row(
                          children: [
                            _buildCell('1', wFlow, headerStyle, isHeader: true, hideBorder: true),
                            _buildCell('2', wFlow, headerStyle, isHeader: true, hideBorder: true),
                            _buildCell('3', wFlow, headerStyle, isHeader: true, hideBorder: true),
                          ],
                        )
                      ],
                    ),
                  ),

                  _buildCell('RATA-\nRATA', wRata, headerStyle, isHeader: true),
                  _buildCell('Tekanan Medium\nFilter (Pa)', wTekanan, headerStyle, isHeader: true),
                  _buildCell('KETERANGAN', wKet, headerStyle, isHeader: true),
                ],
              ),

              // ==========================================
              // ISI DATA (MANUAL)
              // ==========================================
              ...ruanganList.asMap().entries.expand((entry) {
                int ruangIdx = entry.key;
                var ruang = entry.value;
                List<String> fhList = ruang['fh'];
                double rowHeight = 40; // Tinggi baris

                return fhList.asMap().entries.map((fhEntry) {
                  int fhIdx = fhEntry.key;
                  String fhId = fhEntry.value;
                  bool isFirstRow = fhIdx == 0;

                  // Ambil data
                  String flow1 = isBlanko ? '' : data['fh_${fhId}_flow_0'] ?? '';
                  String flow2 = isBlanko ? '' : data['fh_${fhId}_flow_1'] ?? '';
                  String flow3 = isBlanko ? '' : data['fh_${fhId}_flow_2'] ?? '';
                  String rata = isBlanko ? '' : data['fh_${fhId}_rata'] ?? '';
                  String tekanan = isBlanko ? '' : data['fh_${fhId}_tekanan'] ?? '';
                  String ketRuang = isBlanko ? '' : data['ket_$ruangIdx'] ?? '';

                  // Jika Fume Hood lebih dari 1, kita buat kotak tinggi yang membentang ke bawah (rowspan)
                  // Tapi karena kita pakai Column, kita bisa mengakalinya dengan membuat Container tinggi.
                  
                  return pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // Kolom No (Rowspan manual: tinggi dikali jumlah FH)
                      _buildCell(
                        isFirstRow ? '${ruangIdx + 1}.' : '', 
                        wNo, 
                        textStyle, 
                        height: isFirstRow ? rowHeight * fhList.length : rowHeight,
                        hideTopBorder: !isFirstRow, // Sembunyikan garis atas jika baris ke-2
                      ),
                      // Kolom Nama Ruang (Rowspan manual)
                      _buildCell(
                        isFirstRow ? ruang['nama'] : '', 
                        wRuang, 
                        textStyle, 
                        height: isFirstRow ? rowHeight * fhList.length : rowHeight,
                        hideTopBorder: !isFirstRow,
                      ),
                      // Kolom Nama Fume Hood
                      _buildCell('FUME HOOD $fhId', wFh, textStyle, height: rowHeight),
                      // Kolom Data
                      _buildCell(flow1, wFlow, textStyle, height: rowHeight),
                      _buildCell(flow2, wFlow, textStyle, height: rowHeight),
                      _buildCell(flow3, wFlow, textStyle, height: rowHeight),
                      _buildCell(rata, wRata, textStyle, height: rowHeight),
                      _buildCell(tekanan, wTekanan, textStyle, height: rowHeight),
                      // Kolom Keterangan (Rowspan manual)
                      _buildCell(
                        isFirstRow ? ketRuang : '', 
                        wKet, 
                        textStyle, 
                        height: isFirstRow ? rowHeight * fhList.length : rowHeight,
                        hideTopBorder: !isFirstRow,
                      ),
                    ],
                  );
                });
              }),

              pw.SizedBox(height: 12),

              // ==========================================
              // PETUGAS & CATATAN (MANUAL)
              // ==========================================
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 2,
                    child: pw.Column(
                      children: [
                        _buildRowPetugas('Petugas 1 :', isBlanko ? '' : data['petugas_1'] ?? '', textStyle),
                        _buildRowPetugas('Petugas 2 :', isBlanko ? '' : data['petugas_2'] ?? '', textStyle),
                        _buildRowPetugas('Petugas 3 :', isBlanko ? '' : data['petugas_3'] ?? '', textStyle),
                        _buildRowPetugas('Koordinator Pelaksana Fungsi Operasi :', isBlanko ? '' : data['koordinator'] ?? '', textStyle),
                      ],
                    ),
                  ),
                  pw.Expanded(
                    flex: 1,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(6),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.black, width: 0.5),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('Catatan :', style: textStyle),
                          pw.Text('Batas Kondisi Operasi :', style: textStyle),
                          pw.SizedBox(height: 4),
                          pw.Text('•  Flow : ≥ 0.5 m/s', style: textStyle),
                          pw.Text('•  Tekanan Medium Filter : ≤ 350 Pa', style: textStyle),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  // ==========================================
  // HELPER UNTUK MEMBUAT KOTAK SEL
  // ==========================================
  static pw.Widget _buildCell(
    String text, 
    double width, 
    pw.TextStyle style, {
    double height = 25,
    bool isHeader = false,
    bool hideBorder = false,
    bool hideTopBorder = false,
  }) {
    return pw.Container(
      width: width,
      height: height,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.all(2),
      decoration: hideBorder ? null : pw.BoxDecoration(
        border: pw.Border(
          left: const pw.BorderSide(width: 0.5),
          right: const pw.BorderSide(width: 0.5),
          bottom: const pw.BorderSide(width: 0.5),
          top: hideTopBorder ? pw.BorderSide.none : const pw.BorderSide(width: 0.5),
        ),
      ),
      child: pw.Text(
        text, 
        textAlign: pw.TextAlign.center, 
        style: style,
      ),
    );
  }

  // ==========================================
  // HELPER UNTUK BARIS PETUGAS
  // ==========================================
  static pw.Widget _buildRowPetugas(String label, String value, pw.TextStyle style) {
    return pw.Row(
      children: [
        pw.Container(
          width: 200,
          padding: const pw.EdgeInsets.all(4),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(width: 0.5),
              top: pw.BorderSide(width: 0.5),
              bottom: pw.BorderSide(width: 0.5),
            ),
          ),
          child: pw.Text(label, style: style.copyWith(fontWeight: pw.FontWeight.bold)),
        ),
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(4),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                left: pw.BorderSide(width: 0.5),
                top: pw.BorderSide(width: 0.5),
                bottom: pw.BorderSide(width: 0.5),
                right: pw.BorderSide(width: 0.5),
              ),
            ),
            child: pw.Text(value, style: style),
          ),
        ),
      ],
    );
  }
}