import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_native_html_to_pdf/flutter_native_html_to_pdf.dart';
import 'package:path_provider/path_provider.dart';

class FumeHoodHtmlGenerator {
  static Future<Uint8List> generatePdf({
    required Map<String, String> dataIsian,
    bool isBlanko = false,
  }) async {
    // 1. Baca file HTML
    final String htmlTemplate = await rootBundle.loadString('assets/fume_hood_template.html');
    String finalHtml = htmlTemplate;

    // 2. Ganti Tanggal
    finalHtml = finalHtml.replaceAll('{{TANGGAL}}', isBlanko ? '............................................' : dataIsian['tanggal'] ?? '');
    
    // 3. Flow, Rata-rata, Tekanan (Fume Hood 1 s/d 9)
    for (int i = 1; i <= 9; i++) {
      finalHtml = finalHtml.replaceAll('{{FLOW_${i}_1}}', isBlanko ? '' : dataIsian['fh_${i}_flow_0'] ?? '');
      finalHtml = finalHtml.replaceAll('{{FLOW_${i}_2}}', isBlanko ? '' : dataIsian['fh_${i}_flow_1'] ?? '');
      finalHtml = finalHtml.replaceAll('{{FLOW_${i}_3}}', isBlanko ? '' : dataIsian['fh_${i}_flow_2'] ?? '');
      
      // PERBAIKAN 1: Hapus kurung kurawal berlebih. 
      // PERBAIKAN 2: Nama key disesuaikan dengan _rataRata['fh_$fhId'] di form.
      finalHtml = finalHtml.replaceAll('{{RATA_$i}}', isBlanko ? '' : dataIsian['fh_$i'] ?? '');
      
      finalHtml = finalHtml.replaceAll('{{TEKANAN_$i}}', isBlanko ? '' : dataIsian['fh_${i}_tekanan'] ?? '');
    }

    // 4. Keterangan (6 Ruang)
    for (int i = 1; i <= 6; i++) {
      finalHtml = finalHtml.replaceAll('{{KET_$i}}', isBlanko ? '' : dataIsian['ket_${i-1}'] ?? '');
    }

    // 5. Petugas
    finalHtml = finalHtml.replaceAll('{{PETUGAS_1}}', isBlanko ? '' : dataIsian['petugas_1'] ?? '');
    finalHtml = finalHtml.replaceAll('{{PETUGAS_2}}', isBlanko ? '' : dataIsian['petugas_2'] ?? '');
    finalHtml = finalHtml.replaceAll('{{PETUGAS_3}}', isBlanko ? '' : dataIsian['petugas_3'] ?? '');
    finalHtml = finalHtml.replaceAll('{{KOORDINATOR}}', isBlanko ? '' : dataIsian['koordinator'] ?? '');

    // 6. Konversi ke PDF
    final converter = FlutterNativeHtmlToPdf();
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final targetPath = appDocDir.path;
    final targetFileName = 'fume_hood_${DateTime.now().millisecondsSinceEpoch}';

    final generatedPdfFile = await converter.convertHtmlToPdf(
      html: finalHtml,
      targetDirectory: targetPath,
      targetName: targetFileName,
    );

    if (generatedPdfFile == null) {
      throw Exception('Gagal membuat PDF dari HTML');
    }

    // 7. Kembalikan bytes
    return await generatedPdfFile.readAsBytes();
  }
}