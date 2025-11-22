import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/dashboard_provider.dart';
import '../models/product_model.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DashboardProvider>(
      builder: (context, provider, child) {
        final products = provider.availableProducts;

        return Scaffold(
          backgroundColor: const Color(0xFF1E1E1E),
          appBar: AppBar(
            title: const Text("Gerenciar Produtos"),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [IconButton(icon: const Icon(Icons.cloud_sync), tooltip: "Sincronizar", onPressed: () => provider.publishCommand("cmd/listar", "1"))],
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: Colors.amber,
            child: const Icon(Icons.add, color: Colors.black),
            onPressed: () => _showEditDialog(context, null),
          ),
          body: products.isEmpty
              ? const Center(child: Text("Nenhum produto cadastrado.", style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final prod = products[index];
                    return Card(
                      color: const Color(0xFF2C2C2C),
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: Colors.amber.withOpacity(0.2), child: const Icon(Icons.inventory_2, color: Colors.amber)),
                        title: Text(prod.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text("ID: ${prod.id}  |  ${prod.power} W  |  ${prod.duration}s", style: const TextStyle(color: Colors.white54)),
                        trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.redAccent), onPressed: () => _confirmDelete(context, provider, prod)),
                        onTap: () => _showEditDialog(context, prod),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  void _showEditDialog(BuildContext context, ProductModel? product) {
    final isEditing = product != null;
    final idController = TextEditingController(text: product?.id ?? "");
    final nameController = TextEditingController(text: product?.name ?? "");
    final powerController = TextEditingController(text: product?.power.toString() ?? "");
    final durationController = TextEditingController(text: product?.duration.toString() ?? "15");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF252525),
        title: Text(isEditing ? "Editar Produto" : "Novo Produto", style: const TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: idController, enabled: !isEditing, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "ID Único (ex: DP300)", labelStyle: TextStyle(color: Colors.grey))),
            const SizedBox(height: 10),
            TextField(controller: nameController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Nome Exibição", labelStyle: TextStyle(color: Colors.grey))),
            const SizedBox(height: 10),
            TextField(controller: powerController, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Potência (W)", labelStyle: TextStyle(color: Colors.grey))),
            const SizedBox(height: 10),
            TextField(controller: durationController, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Duração (s)", labelStyle: TextStyle(color: Colors.grey))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
            onPressed: () {
              final id = idController.text.trim();
              final name = nameController.text.trim();
              final power = double.tryParse(powerController.text.replaceAll(',', '.')) ?? 0.0;
              final duration = int.tryParse(durationController.text) ?? 15;

              if (id.isNotEmpty && name.isNotEmpty && power > 0) {
                Provider.of<DashboardProvider>(context, listen: false).saveProduct(ProductModel(id: id, name: name, power: power, duration: duration));
                Navigator.pop(ctx);
              }
            },
            child: const Text("Salvar", style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, DashboardProvider provider, ProductModel prod) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF252525),
        title: const Text("Excluir?", style: TextStyle(color: Colors.white)),
        content: Text("Remover '${prod.name}'?", style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Não")),
          TextButton(onPressed: () { provider.deleteProduct(prod.id); Navigator.pop(ctx); }, child: const Text("Sim, Excluir", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}