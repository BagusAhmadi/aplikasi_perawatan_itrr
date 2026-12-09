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

    final fontData = await rootBundle.load('assets/fonts/TIMES.TTF');
    final ttf = pw.Font.ttf(fontData);
    final theme = pw.ThemeData.withFont(base: ttf, bold: ttf);
    final textStyle = pw.TextStyle(font: ttf, fontSize: 10);
    final headerStyle = textStyle.copyWith(fontWeight: pw.FontWeight.bold);

    pw.ImageProvider? logoImage;
    try {
      final ByteData logoData = await rootBundle.load('assets/logo.png');
      logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
    } catch (e) {}

    final data = dataIsian ?? {};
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
              // TABEL UTAMA (DENGAN NESTED TABLE UNTUK HEADER)
              // ==========================================
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
                columnWidths: {
                  0: const pw.FixedColumnWidth(25),
                  1: const pw.FlexColumnWidth(2.5),
                  2: const pw.FlexColumnWidth(2.0),
                  3: const pw.FixedColumnWidth(30),
                  4: const pw.FixedColumnWidth(30),
                  5: const pw.FixedColumnWidth(30),
                  6: const pw.FixedColumnWidth(45),
                  7: const pw.FixedColumnWidth(55),
                  8: const pw.FlexColumnWidth(1.5),
                },
                children: [
                  // HEADER BARIS 1
                  pw.TableRow(
                    children: [
                      // NO (Nested table untuk rowspan visual)
                      pw.Container(
                        alignment: pw.Alignment.center,
                        child: pw.Text('NO.', textAlign: pw.TextAlign.center, style: headerStyle),
                      ),
                      pw.Container(
                        alignment: pw.Alignment.center,
                        child: pw.Text('NAMA RUANG', textAlign: pw.TextAlign.center, style: headerStyle),
                      ),
                      pw.Container(
                        alignment: pw.Alignment.center,
                        child: pw.Text('NAMA FUME HOOD', textAlign: pw.TextAlign.center, style: headerStyle),
                      ),
                      
                      // PENGUKURAN FLOW (Nested Table untuk sub-kolom 1,2,3)
                      pw.Container(
                        child: pw.Column(
                          children: [
                            pw.Container(
                              padding: const pw.EdgeInsets.symmetric(vertical: 4),
                              child: pw.Text('PENGUKURAN FLOW (M/S)', textAlign: pw.TextAlign.center, style: headerStyle),
                            ),
                            pw.Divider(height: 1, thickness: 0.5, color: PdfColors.black),
                            pw.Row(
                              children: [
                                pw.Expanded(child: pw.Container(alignment: pw.Alignment.center, child: pw.Text('1', style: headerStyle))),
                                pw.Expanded(child: pw.Container(alignment: pw.Alignment.center, child: pw.Text('2', style: headerStyle))),
                                pw.Expanded(child: pw.Container(alignment: pw.Alignment.center, child: pw.Text('3', style: headerStyle))),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Kolom dummy untuk Flow 1,2,3 (karena sudah ditangani nested table)
                      pw.Container(), pw.Container(),

                      pw.Container(
                        alignment: pw.Alignment.center,
                        child: pw.Text('RATA-\nRATA', textAlign: pw.TextAlign.center, style: headerStyle),
                      ),
                      pw.Container(
                        alignment: pw.Alignment.center,
                        child: pw.Text('Tekanan Medium\nFilter (Pa)', textAlign: pw.TextAlign.center, style: headerStyle),
                      ),
                      pw.Container(
                        alignment: pw.Alignment.center,
                        child: pw.Text('KETERANGAN', textAlign: pw.TextAlign.center, style: headerStyle),
                      ),
                    ],
                  ),

                  // ISI DATA
                  ...ruanganList.asMap().entries.expand((entry) {
                    int ruangIdx = entry.key;
                    var ruang = entry.value;
                    List<String> fhList = ruang['fh'];

                    return fhList.asMap().entries.map((fhEntry) {
                      int fhIdx = fhEntry.key;
                      String fhId = fhEntry.value;
                      bool isFirstRow = fhIdx == 0;

                      String flow1 = isBlanko ? '' : data['fh_${fhId}_flow_0'] ?? '';
                      String flow2 = isBlanko ? '' : data['fh_${fhId}_flow_1'] ?? '';
                      String flow3 = isBlanko ? '' : data['fh_${fhId}_flow_2'] ?? '';
                      String rata = isBlanko ? '' : data['fh_${fhId}_rata'] ?? '';
                      String tekanan = isBlanko ? '' : data['fh_${fhId}_tekanan'] ?? '';
                      String ketRuang = isBlanko ? '' : data['ket_$ruangIdx'] ?? '';

                      return pw.TableRow(
                        children: [
                          // Kolom No & Nama Ruang
                          if (isFirstRow) ...[
                            pw.Container(
                              alignment: pw.Alignment.center,
                              child: pw.Text('${ruangIdx + 1}.', style: textStyle),
                            ),
                            pw.Container(
                              alignment: pw.Alignment.center,
                              child: pw.Text(ruang['nama'], textAlign: pw.TextAlign.center, style: textStyle),
                            ),
                          ] else ...[
                            // Kosongkan karena sudah di-cover oleh logika visual (tidak ada rowspan asli)
                            pw.Container(), pw.Container(),
                          ],

                          pw.Container(
                            alignment: pw.Alignment.center,
                            child: pw.Text('FUME HOOD $fhId', style: textStyle),
                          ),
                          
                          pw.Container(alignment: pw.Alignment.center, child: pw.Text(flow1, style: textStyle)),
                          pw.Container(alignment: pw.Alignment.center, child: pw.Text(flow2, style: textStyle)),
                          pw.Container(alignment: pw.Alignment.center, child: pw.Text(flow3, style: textStyle)),
                          pw.Container(alignment: pw.Alignment.center, child: pw.Text(rata, style: textStyle)),
                          pw.Container(alignment: pw.Alignment.center, child: pw.Text(tekanan, style: textStyle)),
                          
                          if (isFirstRow)
                            pw.Container(
                              alignment: pw.Alignment.center,
                              child: pw.Text(ketRuang, style: textStyle),
                            )
                          else
                            pw.Container(),
                        ],
                      );
                    });
                  }),
                ],
              ),
              pw.SizedBox(height: 12),

              // PETUGAS & CATATAN
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 2,
                    child: pw.Table(
                      border: pw.TableBorder.all(color: PdfColors.black, width: 0.5),
                      columnWidths: {
                        0: const pw.FixedColumnWidth(180),
                        1: const pw.FlexColumnWidth(),
                      },
                      children: [
                        _buildPetugasRow('Petugas 1 :', isBlanko ? '' : data['petugas_1'] ?? '', textStyle),
                        _buildPetugasRow('Petugas 2 :', isBlanko ? '' : data['petugas_2'] ?? '', textStyle),
                        _buildPetugasRow('Petugas 3 :', isBlanko ? '' : data['petugas_3'] ?? '', textStyle),
                        _buildPetugasRow('Koordinator Pelaksana\nFungsi Operasi :', isBlanko ? '' : data['koordinator'] ?? '', textStyle),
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

  static pw.TableRow _buildPetugasRow(String label, String value, pw.TextStyle style) {
    return pw.TableRow(
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Text(label, style: style.copyWith(fontWeight: pw.FontWeight.bold)),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.all(4),
          child: pw.Text(value, style: style),
        ),
      ],
    );
  }
}