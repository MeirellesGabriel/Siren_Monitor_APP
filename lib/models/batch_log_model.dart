class BatchLog {
  final String batchId;
  final String operatorId;
  final DateTime timestamp;
  final String result;
  final double peakPower;
  final double voltage;
  final double current;
  final bool isSuccess;

  // CORREÇÃO: A palavra required só precisa ser especificada uma vez,
  // na frente do parâmetro nomeado.
  BatchLog({
    required this.batchId,
    required this.operatorId,
    required this.timestamp,
    required this.result,
    required this.peakPower,
    required this.voltage,
    required this.current,
    required this.isSuccess,
  });

  Map<String, dynamic> toJson() => {
    'bid': batchId,
    'oid': operatorId,
    'ts': timestamp.toIso8601String(),
    'res': result,
    'p': peakPower,
    'v': voltage,
    'c': current,
    'ok': isSuccess,
  };

  factory BatchLog.fromJson(Map<String, dynamic> json) {
    return BatchLog(
      batchId: json['bid'] ?? 'Geral',
      operatorId: json['oid'] ?? 'Anonimo',
      timestamp: DateTime.parse(json['ts']),
      result: json['res'],
      peakPower: (json['p'] as num).toDouble(),
      voltage: (json['v'] as num).toDouble(),
      current: (json['c'] as num).toDouble(),
      isSuccess: json['ok'],
    );
  }
}