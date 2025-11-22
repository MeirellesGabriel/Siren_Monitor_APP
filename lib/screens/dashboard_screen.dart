import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../providers/dashboard_provider.dart';
import '../models/telemetry_model.dart';
import '../models/batch_log_model.dart';
import 'setup_screen.dart';
import 'settings_screen.dart';
import 'products_screen.dart';
import 'history_screen.dart'; // <--- IMPORTANTE: Link para a tela de histórico

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final surfaceColor = Theme.of(context).colorScheme.surface;

    return Consumer<DashboardProvider>(
      builder: (context, provider, child) {
        final data = provider.telemetry;
        final batch = provider.batchStatus;
        final connected = provider.isConnected;
        final logs = provider.logsList;
        final operatorId = provider.activeOperatorId;
        final appVersion = provider.appVersion;
        final rssi = provider.deviceRssi; // <--- NOVO: Sinal Wi-Fi

        bool hasBatch = batch.isNotEmpty && batch['meta'] != null;
        bool isTesting =
            data.potencia > 0.5 && !data.isApproved && !data.isAlarm;

        return Scaffold(
          backgroundColor: const Color(0xFF121212),
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.access_time_filled, color: primaryColor, size: 40),
                const SizedBox(width: 12),
                const Text('DIPONTO CONTROL'),
              ],
            ),
            actions: [
              if (operatorId.isNotEmpty)
                _buildOperatorBadge(context, operatorId, provider.logout),
              _buildConnectionBadge(connected),
            ],
          ),
          drawer: _buildDrawer(context, appVersion, primaryColor, surfaceColor),
          body: Column(
            children: [
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasBatch)
                        _buildBatchPanel(batch, surfaceColor, primaryColor, provider),
                      if (hasBatch) const SizedBox(height: 16),
                      
                      _buildStatusCard(
                          data, isTesting, surfaceColor, primaryColor),
                      const SizedBox(height: 24),

                      // GAUGES
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildCircularGauge(
                              "Tensão",
                              "${data.tensao.toStringAsFixed(0)}V",
                              data.tensao / 250.0,
                              Colors.blueAccent),
                          _buildCircularGauge(
                              "Corrente",
                              "${data.corrente.toStringAsFixed(2)}A",
                              (data.corrente / 5.0).clamp(0.0, 1.0),
                              Colors.orangeAccent),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // BARRA DE POTÊNCIA
                      _buildPowerBar(data.potencia, data.potenciaMax,
                          primaryColor, surfaceColor),

                      const SizedBox(height: 24),

                      // GRÁFICO
                      SizedBox(
                        height: 150,
                        child: LineChart(_buildModernChart(
                            provider.powerHistory,
                            data.potenciaMax,
                            primaryColor)),
                      ),
                      const SizedBox(height: 16),

                      // --- NOVO: NOME DO PRODUTO + SINAL WI-FI ---
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                           // Ícone de Saúde do Sinal
                           Icon(
                              rssi > -70 ? Icons.wifi : Icons.wifi_2_bar, 
                              color: rssi > -70 ? Colors.green : Colors.orange,
                              size: 16
                           ),
                           const SizedBox(width: 8),
                           Text(data.produto,
                              style: const TextStyle(
                                  fontSize: 18, color: Colors.white70)),
                        ],
                      ),
                      // -------------------------------------------
                      
                      const SizedBox(height: 16),

                      // Grid de Sensores (Responsivo)
                      GridView.extent(
                        maxCrossAxisExtent: 200, 
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 1.4,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        children: [
                          _buildSensorCard("Potência", data.potencia, data.potenciaMax, "W", Icons.flash_on, surfaceColor, primaryColor),
                          _buildSensorCard("Corrente", data.corrente, 0, "A", Icons.electric_bolt, surfaceColor, Colors.blueAccent),
                          _buildSensorCard("Tensão", data.tensao, 0, "V", Icons.electrical_services, surfaceColor, Colors.white),
                          _buildSensorCard("Limite Max", data.potenciaMax, 0, "W", Icons.vertical_align_top, surfaceColor, Colors.redAccent),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // HISTÓRICO INFERIOR
              Container(
                decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: const [
                      BoxShadow(
                          color: Colors.black45,
                          blurRadius: 10,
                          offset: Offset(0, -2))
                    ]),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                height: 220,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("HISTÓRICO",
                            style: TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                        if (logs.isNotEmpty)
                          Row(
                            children: [
                              IconButton(
                                  icon: Icon(Icons.table_chart,
                                      color: primaryColor),
                                  onPressed: () => provider.exportLogs()),
                              IconButton(
                                  icon: const Icon(Icons.picture_as_pdf,
                                      color: Colors.redAccent),
                                  onPressed: () =>
                                      provider.generatePdfReport()),
                            ],
                          )
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: logs.isEmpty
                          ? const Center(
                              child: Text("Sem dados recentes.",
                                  style: TextStyle(color: Colors.white30)))
                          : ListView.builder(
                              itemCount: logs.length,
                              itemBuilder: (context, index) => _buildLogItem(
                                  context, logs[index], surfaceColor),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- WIDGETS VISUAIS ---

  Widget _buildCircularGauge(
      String label, String value, double percent, Color color) {
    return CircularPercentIndicator(
      radius: 60.0,
      lineWidth: 10.0,
      percent: percent.clamp(0.0, 1.0),
      center: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18.0,
                  color: Colors.white)),
          Text(label,
              style: const TextStyle(fontSize: 12.0, color: Colors.grey)),
        ],
      ),
      progressColor: color,
      backgroundColor: Colors.black26,
      circularStrokeCap: CircularStrokeCap.round,
      animation: true,
      animateFromLastPercent: true,
    );
  }

  Widget _buildPowerBar(
      double power, double max, Color primary, Color surface) {
    double percent = 0.0;
    if (max > 0) percent = (power / max).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: surface, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("POTÊNCIA TOTAL",
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              Text("${power.toStringAsFixed(2)} W",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          LinearPercentIndicator(
            lineHeight: 14.0,
            percent: percent,
            backgroundColor: Colors.black26,
            progressColor: percent > 0.95 ? Colors.red : primary,
            barRadius: const Radius.circular(7),
            animation: true,
            animateFromLastPercent: true,
            padding: EdgeInsets.zero,
          ),
          if (max > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Align(
                  alignment: Alignment.centerRight,
                  child: Text("Limite: ${max.toStringAsFixed(1)} W",
                      style: TextStyle(color: Colors.white30, fontSize: 10))),
            )
        ],
      ),
    );
  }

  Widget _buildOperatorBadge(
      BuildContext context, String operatorId, VoidCallback onLogout) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: primary.withOpacity(0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: primary.withOpacity(0.5))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.person, size: 14, color: Colors.white70),
        const SizedBox(width: 4),
        Text(operatorId,
            style: const TextStyle(fontSize: 12, color: Colors.white)),
        const SizedBox(width: 4),
        InkWell(
            onTap: onLogout,
            child: const Icon(Icons.logout, size: 14, color: Colors.white54))
      ]),
    );
  }

  Widget _buildDrawer(
      BuildContext context, String version, Color primary, Color surface) {
    return Drawer(
      backgroundColor: const Color(0xFF121212),
      child: ListView(padding: EdgeInsets.zero, children: [
        DrawerHeader(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [primary.withOpacity(0.8), const Color(0xFF121212)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(Icons.access_time_filled,
                      color: Colors.white, size: 48),
                  const SizedBox(height: 10),
                  const Text('Diponto Control',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                  Text('v$version',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12))
                ])),
        ListTile(
            leading: Icon(Icons.dashboard, color: primary),
            title: const Text('Dashboard',
                style: TextStyle(color: Colors.white)),
            onTap: () => Navigator.pop(context)),
        ListTile(
            leading: const Icon(Icons.playlist_add, color: Colors.white70),
            title: const Text('Iniciar Novo Lote',
                style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SetupScreen()));
            }),
        ListTile(
            leading: const Icon(Icons.inventory, color: Colors.white70),
            title: const Text('Gerenciar Produtos',
                style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProductsScreen()));
            }),
        // --- LINK PARA HISTÓRICO ---
        ListTile(
            leading: const Icon(Icons.history, color: Colors.white70),
            title: const Text('Relatório por Lote',
                style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()));
            }),
        const Divider(color: Colors.white24),
        ListTile(
            leading: const Icon(Icons.settings, color: Colors.white70),
            title: const Text('Configurações',
                style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()));
            })
      ]),
    );
  }

  Widget _buildLogItem(BuildContext context, BatchLog log, Color surface) {
    return InkWell(
      onTap: () => _showLogDetails(context, log),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
            color: const Color(0xFF2C2C2C),
            borderRadius: BorderRadius.circular(12),
            border: Border(
                left: BorderSide(
                    color: log.isSuccess ? Colors.green : Colors.red,
                    width: 4))),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(log.result,
                style: TextStyle(
                    color: log.isSuccess
                        ? Colors.greenAccent
                        : Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
            Text(DateFormat('HH:mm:ss').format(log.timestamp),
                style: const TextStyle(color: Colors.grey, fontSize: 10))
          ]),
          Text("${log.peakPower.toStringAsFixed(2)} W",
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold))
        ]),
      ),
    );
  }

  void _showLogDetails(BuildContext context, BatchLog log) {
    showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF1E1E1E),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text("RECIBO DE TESTE",
                  style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Icon(log.isSuccess ? Icons.check_circle : Icons.error,
                  size: 60,
                  color: log.isSuccess ? Colors.green : Colors.red),
              const SizedBox(height: 10),
              Text(log.result,
                  style: TextStyle(
                      color: log.isSuccess
                          ? Colors.greenAccent
                          : Colors.redAccent,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              Text(DateFormat('dd/MM/yyyy • HH:mm:ss').format(log.timestamp),
                  style: const TextStyle(color: Colors.white38)),
              const SizedBox(height: 30),
              Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _detailItem("PICO (W)",
                    "${log.peakPower.toStringAsFixed(2)}", Colors.orange),
                _detailItem("CORRENTE (A)",
                    "${log.current.toStringAsFixed(3)}", Colors.blue),
                _detailItem("TENSÃO (V)",
                    "${log.voltage.toStringAsFixed(1)}", Colors.yellow)
              ]),
              const SizedBox(height: 30)
            ])));
  }

  Widget _detailItem(String label, String value, Color color) {
    return Column(children: [
      Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10)),
      const SizedBox(height: 4),
      Text(value,
          style: TextStyle(
              color: color, fontSize: 20, fontWeight: FontWeight.bold))
    ]);
  }

  LineChartData _buildModernChart(
      List<double> history, double limit, Color primary) {
    List<FlSpot> spots = history
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value))
        .toList();
    return LineChartData(
      gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: limit > 0 ? limit / 2 : 1,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: Colors.white10, strokeWidth: 1)),
      titlesData: FlTitlesData(show: false),
      borderData: FlBorderData(show: false),
      minY: 0,
      maxY: limit > 0 ? limit * 1.25 : 10,
      lineBarsData: [
        LineChartBarData(
            spots: spots,
            isCurved: true,
            color: primary,
            barWidth: 3,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                    colors: [primary.withOpacity(0.3), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter))),
        if (limit > 0)
          LineChartBarData(
              spots: List.generate(100, (i) => FlSpot(i.toDouble(), limit)),
              isCurved: false,
              color: Colors.red.withOpacity(0.5),
              barWidth: 1,
              dashArray: [5, 5],
              dotData: FlDotData(show: false))
      ],
    );
  }

  Widget _buildStatusCard(
      TelemetryModel data, bool isTesting, Color surface, Color primary) {
    Color bgColor;
    String statusText;
    IconData statusIcon;
    Color textColor = Colors.white;

    if (data.isAlarm) {
      bgColor = Colors.red[900]!;
      statusText = "REPROVADO";
      statusIcon = Icons.cancel;
    } else if (data.isApproved) {
      bgColor = Colors.green[800]!;
      statusText = "APROVADO";
      statusIcon = Icons.check_circle;
    } else if (isTesting) {
      bgColor = primary.withOpacity(0.2);
      statusText = "TESTANDO...";
      statusIcon = Icons.settings_backup_restore;
      textColor = primary;
    } else {
      bgColor = surface;
      statusText = "AGUARDANDO";
      statusIcon = Icons.hourglass_top;
      textColor = Colors.grey;
    }

    return AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: isTesting ? Border.all(color: primary, width: 2) : null,
            boxShadow: isTesting
                ? [
                    BoxShadow(
                        color: primary.withOpacity(0.4),
                        blurRadius: 15,
                        offset: const Offset(0, 0))
                  ]
                : [
                    BoxShadow(
                        color: Colors.black45,
                        blurRadius: 5,
                        offset: const Offset(0, 2))
                  ]),
        child: Column(children: [
          Icon(statusIcon, size: 40, color: textColor),
          const SizedBox(height: 8),
          Text(statusText,
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                  letterSpacing: 1.5))
        ]));
  }

  Widget _buildBatchPanel(
      Map<String, dynamic> batch, Color surface, Color primary, DashboardProvider provider) { // Recebe provider para KPIs
    int aprov = batch['aprov'] ?? 0;
    int meta = batch['meta'] ?? 1;
    int reprov = batch['reprov'] ?? 0;
    double progress = (aprov / meta).clamp(0.0, 1.0);
    return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white12)),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text("LOTE: ${batch['lote']}",
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            Text("${(progress * 100).toInt()}%",
                style:
                    TextStyle(color: primary, fontWeight: FontWeight.bold))
          ]),
          const SizedBox(height: 10),
          ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: Colors.black,
                  valueColor: AlwaysStoppedAnimation(primary))),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          const SizedBox(height: 8),
          // KPIs INTELIGENTES
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
             _buildKpiItem(Icons.speed, "Ciclo Médio", "${provider.averageCycleTime.toStringAsFixed(1)}s"),
             _buildKpiItem(Icons.timer_off, "Previsão", provider.estimatedCompletionTime),
             _buildKpiItem(Icons.warning_amber, "Falhas", "$reprov", color: reprov > 0 ? Colors.redAccent : Colors.grey)
          ])
        ]));
  }
  
  Widget _buildKpiItem(IconData icon, String label, String value, {Color color = Colors.white}) {
     return Column(children: [
        Icon(icon, color: Colors.white30, size: 16),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(color: Colors.white30, fontSize: 10))
     ]);
  }

  Widget _buildConnectionBadge(bool connected) {
    return Container(
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: connected
                ? Colors.green.withOpacity(0.2)
                : Colors.red.withOpacity(0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: connected ? Colors.green : Colors.red)),
        child: Row(children: [
          Icon(Icons.circle,
              size: 10, color: connected ? Colors.green : Colors.red),
          const SizedBox(width: 8),
          Text(connected ? "ONLINE" : "OFFLINE",
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))
        ]));
  }
  
  Widget _buildSensorCard(String title, double value, double limit, String unit, IconData icon, Color surface, Color accent) {
    double percentage = 0.0; if (limit > 0) percentage = (value / limit).clamp(0.0, 1.0);
    Color barColor = Colors.greenAccent;
    if (percentage > 0.95) barColor = Colors.redAccent; else if (percentage > 0.80) barColor = accent;

    return Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Row(children: [Icon(icon, color: Colors.white38, size: 16), const SizedBox(width: 6), Text(title.toUpperCase(), style: const TextStyle(fontSize: 10, color: Colors.white38, fontWeight: FontWeight.bold))]), Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [Text(value.toStringAsFixed(limit > 0 || unit == 'A' ? 2 : 1), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)), const SizedBox(width: 4), Text(unit, style: const TextStyle(fontSize: 12, color: Colors.white70))]), if (limit > 0) ...[ClipRRect(borderRadius: BorderRadius.circular(2), child: LinearProgressIndicator(value: percentage, backgroundColor: Colors.white10, valueColor: AlwaysStoppedAnimation(barColor), minHeight: 4)), const SizedBox(height: 4), Text("${(percentage * 100).toInt()}%", style: const TextStyle(fontSize: 10, color: Colors.white30))] else ...[const SizedBox(height: 8)]]));
  }
}