import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../models/batch_log_model.dart';

class PdfService {
  Future<void> generateAndOpenPdf(Map<String, dynamic> batchInfo, List<BatchLog> logs, String productName) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.nunitoExtraLight();
    final fontBold = await PdfGoogleFonts.nunitoExtraBold();

    int total = logs.length;
    int approved = logs.where((l) => l.isSuccess).length;
    int failed = logs.where((l) => !l.isSuccess).length;
    double yieldRate = total > 0 ? (approved / total) * 100 : 0;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (pw.Context context) {
          return [
            _buildHeader(batchInfo, productName),
            pw.SizedBox(height: 20),
            _buildStats(total, approved, failed, yieldRate),
            pw.SizedBox(height: 20),
            pw.Text("Detalhamento dos Testes", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            _buildTable(logs),
            pw.SizedBox(height: 40),
            _buildFooter(),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Relatorio_${batchInfo['lote'] ?? 'Diponto'}.pdf',
    );
  }

  pw.Widget _buildHeader(Map<String, dynamic> batch, String product) {
    return pw.Header(level: 0, child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [pw.Text("DIPONTO MONITOR", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.amber)), pw.Text("Relatório de Controle de Qualidade", style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700))]), pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [pw.Text("Data: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}"), pw.Text("Lote: ${batch['lote'] ?? 'N/A'}"), pw.Text("Operador: ${batch['op'] ?? 'N/A'}"), pw.Text("Produto: $product")])]));
  }

  pw.Widget _buildStats(int total, int ok, int nok, double rate) {
    return pw.Container(padding: const pw.EdgeInsets.all(10), decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400), borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)), color: PdfColors.grey100), child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [_statItem("Total Testado", "$total"), _statItem("Aprovados", "$ok", color: PdfColors.green700), _statItem("Reprovados", "$nok", color: PdfColors.red700), _statItem("Yield", "${rate.toStringAsFixed(1)}%")]));
  }

  pw.Widget _statItem(String label, String value, {PdfColor color = PdfColors.black}) {
    return pw.Column(children: [pw.Text(value, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: color)), pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700))]);
  }

  pw.Widget _buildTable(List<BatchLog> logs) {
    return pw.TableHelper.fromTextArray(headers: ['Hora', 'Resultado', 'Pico (W)', 'Tensão (V)'], data: logs.map((log) => [DateFormat('HH:mm:ss').format(log.timestamp), log.isSuccess ? "APROVADO" : "FALHA", "${log.peakPower.toStringAsFixed(2)} W", "${log.voltage.toStringAsFixed(1)} V"]).toList(), headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.black), headerDecoration: const pw.BoxDecoration(color: PdfColors.amber), cellAlignment: pw.Alignment.center, cellStyle: const pw.TextStyle(fontSize: 10));
  }

  pw.Widget _buildFooter() {
    return pw.Column(children: [pw.Divider(color: PdfColors.grey), pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [pw.Text("Gerado automaticamente por Diponto Control System", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey)), pw.Text("Assinatura: __________________________", style: const pw.TextStyle(fontSize: 8))])]);
  }
}