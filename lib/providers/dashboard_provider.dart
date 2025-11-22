import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart'; 
import 'package:share_plus/share_plus.dart'; 
import 'package:wakelock_plus/wakelock_plus.dart'; 
import 'package:package_info_plus/package_info_plus.dart'; 
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

import '../services/mqtt_service.dart';
import '../services/notification_service.dart';
import '../services/pdf_service.dart'; 
import '../models/telemetry_model.dart';
import '../models/product_model.dart';
import '../models/batch_log_model.dart';

class DashboardProvider with ChangeNotifier {
  // --- CONFIGURAÇÃO PREDITIVA ---
  static const double TOLERANCE_PERCENT = 0.10; // 10% de desvio permitido
  static const int LOGS_FOR_AVERAGE = 50; // Amostra
  // -----------------------------
  
  // --- CONFIGURAÇÃO DE SEGURANÇA ---
  static const String _adminId = "Gabriel"; 
  final List<String> _allowedOperators = ["Grace", "Sheila"];
  String _adminPin = "1234";
  
  final MqttService _mqttService = MqttService();
  final NotificationService _notificationService = NotificationService();
  final PdfService _pdfService = PdfService();
  
  TelemetryModel _currentTelemetry = TelemetryModel.empty();
  bool _isConnected = false;
  Timer? _watchdogTimer;
  
  List<double> powerHistory = List.generate(100, (index) => 0.0);
  List<BatchLog> logs = [];
  Map<String, dynamic> _batchStatus = {};
  List<ProductModel> _availableProducts = [];
  
  String _brokerIp = "192.168.1.52";
  String _lastOperator = "";
  String _activeOperatorId = "";
  String _appVersion = '1.0.0'; 
  String _googleSheetUrl = "";

  // KPIs
  DateTime? _batchStartTime;
  double _averageCycleTime = 0.0;
  String _estimatedCompletionTime = "--:--";
  int _deviceRssi = 0;

  // Getters
  TelemetryModel get telemetry => _currentTelemetry;
  bool get isConnected => _isConnected;
  Map<String, dynamic> get batchStatus => _batchStatus;
  List<ProductModel> get availableProducts => _availableProducts;
  List<BatchLog> get logsList => logs;
  String get brokerIp => _brokerIp;
  String get lastOperator => _lastOperator;
  String get activeOperatorId => _activeOperatorId; 
  String get appVersion => _appVersion; 
  double get averageCycleTime => _averageCycleTime;
  String get estimatedCompletionTime => _estimatedCompletionTime;
  int get deviceRssi => _deviceRssi;
  String get googleSheetUrl => _googleSheetUrl;
  String get adminPin => _adminPin; 

  Map<String, List<BatchLog>> get logsGroupedByBatch {
    Map<String, List<BatchLog>> grouped = {};
    for (var log in logs) {
      if (!grouped.containsKey(log.batchId)) {
        grouped[log.batchId] = [];
      }
      grouped[log.batchId]!.add(log);
    }
    return grouped;
  }

  DashboardProvider() {
    WakelockPlus.enable(); 
    _notificationService.init();
    _loadPreferences();
    _loadAppVersion();
    _loadSavedLogs();
  }

  // --- PERSISTÊNCIA E CONFIGURAÇÃO ---
  
  Future<void> _loadSavedLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final String? logsJson = prefs.getString('saved_logs');
    if (logsJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(logsJson);
        logs = decoded.map((item) => BatchLog.fromJson(item)).toList();
        notifyListeners();
      } catch (e) {}
    }
    return;
  }

  Future<void> _saveLogsToDisk() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(logs.take(500).map((e) => e.toJson()).toList());
    await prefs.setString('saved_logs', encoded);
    return;
  }

  Future<void> _loadAppVersion() async {
      try {
          final info = await PackageInfo.fromPlatform();
          _appVersion = info.version;
      } catch (e) { _appVersion = 'Erro'; }
      notifyListeners();
      return;
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _brokerIp = prefs.getString('broker_ip') ?? "192.168.1.52";
    _lastOperator = prefs.getString('last_operator') ?? "Operador";
    _googleSheetUrl = prefs.getString('google_sheet_url') ?? "";
    _adminPin = prefs.getString('admin_pin') ?? "1234";
    _mqttService.setBrokerIp(_brokerIp);
    _initMqtt();
    return;
  }

  Future<void> saveSettings(String newIp, String operatorName, String sheetUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('broker_ip', newIp);
    await prefs.setString('last_operator', operatorName);
    await prefs.setString('google_sheet_url', sheetUrl);
    
    _brokerIp = newIp;
    _lastOperator = operatorName;
    _googleSheetUrl = sheetUrl;
    
    _mqttService.setBrokerIp(newIp);
    _mqttService.disconnect();
    _isConnected = false;
    notifyListeners();
    await _initMqtt();
    return;
  }
  
  Future<void> saveAdminPin(String newPin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('admin_pin', newPin);
    _adminPin = newPin;
    notifyListeners();
    return;
  }
  
  bool checkAdminPin(String pin) {
    return pin == _adminPin;
  }

  // --- LÓGICA DE APRENDIZADO E PREDITIVA (NOVO) ---

  /// Calcula a média histórica de potência para o produto atual.
  Map<String, double> _getHistoricalPowerStats(String productId) {
    if (productId.isEmpty) {
      return {'average': 0.0, 'count': 0.0};
    }
    
    // Filtra os logs de SUCESSO para este produto, limitando aos LOGS_FOR_AVERAGE
    final relevantLogs = logs
        .where((log) => log.isSuccess && log.batchId.contains(productId))
        .take(LOGS_FOR_AVERAGE);

    if (relevantLogs.length < 10) { 
      return {'average': 0.0, 'count': relevantLogs.length.toDouble()};
    }

    double totalPower = relevantLogs.fold(0.0, (sum, log) => sum + log.peakPower);
    double average = totalPower / relevantLogs.length;

    return {'average': average, 'count': relevantLogs.length.toDouble()};
  }

  Future<void> _initMqtt() async {
    _mqttService.onMessageReceived = (topic, payload) {
      if (topic.contains('produtos/testes') || topic.contains('produtos/alarme')) {
        try {
          final data = jsonDecode(payload);
          bool isAlarm = topic.contains('alarme');
          _currentTelemetry = TelemetryModel.fromJson(data, isAlarm);
          
          if (data.containsKey('RSSI')) {
             _deviceRssi = (data['RSSI'] as num).toInt();
          }

          powerHistory.removeAt(0);
          powerHistory.add(_currentTelemetry.potencia);

          if (_currentTelemetry.isApproved || _currentTelemetry.isAlarm) {
            _addLog(_currentTelemetry);
          }
          notifyListeners();
          _resetWatchdog(); 
        } catch (e) {}
      }
      else if (topic.contains('siren/lote/status')) {
        try { 
          _batchStatus = jsonDecode(payload); 
          
          // KPI Calculation
          int aprov = _batchStatus['aprov'] ?? 0;
          int reprov = _batchStatus['reprov'] ?? 0;
          int meta = _batchStatus['meta'] ?? 0;
          int totalFeito = aprov + reprov;

          if (_batchStartTime == null || totalFeito == 0) {
             _batchStartTime = DateTime.now(); _averageCycleTime = 0; _estimatedCompletionTime = "--:--";
          } else {
             final duration = DateTime.now().difference(_batchStartTime!);
             if (totalFeito > 0) {
               _averageCycleTime = duration.inSeconds / totalFeito;
               int falta = meta - totalFeito;
               if (falta > 0 && _averageCycleTime > 0) {
                  final timeToFinish = Duration(seconds: (falta * _averageCycleTime).toInt());
                  final finishDate = DateTime.now().add(timeToFinish);
                  _estimatedCompletionTime = DateFormat('HH:mm').format(finishDate);
               } else if (falta <= 0) _estimatedCompletionTime = "Concluído";
             }
          }

          if (aprov >= meta && meta > 0) _notificationService.showNotification("LOTE CONCLUÍDO", "Meta atingida!", false);
          notifyListeners(); 
        } catch (e) {}
      }
      else if (topic.contains('produtos/lista')) {
        try {
          List<dynamic> list = jsonDecode(payload);
          _availableProducts = list.map((item) => ProductModel.fromJson(item)).toList();
          notifyListeners();
        } catch (e) {}
      }
    };

    _isConnected = await _mqttService.connect();
    notifyListeners();
    return;
  }
  
  void _addLog(TelemetryModel tel) {
    if (logs.isNotEmpty) {
      final diff = DateTime.now().difference(logs.first.timestamp);
      if (diff.inSeconds < 2) return; 
    }
    String currentBatchId = _batchStatus['lote'] ?? "AVULSO-${DateFormat('ddMM').format(DateTime.now())}";
    String currentOpId = _activeOperatorId.isEmpty ? "Anonimo" : _lastOperator; 

    // --- LÓGICA DE APRENDIZADO E PREDITIVO ---
    bool finalIsSuccess = !tel.isAlarm;
    String finalResult = tel.isAlarm ? "FALHA - HARDWARE" : "APROVADO";
    String currentProductId = tel.produto;
    double peakPower = tel.potencia;

    final stats = _getHistoricalPowerStats(currentProductId);
    final historicalAverage = stats['average']!;
    final logCount = stats['count']!;

    if (logCount >= 10 && finalIsSuccess) { // Só checa se o hardware APROVOU
      double upperLimit = historicalAverage * (1 + TOLERANCE_PERCENT);
      double lowerLimit = historicalAverage * (1 - TOLERANCE_PERCENT);
      
      // Checa por desvio (PARA CIMA OU PARA BAIXO)
      if (peakPower > upperLimit || peakPower < lowerLimit) {
        finalIsSuccess = false; // Sobrescreve o status de sucesso
        finalResult = "FALHA - DESVIO PREDITIVO"; // Motivo específico
        _triggerHapticFeedback(true); // Feedback de erro
        _notificationService.showNotification("FALHA PREDITIVA", "Potência (${peakPower.toStringAsFixed(2)}W) fora do padrão histórico!", true);
      }
    }
    
    if(finalIsSuccess) {
       _triggerHapticFeedback(false);
    }
    // --- FIM DA LÓGICA PREDITIVA ---

    BatchLog newLog = BatchLog(
      batchId: currentBatchId,
      operatorId: currentOpId,
      timestamp: DateTime.now(), 
      result: finalResult,
      peakPower: peakPower, 
      voltage: tel.tensao,
      current: tel.corrente,
      isSuccess: finalIsSuccess
    );

    logs.insert(0, newLog);
    if (logs.length > 500) logs.removeLast();
    _saveLogsToDisk();
    
    // ENVIA PARA O GOOGLE SHEETS
    _uploadToCloud(newLog);
  }

  // --- FUNÇÃO DE UPLOAD PARA NUVEM ---
  Future<void> _uploadToCloud(BatchLog log) async {
    if (_googleSheetUrl.isEmpty) return;

    try {
      var body = jsonEncode({
        "date": DateFormat('dd/MM/yyyy').format(log.timestamp),
        "time": DateFormat('HH:mm:ss').format(log.timestamp),
        "batch": log.batchId,
        "op": log.operatorId,
        "prod": _currentTelemetry.produto,
        "res": log.result,
        "watts": log.peakPower,
        "volts": log.voltage,
        "amps": log.current
      });

      await http.post(Uri.parse(_googleSheetUrl), body: body);
      print("CLOUD: Log enviado para o Google Sheets!");
    } catch (e) {
      print("CLOUD ERRO: $e");
    }
  }


  void _resetMetrics() { _batchStartTime = DateTime.now(); _averageCycleTime = 0; _estimatedCompletionTime = "--:--"; }
  
  void attemptLogin(String opId) {
    if (opId.isNotEmpty) {
      if (opId == _adminId || _allowedOperators.contains(opId)) {
        final Map<String, dynamic> cmd = {"op_id": opId, "password": "N/A"};
        publishCommand("cmd/operator/login", jsonEncode(cmd));
        _activeOperatorId = opId;
        _lastOperator = opId;
        notifyListeners();
      } else {
        // Operador não reconhecido
      }
    }
  }

  void logout() {
    _activeOperatorId = ""; 
    _mqttService.disconnect(); 
    _isConnected = false;
    notifyListeners();
    _mqttService.connect();
  }

  Future<void> generatePdfReport([List<BatchLog>? targetLogs, String? targetBatchName]) async {
    final logsToPrint = targetLogs ?? logs;
    if (logsToPrint.isEmpty) return;
    final String batchName = targetBatchName ?? (_batchStatus['lote'] ?? "SESSÃO ATUAL");
    final String operatorName = _lastOperator;
    final String productName = _currentTelemetry.produto.isNotEmpty ? _currentTelemetry.produto : "Geral";

    await _pdfService.generateAndOpenPdf({'lote': batchName, 'op': operatorName}, logsToPrint, productName);
    return;
  }

  Future<void> exportLogs() async {
    // ... (CORPO EXPORT CSV OMITIDO) ...
    return; 
  }

  void saveProduct(ProductModel product) {
    int index = _availableProducts.indexWhere((p) => p.id == product.id);
    if (index >= 0) _availableProducts[index] = product; else _availableProducts.add(product);
    notifyListeners(); 
    _syncProductsToESP();
  }
  void deleteProduct(String id) { _availableProducts.removeWhere((p) => p.id == id); notifyListeners(); _syncProductsToESP(); }
  void _syncProductsToESP() { try { String jsonPayload = jsonEncode(_availableProducts.map((e) => e.toJson()).toList()); _mqttService.publishMessage("cmd/cadastro", jsonEncode(jsonPayload)); } catch (e) {} }

  void _triggerHapticFeedback(bool isError) async {
    if (Platform.isAndroid || Platform.isIOS) {
      if (isError) {
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 100));
        await HapticFeedback.heavyImpact();
      } else {
        await HapticFeedback.mediumImpact();
      }
    }
    return;
  }

  void _resetWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer(const Duration(seconds: 4), () {
      if (!_currentTelemetry.isApproved && !_currentTelemetry.isAlarm) {
        _currentTelemetry = TelemetryModel.empty();
        powerHistory = List.generate(100, (index) => 0.0);
        notifyListeners();
      }
    });
  }
  
  void publishCommand(String topic, String message) { 
      if (topic.contains('lote/iniciar')) _resetMetrics();
      _mqttService.publishMessage(topic, message); 
  }
}