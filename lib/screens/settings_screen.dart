import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/dashboard_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _ipController = TextEditingController();
  final _opController = TextEditingController();
  final _sheetController = TextEditingController();
  final _pinController = TextEditingController(); 
  final _newPinController = TextEditingController(); 

  bool _isAdminAuthenticated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showPinDialog();
    });
  }

  void _loadControllers() {
    final provider = Provider.of<DashboardProvider>(context, listen: false);
    _ipController.text = provider.brokerIp;
    _opController.text = provider.lastOperator;
    _sheetController.text = provider.googleSheetUrl;
  }

  Future<void> _showPinDialog() async {
    final provider = Provider.of<DashboardProvider>(context, listen: false);
    bool validated = false;
    String errorText = '';

    TextEditingController currentPinController = TextEditingController(); 

    while (!validated) {
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          return StatefulBuilder(
            builder: (context, setStateInternal) {
              return AlertDialog(
                title: const Text('Acesso de Administrador'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Digite o PIN para alterar as configurações:'),
                    const SizedBox(height: 10),
                    TextField(
                      controller: currentPinController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: "PIN (Padrão: 1234)",
                        errorText: errorText.isEmpty ? null : errorText,
                      ),
                    ),
                  ],
                ),
                actions: <Widget>[
                  TextButton(
                    child: const Text('Cancelar'),
                    onPressed: () {
                      Navigator.of(dialogContext).pop(false);
                    },
                  ),
                  ElevatedButton(
                    child: const Text('Confirmar'),
                    onPressed: () {
                      if (provider.checkAdminPin(currentPinController.text)) {
                        Navigator.of(dialogContext).pop(true);
                      } else {
                        setStateInternal(() {
                          errorText = 'PIN incorreto. Tente novamente.';
                          currentPinController.clear();
                        });
                      }
                    },
                  ),
                ],
              );
            }
          );
        },
      ).then((result) {
        if (result == true) {
          validated = true;
          _isAdminAuthenticated = true;
          _loadControllers();
          setState(() {});
        } else {
          Navigator.of(context).pop(); 
        }
      });
    }
  }

  void _showPinChangeDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Alterar PIN de Administrador'),
          content: TextField(
            controller: _newPinController,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 4,
            decoration: const InputDecoration(hintText: "Novo PIN de 4 dígitos"),
          ),
          actions: [
            TextButton(child: const Text('Cancelar'), onPressed: () => Navigator.pop(context)),
            ElevatedButton(
              child: const Text('Salvar'),
              onPressed: () {
                if (_newPinController.text.length == 4) {
                  Provider.of<DashboardProvider>(context, listen: false).saveAdminPin(_newPinController.text);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("PIN alterado com sucesso!")));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text("O PIN deve ter 4 dígitos."),
                    duration: Duration(seconds: 2),
                  ));
                }
              },
            ),
          ],
        );
      },
    );
  }

  // BOTÃO SALVAR
  Widget _buildSaveButton(BuildContext context) {
    final provider = Provider.of<DashboardProvider>(context, listen: false);
    return SizedBox(
      width: double.infinity, 
      height: 50, 
      child: ElevatedButton(
        onPressed: () {
          provider.saveSettings(
            _ipController.text,
            _opController.text,
            _sheetController.text,
          );

          Navigator.pop(context);

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Configurações Salvas!")),
          );
        }, 
        child: const Text("SALVAR"),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAdminAuthenticated) {
      return Scaffold(
        backgroundColor: const Color(0xFF1E1E1E),
        appBar: AppBar(
          title: const Text("Configurações"),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: const Center(
          child: CircularProgressIndicator(color: Colors.amber),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("Configurações"), 
        backgroundColor: Colors.transparent, 
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_reset),
            onPressed: _showPinChangeDialog,
            tooltip: 'Alterar PIN',
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0), 
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Rede",
              style: TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _ipController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: "IP do Broker MQTT",
                filled: true,
                fillColor: Color(0xFF2C2C2C),
                prefixIcon: Icon(Icons.wifi),
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              "Geral",
              style: TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _opController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: "Operador Padrão (Gabriel / Grace / Sheila)",
                filled: true,
                fillColor: Color(0xFF2C2C2C),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              "Nuvem (Google Sheets)",
              style: TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _sheetController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: "URL do Script (Web App)",
                filled: true,
                fillColor: Color(0xFF2C2C2C),
                prefixIcon: Icon(Icons.cloud_upload),
              ),
            ),
            const Text(
              "Deixe em branco para desativar",
              style: TextStyle(color: Colors.grey, fontSize: 10),
            ),

            const Spacer(), 
            _buildSaveButton(context),
          ],
        ),
      ),
    );
  }
}
