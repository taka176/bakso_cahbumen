class OrderItemModel {
  final int? id;
  final int menuId;
  final String? namaMenu;
  final double? harga;
  final int jumlah;
  final double subtotal;

  const OrderItemModel({
    this.id,
    required this.menuId,
    this.namaMenu,
    this.harga,
    required this.jumlah,
    required this.subtotal,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? ''),
      menuId: _toInt(json['menu_id']),
      namaMenu: json['nama_menu']?.toString(),
      harga: json['harga'] != null ? _toDouble(json['harga']) : null,
      jumlah: _toInt(json['jumlah']),
      subtotal: _toDouble(json['subtotal']),
    );
  }
}

class OrderModel {
  final int id;
  final int userId;
  final String kodePesanan;
  final String status;
  final double totalHarga;
  final String? catatan;
  final String? namaPelanggan;
  final String? createdAt;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.userId,
    required this.kodePesanan,
    required this.status,
    required this.totalHarga,
    this.catatan,
    this.namaPelanggan,
    this.createdAt,
    this.items = const [],
  });

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending';
      case 'diproses':
        return 'Processing';
      case 'selesai':
        return 'Completed';
      case 'dibatalkan':
        return 'Cancelled';
      default:
        return status;
    }
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List? ?? const [];
    final items = rawItems
        .map((e) => OrderItemModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    return OrderModel(
      id: _toInt(json['id']),
      userId: _toInt(json['user_id']),
      kodePesanan: json['kode_pesanan']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      totalHarga: _toDouble(json['total_harga']),
      catatan: json['catatan']?.toString(),
      namaPelanggan: json['nama_pelanggan']?.toString(),
      createdAt: json['created_at']?.toString(),
      items: items,
    );
  }
}

int _toInt(dynamic value) => int.tryParse(value?.toString() ?? '') ?? 0;
double _toDouble(dynamic value) => double.tryParse(value?.toString() ?? '') ?? 0.0;
