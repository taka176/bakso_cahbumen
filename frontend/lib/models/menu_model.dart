class MenuModel {
  final int id;
  final String nama;
  final String? deskripsi;
  final double harga;
  final String? foto;
  final int stok;

  const MenuModel({
    required this.id,
    required this.nama,
    this.deskripsi,
    required this.harga,
    this.foto,
    required this.stok,
  });

  factory MenuModel.fromJson(Map<String, dynamic> json) {
    return MenuModel(
      id: _toInt(json['id']),
      nama: json['nama']?.toString() ?? '',
      deskripsi: json['deskripsi']?.toString(),
      harga: _toDouble(json['harga']),
      foto: json['foto']?.toString(),
      stok: _toInt(json['stok']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'deskripsi': deskripsi,
        'harga': harga,
        'foto': foto,
        'stok': stok,
      };
}

int _toInt(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;
double _toDouble(dynamic value) => double.tryParse(value?.toString() ?? '') ?? 0.0;
