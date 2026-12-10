import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_native_html_to_pdf/flutter_native_html_to_pdf.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'genset_model.dart';

class GensetHtmlGenerator {
  static Future<Uint8List> generatePdf({
    required GensetModel data,
    bool isBlanko = false,
  }) async {
    // 1. Baca Template HTML
    final String htmlTemplate = await rootBundle.loadString('assets/genset_template.html');
    String finalHtml = htmlTemplate;

    // 2. Siapkan Data Dasar
    // Jika blanko, kosongkan tanggal dan gedung
    String tanggal = isBlanko ? '' : DateFormat('dd/MM/yyyy').format(data.tanggal);
    String gedung = isBlanko ? '' : data.gedung;

    // 3. Buat Baris Tabel A (Sebelum)
    String tabelSebelum = "";
    data.radioSebelum.forEach((key, value) {
      tabelSebelum += "<tr><td class='text-left'>$key</td><td>${isBlanko ? '' : value.toUpperCase()}</td></tr>";
    });
    tabelSebelum += "<tr><td class='text-left'>Battery Charger</td><td>${isBlanko ? '' : (data.angkaSaat['Battery Charger'] ?? '-')}</td></tr>";
    tabelSebelum += "<tr><td class='text-left'>Tegangan Battery</td><td>${isBlanko ? '' : (data.angkaSaat['Tegangan Battery'] ?? '-')}</td></tr>";

    // 4. Buat Baris Tabel B (Saat Running)
    String tabelSaat = "";
    List<String> itemsSaat = [
      'Tegangan Output F/F', 'Tegangan Output F/N', 'Frekuensi', 'Cos Phi', 
      'Rpm Motor', 'Hour meter ON', 'Hour meter OFF', 'Temperatur Mesin', 
      'Temperatur Air Cooler', 'Temperatur Oli'
    ];
    for (var key in itemsSaat) {
      tabelSaat += "<tr><td class='text-left'>$key</td><td>${isBlanko ? '' : (data.angkaSaat[key] ?? '-')}</td></tr>";
    }

    // 5. Buat Baris Pelaksana
    String htmlPelaksana = "";
    if (isBlanko) {
      // Jika blanko, buat 5 baris kosong dengan label
      htmlPelaksana = """
        <div class='pelaksana-row'><div class='pelaksana-label'>Pelaksana 1</div><div class='pelaksana-sep'>:</div><div>&nbsp;</div></div>
        <div class='pelaksana-row'><div class='pelaksana-label'>Pelaksana 2</div><div class='pelaksana-sep'>:</div><div>&nbsp;</div></div>
        <div class='pelaksana-row'><div class='pelaksana-label'>Pelaksana 3</div><div class='pelaksana-sep'>:</div><div>&nbsp;</div></div>
        <div class='pelaksana-row'><div class='pelaksana-label'>Pelaksana 4</div><div class='pelaksana-sep'>:</div><div>&nbsp;</div></div>
        <div class='pelaksana-row'><div class='pelaksana-label'>Koordinator Pelaksana Fungsi</div><div class='pelaksana-sep'>:</div><div>&nbsp;</div></div>
      """;
    } else {
      // Jika data asli, ambil dari database
      for (int i = 0; i < data.pelaksana.length; i++) {
        String nama = data.pelaksana[i];
        if (nama.startsWith('Koordinator:')) {
          nama = nama.replaceFirst('Koordinator:', '').trim();
          htmlPelaksana += "<div class='pelaksana-row'><div class='pelaksana-label'>Koordinator Pelaksana Fungsi</div><div class='pelaksana-sep'>:</div><div>$nama</div></div>";
        } else {
          htmlPelaksana += "<div class='pelaksana-row'><div class='pelaksana-label'>Pelaksana ${i + 1}</div><div class='pelaksana-sep'>:</div><div>$nama</div></div>";
        }
      }
    }

    // 6. Ganti Placeholder di HTML
    finalHtml = finalHtml.replaceAll('{{TANGGAL}}', tanggal);
    finalHtml = finalHtml.replaceAll('{{GEDUNG}}', gedung);
    finalHtml = finalHtml.replaceAll('{{TABEL_SEBELUM}}', tabelSebelum);
    finalHtml = finalHtml.replaceAll('{{TABEL_SAAT}}', tabelSaat);
    finalHtml = finalHtml.replaceAll('{{PELAKSANA}}', htmlPelaksana);
    // Jika blanko, catatan dikosongkan juga
    finalHtml = finalHtml.replaceAll('{{CATATAN}}', isBlanko ? '' : (data.catatan.isEmpty ? '-' : data.catatan));

    // 7. Konversi ke PDF
    final converter = FlutterNativeHtmlToPdf();
    final Directory appDocDir = await getApplicationDocumentsDirectory();
    final targetPath = appDocDir.path;
    final targetFileName = 'genset_${DateTime.now().millisecondsSinceEpoch}';

    final generatedPdfFile = await converter.convertHtmlToPdf(
      html: finalHtml,
      targetDirectory: targetPath,
      targetName: targetFileName,
    );

    if (generatedPdfFile == null) {
      throw Exception('Gagal membuat PDF dari HTML');
    }

    return await generatedPdfFile.readAsBytes();
  }
}