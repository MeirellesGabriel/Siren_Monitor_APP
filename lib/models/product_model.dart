class ProductModel {
  final String id;
  final String name;
  final double power;
  final int duration;

  ProductModel({required this.id, required this.name, required this.power, required this.duration});

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] ?? '',
      name: json['Nome'] ?? 'Desconhecido',
      power: (json['Potencia'] ?? 0).toDouble(),
      duration: (json['Tempo'] ?? 15) as int,
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'Nome': name, 'Potencia': power, 'Tempo': duration};
}