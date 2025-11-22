class TelemetryModel {
  final String produto;
  final double tensao;
  final double corrente;
  final double potencia;
  final double potenciaMax;
  final bool isApproved;
  final bool isAlarm;

  TelemetryModel({required this.produto, required this.tensao, required this.corrente, required this.potencia, required this.potenciaMax, required this.isApproved, required this.isAlarm});

  factory TelemetryModel.fromJson(Map<String, dynamic> json, bool isFromAlarmTopic) {
    double v = (json['Tensao'] ?? 0).toDouble();
    bool aprovado = (v > 900);
    return TelemetryModel(produto: json['Produto']?.toString() ?? 'Aguardando...', tensao: aprovado ? 0.0 : v, corrente: (json['Corrente'] ?? 0).toDouble(), potencia: (json['Potencia'] ?? 0).toDouble(), potenciaMax: (json['Potencia_Max'] ?? 0).toDouble(), isApproved: aprovado, isAlarm: isFromAlarmTopic);
  }
  
  static TelemetryModel empty() => TelemetryModel(produto: "Aguardando...", tensao: 0, corrente: 0, potencia: 0, potenciaMax: 0, isApproved: false, isAlarm: false);
}