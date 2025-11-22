import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/dashboard_provider.dart';
import '../models/batch_log_model.dart';
 // Você precisará criar esta tela (próximo passo)

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // Estado dos Filtros
  bool _showOnlyErrors = false;
  String _searchQuery = "";
  DateTimeRange? _selectedDateRange;
  final TextEditingController _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor = Theme.of(context).colorScheme.surface;

    return Consumer<DashboardProvider>(
      builder: (context, provider, child) {
        // Pega todos os logs e agrupa (o getter faz o trabalho pesado)
        final allGroupedLogs = provider.logsGroupedByBatch;
        
        // 1. Aplica Filtros de Busca/Data
        final filteredBatchIds = allGroupedLogs.keys.where((batchId) {
          final logs = allGroupedLogs[batchId]!;
          
          // Filtro Texto (Busca por Lote ou Operador)
          final operatorName = logs.first.operatorId;
          bool matchesText = _searchQuery.isEmpty || 
                             batchId.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                             operatorName.toLowerCase().contains(_searchQuery.toLowerCase());

          // Filtro Data (Checa se a data do último teste do lote está dentro do range)
          bool matchesDate = true;
          if (_selectedDateRange != null) {
             final batchDate = logs.last.timestamp; // Pega a data do lote (mais antigo)
             matchesDate = batchDate.isAfter(_selectedDateRange!.start.subtract(const Duration(days: 1))) && 
                           batchDate.isBefore(_selectedDateRange!.end.add(const Duration(days: 1)));
          }

          // Filtro Erros (Só mostra se tiver pelo menos 1 erro)
          bool matchesError = !_showOnlyErrors || logs.any((l) => !l.isSuccess);

          return matchesText && matchesDate && matchesError;
        }).toList();

        return Scaffold(
          backgroundColor: const Color(0xFF121212),
          appBar: AppBar(
            title: const Text("Histórico de Lotes"),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              // Botão de Filtro de Erros
              IconButton(
                icon: Icon(Icons.error, color: _showOnlyErrors ? Colors.redAccent : Colors.white54),
                tooltip: "Mostrar Apenas Falhas",
                onPressed: () => setState(() => _showOnlyErrors = !_showOnlyErrors),
              ),
              // Botão de Data
              IconButton(
                icon: Icon(Icons.calendar_today, color: _selectedDateRange != null ? primaryColor : Colors.white54),
                onPressed: () async {
                   final picked = await showDateRangePicker(
                     context: context, 
                     firstDate: DateTime(2024), 
                     lastDate: DateTime.now(),
                     builder: (context, child) {
                        return Theme(data: ThemeData.dark().copyWith(colorScheme: ColorScheme.dark(primary: primaryColor, surface: surfaceColor)), child: child!);
                     }
                   );
                   if (picked != null) setState(() => _selectedDateRange = picked);
                },
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(50),
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Buscar Lote, Operador...",
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: surfaceColor,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
            ),
          ),
          body: filteredBatchIds.isEmpty
              ? const Center(child: Text("Nenhum lote encontrado com os filtros.", style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredBatchIds.length,
                  itemBuilder: (context, index) {
                    final batchId = filteredBatchIds[index];
                    final logs = allGroupedLogs[batchId]!;
                    
                    int total = logs.length;
                    int ok = logs.where((l) => l.isSuccess).length;
                    bool isPerfect = ok == total;
                    
                    return Card(
                      color: surfaceColor,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 4,
                      child: ExpansionTile(
                        collapsedIconColor: Colors.white70,
                        iconColor: primaryColor,
                        leading: CircleAvatar(
                          backgroundColor: isPerfect ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                          child: Icon(
                            isPerfect ? Icons.check : Icons.warning,
                            color: isPerfect ? Colors.green : Colors.red,
                          ),
                        ),
                        title: Text(batchId, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text("${logs.first.operatorId} • $ok/$total OK", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        trailing: Text(DateFormat('dd/MM').format(logs.last.timestamp), style: const TextStyle(color: Colors.white38)),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: ElevatedButton.icon(
                                icon: const Icon(Icons.picture_as_pdf),
                                label: const Text("RELATÓRIO COMPLETO"),
                                onPressed: () {
                                  // Chama o relatório passando os logs específicos
                                  provider.generatePdfReport(logs, batchId);
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: primaryColor, foregroundColor: Colors.black, minimumSize: const Size(double.infinity, 45)),
                            ),
                          )
                        ],
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}