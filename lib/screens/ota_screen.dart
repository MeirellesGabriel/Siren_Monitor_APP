import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../providers/dashboard_provider.dart';

class OtaScreen extends StatefulWidget {
  const OtaScreen({super.key});

  @override
  State<OtaScreen> createState() => _OtaScreenState();
}

class _OtaScreenState extends State<OtaScreen> {
  String _statusMessage = 'Aguardando seleção do arquivo .bin';
  String? _filePath;

  // URL do ESP32 (usando o IP do Broker MQTT)
  String _getOtaUrl(String brokerIp) {
    // Substitui mqtt:// por http:// e adiciona o endpoint
    return 'http://${brokerIp.replaceAll("mqtt://", "")}/ota_upload';
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['bin'],
      allowMultiple: false,
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _filePath = result.files.single.path;
        _statusMessage = 'Arquivo selecionado: ${result.files.single.name}';
      });
    }
  }

  Future<void> _uploadFile(String brokerIp) async {
    if (_filePath == null) {
      setState(() => _statusMessage = 'Selecione o arquivo .bin primeiro.');
      return;
    }

    setState(() => _statusMessage = 'Enviando firmware... Não desligue o ESP32.');
    
    final url = _getOtaUrl(brokerIp);
    final file = File(_filePath!);
    
    try {
      var request = http.MultipartRequest('POST', Uri.parse(url));
      request.files.add(await http.MultipartFile.fromPath('file', file.path));
      
      var response = await request.send();
      
      if (response.statusCode == 200) {
        setState(() => _statusMessage = '✅ Sucesso! ESP32 está reiniciando.');
      } else {
        final respBody = await response.stream.bytesToString();
        setState(() => _statusMessage = '❌ Falha na OTA (Status: ${response.statusCode}). Resposta: $respBody');
      }
    } catch (e) {
      setState(() => _statusMessage = '❌ Erro de conexão: Verifique o IP do Broker. $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DashboardProvider>(context);
    final primaryColor = Theme.of(context).colorScheme.primary;
    final brokerIp = provider.brokerIp;
    
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(title: const Text("Atualização OTA (Firmware)")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.upgrade, size: 80, color: primaryColor),
              const SizedBox(height: 30),
              
              Text(_statusMessage, textAlign: TextAlign.center, style: TextStyle(color: _statusMessage.startsWith('❌') ? Colors.redAccent : Colors.white)),
              const SizedBox(height: 30),

              // Botão Selecionar Arquivo
              ElevatedButton.icon(
                icon: const Icon(Icons.folder_open),
                label: const Text("Selecionar Arquivo .BIN"),
                onPressed: _pickFile,
              ),
              const SizedBox(height: 20),

              // Botão Enviar
              ElevatedButton.icon(
                icon: const Icon(Icons.cloud_upload),
                label: const Text("Iniciar Atualização"),
                onPressed: _filePath == null ? null : () => _uploadFile(brokerIp),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  minimumSize: const Size(200, 50)
                ),
              ),
              
              const SizedBox(height: 30),
              Text('Dispositivo: $brokerIp/ota_upload', style: const TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}