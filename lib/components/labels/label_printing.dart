import 'dart:typed_data';

import 'package:economat/components/labels/label_format.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Label sheets on A4, in the restaurant's label format, as a PDF for the
/// system's print dialog. The layout is [QrLabel]'s (web print CSS).

typedef _Fonts = ({pw.Font light, pw.Font regular, pw.Font medium, pw.Font bold});

_Fonts? _cached;

Future<_Fonts> _fonts() async {
  Future<pw.Font> load(String weight) async => pw.Font.ttf(await rootBundle.load('assets/fonts/Inter-$weight.ttf'));
  return _cached ??= (
    light: await load('Light'),
    regular: await load('Regular'),
    medium: await load('Medium'),
    bold: await load('SemiBold'),
  );
}

const _mm = PdfPageFormat.mm;

/// The design's pixel (346 px = 91.7 mm) in PDF points.
const _px = LabelFormat.referenceWidthMm / 346 * _mm;

const _ink = PdfColor.fromInt(0xff0a0a0a);
const _muted = PdfColor.fromInt(0xff6f6f6b); // darker than on screen: paper prints light greys poorly
const _line = PdfColor.fromInt(0xffcfcfcf);

Future<Uint8List> labelsPdf(List<LabelData> labels, LabelFormat format, AppLocalizations t) async {
  final fonts = await _fonts();
  final document = pw.Document();
  final width = format.labelWidthMm * _mm, height = format.labelHeightMm * _mm;
  final margin = format.marginMm * _mm, gutter = format.gutterMm * _mm;
  for (var start = 0; start < labels.length; start += format.perPage) {
    final page = labels.skip(start).take(format.perPage).toList();
    document.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (context) => pw.Stack(children: [
        for (var i = 0; i < page.length; i++)
          pw.Positioned(
            left: margin + (i % format.columns) * (width + gutter),
            top: margin + (i ~/ format.columns) * (height + gutter),
            child: pw.SizedBox(width: width, height: height, child: _label(page[i], format, fonts, t)),
          ),
      ]),
    ));
  }
  return document.save();
}

pw.Widget _label(LabelData data, LabelFormat format, _Fonts fonts, AppLocalizations t) {
  final s = format.scale * _px;
  String day(DateTime? d) => d == null ? '—' : DateFormat('dd MMM yyyy', t.localeName).format(d);
  pw.TextStyle text(double size, {pw.Font? font, double spacing = 0, PdfColor color = _ink}) =>
      pw.TextStyle(font: font ?? fonts.regular, fontSize: size * s, letterSpacing: spacing * size * s, color: color);
  pw.Widget caps(String value, double size, double spacing, {PdfColor color = _muted}) =>
      pw.Text(value.toUpperCase(), maxLines: 1, overflow: pw.TextOverflow.clip, style: text(size, font: fonts.bold, spacing: spacing, color: color));
  pw.Widget rule([double height = 1, PdfColor color = _line]) => pw.Container(height: height * s, color: color);
  final category = data.categoryLabel;

  return pw.Container(
    padding: pw.EdgeInsets.fromLTRB(26 * s, 24 * s, 26 * s, 20 * s),
    // A cut line around each label.
    decoration: pw.BoxDecoration(border: pw.Border.all(color: _line, width: 0.5)),
    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(child: caps(data.restaurant, 10, 0.3)),
        pw.SizedBox(width: 10 * s),
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          if (category != null)
            pw.Container(
              padding: pw.EdgeInsets.symmetric(horizontal: 7 * s, vertical: 3 * s),
              decoration: pw.BoxDecoration(border: pw.Border.all(color: _muted, width: 0.5)),
              child: caps(category, 9.5, 0.14, color: _ink),
            ),
          if (data.copies > 1 && data.copy != null)
            pw.Padding(padding: pw.EdgeInsets.only(top: 3 * s), child: pw.Text('${data.copy! + 1}/${data.copies}', style: text(8.5, color: _muted))),
        ]),
      ]),
      pw.SizedBox(height: 10 * s),
      rule(2, _ink),
      pw.SizedBox(height: 10 * s),
      pw.SizedBox(
        height: 50 * s,
        // The name shrinks before being cut off.
        child: pw.FittedBox(fit: pw.BoxFit.scaleDown, alignment: pw.Alignment.centerLeft, child: pw.Text(data.productName, style: text(42, font: fonts.light))),
      ),
      pw.SizedBox(height: 8 * s),
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
        pw.Expanded(child: caps(t.labelExpiresOn, 9.5, 0.2)),
        pw.Text(day(data.expiry), style: text(27, font: fonts.medium)),
      ]),
      pw.SizedBox(height: 10 * s),
      rule(),
      pw.Expanded(
        child: pw.Center(
          child: pw.AspectRatio(
            aspectRatio: 1,
            child: pw.Padding(
              padding: pw.EdgeInsets.all(8 * s),
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(errorCorrectLevel: pw.BarcodeQRCorrectionLevel.quartile),
                data: data.qrValue,
                drawText: false,
                color: PdfColors.black,
              ),
            ),
          ),
        ),
      ),
      pw.Center(child: pw.Text(data.lotCode, style: text(17, font: fonts.medium, spacing: 0.06))),
      pw.SizedBox(height: 10 * s),
      rule(),
      pw.SizedBox(height: 9 * s),
      pw.Row(children: [
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            caps(t.labelPortions, 8.5, 0.2),
            pw.Text(data.quantity, style: text(17)),
          ]),
        ),
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            caps(t.labelReceivedOn, 8.5, 0.2),
            pw.Text(day(data.receivedAt), style: text(17)),
          ]),
        ),
      ]),
    ]),
  );
}

/// The sign to stick on a fridge or a shelf: one page, large QR.
Future<Uint8List> locationPdf({
  required String restaurant, required String name, required String code, required String qr,
  required AppLocalizations t,
}) async {
  final fonts = await _fonts();
  final document = pw.Document();
  pw.TextStyle text(double size, {pw.Font? font, PdfColor color = _ink, double spacing = 0}) =>
      pw.TextStyle(font: font ?? fonts.regular, fontSize: size, color: color, letterSpacing: spacing);
  document.addPage(pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(20 * _mm),
    build: (context) => pw.Center(
      child: pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
        pw.Text(restaurant.toUpperCase(), style: text(12, font: fonts.bold, color: _muted, spacing: 3)),
        pw.SizedBox(height: 24),
        pw.Text(name, textAlign: pw.TextAlign.center, style: text(44, font: fonts.light)),
        pw.SizedBox(height: 32),
        pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(errorCorrectLevel: pw.BarcodeQRCorrectionLevel.quartile),
          data: qr,
          drawText: false,
          width: 100 * _mm,
          height: 100 * _mm,
        ),
        pw.SizedBox(height: 24),
        pw.Text(code, style: text(20, font: fonts.medium, spacing: 1)),
        pw.SizedBox(height: 12),
        pw.Text(t.scanToSee, style: text(12, color: _muted)),
      ]),
    ),
  ));
  return document.save();
}

/// Sends [build]'s PDF to the print dialog. Replaced by tests.
Future<void> Function(Future<Uint8List> Function() build, String name) printPdf =
    (build, name) async => Printing.layoutPdf(onLayout: (_) => build(), name: name, format: PdfPageFormat.a4);

Future<void> printLabels(List<LabelData> labels, LabelFormat format, AppLocalizations t, {String name = 'labels'}) =>
    printPdf(() => labelsPdf(labels, format, t), name);