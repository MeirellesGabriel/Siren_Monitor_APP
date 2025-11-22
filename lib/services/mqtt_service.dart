import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttService {
  String broker = '192.168.1.52'; 
  final String clientIdentifier = 'SirenApp_Flutter';
  
  late MqttServerClient client;
  Function(String topic, String payload)? onMessageReceived;

  static final MqttService _instance = MqttService._internal();
  factory MqttService() => _instance;
  MqttService._internal();

  void setBrokerIp(String ip) {
    broker = ip;
  }

  Future<bool> connect() async {
    // Evita reconectar se já estiver ok no mesmo IP
    if (clientOrNull != null && client.connectionStatus!.state == MqttConnectionState.connected && client.server == broker) {
      return true;
    }
    if (clientOrNull != null) client.disconnect();

    client = MqttServerClient(broker, clientIdentifier);
    client.port = 1883;
    client.logging(on: false);
    client.keepAlivePeriod = 20;
    client.onConnected = () => print('MQTT: Conectado');
    
    final connMessage = MqttConnectMessage().withClientIdentifier(clientIdentifier).startClean().withWillQos(MqttQos.atLeastOnce);
    client.connectionMessage = connMessage;

    try {
      await client.connect();
    } catch (e) {
      return false;
    }

    if (client.connectionStatus!.state == MqttConnectionState.connected) {
      client.subscribe('produtos/testes', MqttQos.atMostOnce);
      client.subscribe('produtos/alarme', MqttQos.atLeastOnce);
      client.subscribe('siren/lote/status', MqttQos.atMostOnce);
      client.subscribe('produtos/lista', MqttQos.atMostOnce);
      
      client.updates!.listen((List<MqttReceivedMessage<MqttMessage?>> c) {
        final MqttPublishMessage recMess = c[0].payload as MqttPublishMessage;
        final String pt = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
        if (onMessageReceived != null) onMessageReceived!(c[0].topic, pt);
      });
      return true;
    }
    return false;
  }
  
  MqttServerClient? get clientOrNull {
    try { return client; } catch (e) { return null; }
  }

  void publishMessage(String topic, String message) {
    if (clientOrNull != null && client.connectionStatus!.state == MqttConnectionState.connected) {
      final builder = MqttClientPayloadBuilder();
      builder.addString(message);
      client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
    }
  }

  void disconnect() {
    client.disconnect();
  }
}