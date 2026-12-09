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
    final textStyle = pw.TextStyle(font: ttf, fontSize: 10);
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

              // INFO TANGGAL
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
              // TABEL UTAMA (MENGGUNAKAN TABLEHELPER)
              // ==========================================
              pw.TableHelper.fromTextArray(
                border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
                headerStyle: headerStyle,
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.white,
                ),
                cellStyle: textStyle,
                cellAlignment: pw.Alignment.center,
                headerAlignment: pw.Alignment.center,
                // Header Baris 1 & 2
                headers: [
                  'NO.',
                  'NAMA RUANG',
                  'NAMA FUME HOOD',
                  'PENGUKURAN FLOW (M/S)\n1', // Angka 1 di bawah teks Flow
                  '2', // Angka 2
                  '3', // Angka 3
                  'RATA-\nRATA',
                  'Tekanan Medium\nFilter (Pa)',
                  'KETERANGAN',
                ],
                columnWidths: {
                  0: const pw.FixedColumnWidth(25),  
                  1: const pw.FlexColumnWidth(2.5),  
                  2: const pw.FlexColumnWidth(2.0),  
                  3: const pw.FixedColumnWidth(35),  
                  4: const pw.FixedColumnWidth(35),  
                  5: const pw.FixedColumnWidth(35),  
                  6: const pw.FixedColumnWidth(45),  
                  7: const pw.FixedColumnWidth(55),  
                  8: const pw.FlexColumnWidth(1.5),  
                },
                data: _generateTableData(ruanganList, data, isBlanko),
              ),
              pw.SizedBox(height: 12),

              // BAGIAN PETUGAS & CATATAN
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 2,
                    child: pw.TableHelper.fromTextArray(
                      border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
                      cellStyle: textStyle,
                      cellAlignment: pw.Alignment.centerLeft,
                      columnWidths: {
                        0: const pw.FixedColumnWidth(180), 
                        1: const pw.FlexColumnWidth(),
                      },
                      data: [
                        ['Petugas 1 :', isBlanko ? '' : data['petugas_1'] ?? ''],
                        ['Petugas 2 :', isBlanko ? '' : data['petugas_2'] ?? ''],
                        ['Petugas 3 :', isBlanko ? '' : data['petugas_3'] ?? ''],
                        ['Koordinator Pelaksana\nFungsi Operasi :', isBlanko ? '' : data['koordinator'] ?? ''],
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
  // FUNGSI MEMBUAT DATA TABEL & MERGE (ROWSPAN)
  // ==========================================
  static List<List<dynamic>> _generateTableData(
    List<Map<String, dynamic>> ruanganList, 
    Map<String, dynamic> data, 
    bool isBlanko
  ) {
    List<List<dynamic>> tableData = [];

    for (int i = 0; i < ruanganList.length; i++) {
      var ruang = ruanganList[i];
      List<String> fhList = ruang['fh'];
      
      for (int j = 0; j < fhList.length; j++) {
        String fhId = fhList[j];
        
        // Ambil data
        String flow1 = isBlanko ? '' : data['fh_${fhId}_flow_0'] ?? '';
        String flow2 = isBlanko ? '' : data['fh_${fhId}_flow_1'] ?? '';
        String flow3 = isBlanko ? '' : data['fh_${fhId}_flow_2'] ?? '';
        String rata = isBlanko ? '' : data['fh_${fhId}_rata'] ?? '';
        String tekanan = isBlanko ? '' : data['fh_${fhId}_tekanan'] ?? '';
        String ketRuang = isBlanko ? '' : data['ket_$i'] ?? '';

        if (j == 0) {
          // Baris pertama: Isi No, Nama Ruang, Keterangan
          tableData.add([
            '${i + 1}.',
            ruang['nama'],
            'FUME HOOD $fhId',
            flow1, flow2, flow3, rata, tekanan,
            ketRuang,
          ]);
        } else {
          // Baris kedua dst: Kosongkan No, Nama Ruang, Keterangan (karena di-merge)
          // Tapi TableHelper akan menangani merge jika sel di atasnya sama (null)
          tableData.add([
            null, // Di-merge dengan atasnya
            null, // Di-merge dengan atasnya
            'FUME HOOD $fhId',
            flow1, flow2, flow3, rata, tekanan,
            null, // Di-merge dengan atasnya
          ]);
        }
      }
    }
    return tableData;
  }
}