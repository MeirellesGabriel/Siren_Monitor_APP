import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/dashboard_provider.dart';
import '../models/product_model.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _loteController = TextEditingController();
  final _operadorController = TextEditingController();
  final _qtdController = TextEditingController(text: "50");
  final _tempoController = TextEditingController(text: "15");
  
  String? _selectedProductId; 

  @override
  void initState() {
    super.initState();
    final provider = Provider.of<DashboardProvider>(context, listen: false);
    
    // Define nome do lote padrão com data
    _loteController.text = "OP-${DateFormat('yyyyMMdd').format(DateTime.now())}-001";
    _operadorController.text = provider.lastOperator;

    // Seleciona primeiro produto se houver
    if (provider.availableProducts.isNotEmpty) {
      _selectedProductId = provider.availableProducts.first.id;
    }
  }

  // Atualiza o tempo quando troca o produto
  void _updateDuration(String? newId) {
    final provider = Provider.of<DashboardProvider>(context, listen: false);
    final selectedProduct = provider.availableProducts.firstWhere(
      (p) => p.id == newId,
      orElse: () => ProductModel(id: '', name: '', power: 0, duration: 15)
    );
    _tempoController.text = selectedProduct.duration.toString();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DashboardProvider>(context);
    final produtos = provider.availableProducts;
    final bool isLoggedIn = provider.activeOperatorId.isNotEmpty;

    // Garante seleção válida
    if (_selectedProductId == null && produtos.isNotEmpty) {
      _selectedProductId = produtos.first.id;
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateDuration(_selectedProductId));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("Iniciar Novo Lote"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text("Configuração", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 30),

              // PAINEL DE LOGIN OU STATUS DE SESSÃO
              if (!isLoggedIn) 
                _buildLoginPanel(provider) 
              else 
                _buildWelcomePanel(provider.activeOperatorId),
              
              const SizedBox(height: 30),

              // FORMULÁRIO (Apenas se logado)
              if (isLoggedIn) 
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    value: _selectedProductId,
                    isExpanded: true,
                    decoration: _inputDecoration("Produto", icon: Icons.inventory_2),
                    dropdownColor: const Color(0xFF2C2C2C),
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                    items: produtos.map((p) => DropdownMenuItem(value: p.id, child: Text(p.name))).toList(),
                    onChanged: (val) {
                      setState(() => _selectedProductId = val);
                      _updateDuration(val);
                    },
                    validator: (v) => v == null ? "Selecione" : null
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _loteController, 
                    style: const TextStyle(color: Colors.white), 
                    decoration: _inputDecoration("Lote", icon: Icons.qr_code), 
                    validator: (v) => v!.isEmpty ? "Obrigatório" : null
                  ),
                  const SizedBox(height: 20),

                  Row(children: [
                      Expanded(
                        child: TextFormField(
                          controller: _qtdController, 
                          keyboardType: TextInputType.number, 
                          style: const TextStyle(color: Colors.white), 
                          decoration: _inputDecoration("Qtd Meta"), 
                          validator: (v) => v!.isEmpty ? "Erro" : null
                        )
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: TextFormField(
                          controller: _tempoController, 
                          keyboardType: TextInputType.number, 
                          style: const TextStyle(color: Colors.white), 
                          decoration: _inputDecoration("Tempo (s)", icon: Icons.timer), 
                          validator: (v) => v!.isEmpty ? "Erro" : null
                        )
                      ),
                  ]),

                  const SizedBox(height: 40),

                  // BOTÃO INICIAR
                  SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: produtos.isEmpty ? null : _submitForm,
                      icon: const Icon(Icons.rocket_launch),
                      label: const Text("INICIAR PRODUÇÃO"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber, 
                        foregroundColor: Colors.black
                      )
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGETS AUXILIARES ---

  Widget _buildLoginPanel(DashboardProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, 
      children: [
        const Text("Login Necessário", style: TextStyle(color: Colors.redAccent)), 
        const SizedBox(height: 10), 
        TextFormField(
          controller: _operadorController, 
          style: const TextStyle(color: Colors.white), 
          decoration: _inputDecoration("ID Operador", icon: Icons.person)
        ), 
        const SizedBox(height: 10), 
        SizedBox(
          width: double.infinity, 
          height: 45, 
          child: ElevatedButton(
            onPressed: () { 
              if (_operadorController.text.isNotEmpty) provider.attemptLogin(_operadorController.text.trim()); 
            }, 
            child: const Text("Entrar")
          )
        )
      ]
    );
  }

  Widget _buildWelcomePanel(String id) {
    return Container(
      padding: const EdgeInsets.all(16), 
      width: double.infinity, 
      decoration: BoxDecoration(color: Colors.amber.withOpacity(0.2), borderRadius: BorderRadius.circular(10)), 
      child: Text("Sessão Ativa: $id", style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold))
    );
  }

  InputDecoration _inputDecoration(String label, {IconData? icon}) {
    return InputDecoration(
      labelText: label, 
      labelStyle: const TextStyle(color: Colors.grey), 
      prefixIcon: icon != null ? Icon(icon, color: Colors.amber) : null, 
      filled: true, 
      fillColor: const Color(0xFF2C2C2C), 
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
    );
  }

  // --- LÓGICA DE ENVIO (CORRIGIDA) ---
  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      final Map<String, dynamic> cmd = {
        "produto_id": _selectedProductId,
        "numero_lote": _loteController.text,
        "operador": _operadorController.text,
        "quantidade_meta": int.parse(_qtdController.text),
        "tempo_teste": int.parse(_tempoController.text)
      };
      
      final provider = Provider.of<DashboardProvider>(context, listen: false);
      
      // CORREÇÃO AQUI: Passando os 3 argumentos (IP, Operador, URL)
      // Mantemos a URL atual (sem alterar) e salvamos o novo operador
      provider.saveSettings(
        provider.brokerIp,       // Mantém IP atual
        _operadorController.text, // Salva novo operador
        provider.googleSheetUrl   // Mantém URL atual (CORREÇÃO DO ERRO G45C924B7)
      );

      provider.publishCommand("cmd/lote/iniciar", jsonEncode(cmd));
      Navigator.pop(context);
    }
  }
}