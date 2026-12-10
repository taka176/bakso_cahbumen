import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/menu_model.dart';
import '../models/order_model.dart';
import '../services/api_service.dart';
import '../widgets/app_widgets.dart';

// Palet halaman admin: hijau warung dengan latar krem hangat.
const Color _primary = Color(0xFF1E6F4F);
const Color _primaryDark = Color(0xFF0E3B2A);
const Color _pageBg = Color(0xFFF5F2E9);
const Color _cardBorder = Color(0xFFE5E0D3);
const Color _textDark = Color(0xFF1F2A24);
const Color _textMuted = Color(0xFF6C736A);
const Color _softPrimary = Color(0xFFE7F1EA);
const Color _softBlue = Color(0xFFE3F2FD);
const Color _softGreen = Color(0xFFE8F5E9);
const Color _softYellow = Color(0xFFFFF8E1);
const Color _softRed = Color(0xFFFFEBEE);

String _statusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return 'Menunggu';
    case 'diproses':
      return 'Diproses';
    case 'selesai':
      return 'Selesai';
    case 'dibatalkan':
      return 'Dibatalkan';
    default:
      return status;
  }
}

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _statuses = [
    'pending',
    'diproses',
    'selesai',
    'dibatalkan',
  ];

  static const List<String> _filters = [
    'all',
    'pending',
    'diproses',
    'selesai',
    'dibatalkan',
  ];

  late final TabController _tabController;

  List<MenuModel> _menus = [];
  List<OrderModel> _orders = [];
  bool _loadingMenu = true;
  bool _loadingOrders = true;
  String? _errorMenu;
  String? _errorOrders;
  String _orderFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && mounted) setState(() {});
    });
    _loadMenus();
    _loadOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadMenus({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _loadingMenu = true;
        _errorMenu = null;
      });
    }
    try {
      final menus = await ApiService.getMenus();
      if (mounted) setState(() => _menus = menus);
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorMenu = e.message);
    } catch (e) {
      if (mounted) setState(() => _errorMenu = e.toString());
    } finally {
      if (mounted) setState(() => _loadingMenu = false);
    }
  }

  Future<void> _loadOrders({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _loadingOrders = true;
        _errorOrders = null;
      });
    }
    try {
      final orders = await ApiService.getAllOrders();
      if (mounted) setState(() => _orders = orders);
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorOrders = e.message);
    } catch (e) {
      if (mounted) setState(() => _errorOrders = e.toString());
    } finally {
      if (mounted) setState(() => _loadingOrders = false);
    }
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.isEmpty) return '-';
    try {
      return DateFormat('d MMM, HH:mm').format(DateTime.parse(raw).toLocal());
    } catch (_) {
      return raw;
    }
  }

  double get _omzet => _orders
      .where((order) => order.status.toLowerCase() != 'dibatalkan')
      .fold(0.0, (sum, order) => sum + order.totalHarga);

  int get _pendingCount => _orders
      .where((order) => order.status.toLowerCase() == 'pending')
      .length;

  int get _activeMenuCount => _menus.where((menu) => menu.stok > 0).length;

  List<MenuModel> get _lowStockMenus =>
      _menus.where((menu) => menu.stok <= 5).toList();

  List<OrderModel> get _filteredOrders {
    if (_orderFilter == 'all') return _orders;
    return _orders
        .where((order) => order.status.toLowerCase() == _orderFilter)
        .toList();
  }

  String _compactRupiah(double amount) {
    if (amount >= 1000000) {
      return 'Rp${(amount / 1000000).toStringAsFixed(1)}jt';
    }
    if (amount >= 1000) {
      return 'Rp${(amount / 1000).toStringAsFixed(0)}rb';
    }
    return 'Rp${amount.toStringAsFixed(0)}';
  }

  void _notify(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(fontSize: 13)),
          backgroundColor: isError ? const Color(0xFFC62828) : _primaryDark,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
  }

  Future<bool> _confirmDelete(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: _textMuted),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // Form tambah/ubah menu. Logika upload dan simpan tetap sama.
  void _showMenuForm(MenuModel? menu) {
    final namaController = TextEditingController(text: menu?.nama ?? '');
    final deskripsiController =
        TextEditingController(text: menu?.deskripsi ?? '');
    final hargaController = TextEditingController(
      text: menu != null ? menu.harga.toStringAsFixed(0) : '',
    );
    final stokController = TextEditingController(
      text: menu != null ? menu.stok.toString() : '',
    );

    XFile? pickedImage;
    Uint8List? pickedBytes;
    var saving = false;
    var picking = false;
    var popped = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (sheetContext, setSheet) {
          Future<void> pickImage() async {
            if (picking || saving) return;
            setSheet(() => picking = true);
            try {
              final xFile = await ImagePicker().pickImage(
                source: ImageSource.gallery,
                imageQuality: 85,
                maxWidth: 1600,
              );
              if (xFile == null) return;
              final bytes = await xFile.readAsBytes();
              if (!sheetContext.mounted) return;
              if (bytes.lengthInBytes > 2 * 1024 * 1024) {
                _notify(
                  sheetContext,
                  'Ukuran foto lebih dari 2 MB. Pilih gambar yang lebih kecil.',
                  isError: true,
                );
                return;
              }
              setSheet(() {
                pickedImage = xFile;
                pickedBytes = bytes;
              });
            } catch (_) {
              if (sheetContext.mounted) {
                _notify(
                  sheetContext,
                  'Tidak bisa membuka galeri. Coba lagi.',
                  isError: true,
                );
              }
            } finally {
              if (sheetContext.mounted) setSheet(() => picking = false);
            }
          }

          Future<void> save() async {
            final nama = namaController.text.trim();
            final harga = double.tryParse(
              hargaController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
            );
            final stok = int.tryParse(stokController.text.trim());

            if (nama.isEmpty ||
                harga == null ||
                harga <= 0 ||
                stok == null ||
                stok < 0) {
              _notify(
                sheetContext,
                'Isi nama menu, harga di atas 0, dan jumlah stok yang valid.',
                isError: true,
              );
              return;
            }

            setSheet(() => saving = true);
            try {
              await ApiService.saveMenu(
                id: menu?.id,
                nama: nama,
                deskripsi: deskripsiController.text,
                harga: harga,
                stok: stok,
                foto: pickedImage,
              );
              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              popped = true;
              await _loadMenus(showLoading: false);
              if (!mounted) return;
              _notify(
                context,
                menu == null ? 'Menu berhasil ditambahkan.' : 'Menu diperbarui.',
              );
            } on ApiException catch (e) {
              if (sheetContext.mounted) {
                _notify(sheetContext, e.message, isError: true);
              }
            } catch (e) {
              if (sheetContext.mounted) {
                _notify(
                  sheetContext,
                  'Gagal menyimpan menu: $e',
                  isError: true,
                );
              }
            } finally {
              if (!popped && sheetContext.mounted) {
                setSheet(() => saving = false);
              }
            }
          }

          final hasRemotePhoto = menu?.foto != null && menu!.foto!.isNotEmpty;
          final hasImage = pickedBytes != null || hasRemotePhoto;

          Widget photoContent() {
            if (pickedBytes != null) {
              return Image.memory(
                pickedBytes!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                semanticLabel: 'Foto menu yang dipilih',
              );
            }
            if (hasRemotePhoto) {
              return Image.network(
                ApiService.imageUrl(menu.foto),
                fit: BoxFit.cover,
                semanticLabel: menu.nama,
                errorBuilder: (_, __, ___) => _photoPlaceholder(),
              );
            }
            return _photoPlaceholder();
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.9,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            menu == null ? 'Tambah Menu' : 'Ubah Menu',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: _textDark,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Tutup',
                          onPressed: () =>
                              Navigator.of(sheetContext).maybePop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Semantics(
                      button: true,
                      label:
                          hasImage ? 'Ganti foto menu' : 'Tambah foto menu',
                      child: InkWell(
                        onTap: picking || saving ? null : pickImage,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 168,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: _softPrimary,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _cardBorder),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              photoContent(),
                              if (picking)
                                Container(
                                  color: Colors.black26,
                                  alignment: Alignment.center,
                                  child: const CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                ),
                              if (hasImage && !picking)
                                Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(240),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.photo_camera_outlined,
                                          size: 15,
                                          color: _primary,
                                        ),
                                        SizedBox(width: 5),
                                        Text(
                                          'Ganti foto',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: _primaryDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _AdminField(
                      controller: namaController,
                      label: 'Nama menu',
                      icon: Icons.restaurant_menu,
                    ),
                    const SizedBox(height: 12),
                    _AdminField(
                      controller: deskripsiController,
                      label: 'Deskripsi',
                      icon: Icons.description_outlined,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    _AdminField(
                      controller: hargaController,
                      label: 'Harga (Rp)',
                      icon: Icons.payments_outlined,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    _AdminField(
                      controller: stokController,
                      label: 'Stok',
                      icon: Icons.inventory_2_outlined,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 20),
                    _AdminButton(
                      text: menu == null ? 'Simpan Menu' : 'Perbarui Menu',
                      icon: Icons.save_outlined,
                      isLoading: saving,
                      onPressed: save,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _photoPlaceholder() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.add_photo_alternate_outlined,
              size: 30,
              color: _primary,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tambah foto menu',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'JPG, PNG, atau WEBP maksimal 2 MB',
            style: TextStyle(fontSize: 10, color: _textMuted),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteMenu(MenuModel menu) async {
    final ok = await _confirmDelete(
      'Hapus menu?',
      '${menu.nama} akan dihapus permanen.',
    );
    if (!ok || !mounted) return;

    try {
      await ApiService.deleteMenu(menu.id);
      await _loadMenus(showLoading: false);
      if (mounted) _notify(context, 'Menu dihapus.');
    } on ApiException catch (e) {
      if (mounted) _notify(context, e.message, isError: true);
    }
  }

  Future<void> _updateStatus(OrderModel order, String status) async {
    try {
      await ApiService.updateOrderStatus(order.id, status);
      await _loadOrders(showLoading: false);
      if (mounted) _notify(context, 'Status pesanan diperbarui.');
    } on ApiException catch (e) {
      if (mounted) _notify(context, e.message, isError: true);
    }
  }

  Future<void> _deleteOrder(OrderModel order) async {
    final ok = await _confirmDelete(
      'Hapus pesanan?',
      'Pesanan ${order.kodePesanan} akan dihapus permanen.',
    );
    if (!ok || !mounted) return;

    try {
      await ApiService.deleteOrder(order.id);
      await _loadOrders(showLoading: false);
      if (mounted) _notify(context, 'Pesanan dihapus.');
    } on ApiException catch (e) {
      if (mounted) _notify(context, e.message, isError: true);
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (mounted) widget.onLogout();
  }

  // ---------------------------------------------------------------- DASHBOARD

  Widget _buildMetrics() {
    final metrics = [
      _MetricCard(
        label: 'Pendapatan',
        value: _compactRupiah(_omzet),
        icon: Icons.payments_outlined,
        color: _primary,
        softColor: _softPrimary,
      ),
      _MetricCard(
        label: 'Pesanan',
        value: '${_orders.length}',
        icon: Icons.receipt_long_outlined,
        color: const Color(0xFF1E88E5),
        softColor: _softBlue,
      ),
      _MetricCard(
        label: 'Menu Aktif',
        value: '$_activeMenuCount',
        icon: Icons.restaurant_menu,
        color: const Color(0xFF2E7D32),
        softColor: _softGreen,
      ),
      _MetricCard(
        label: 'Menunggu',
        value: '$_pendingCount',
        icon: Icons.hourglass_top_rounded,
        color: const Color(0xFFB26A00),
        softColor: _softYellow,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 118,
      ),
      itemBuilder: (context, index) => metrics[index],
    );
  }

  Widget _buildLowStockCard(List<MenuModel> menus) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          for (var i = 0; i < menus.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: _cardBorder),
            _buildLowStockRow(menus[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildLowStockRow(MenuModel menu) {
    final isEmpty = menu.stok == 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isEmpty ? _softRed : _softPrimary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              size: 18,
              color: isEmpty ? const Color(0xFFC62828) : _primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  menu.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isEmpty ? 'Stok habis' : 'Sisa ${menu.stok} porsi',
                  style: TextStyle(
                    fontSize: 11,
                    color: isEmpty ? const Color(0xFFC62828) : _textMuted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: isEmpty ? _softRed : _softYellow,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isEmpty ? 'Habis' : '${menu.stok}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: isEmpty ? const Color(0xFFC62828) : const Color(0xFF9A6A00),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyLowStock() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Row(
        children: [
          _IconBox(
            icon: Icons.check_circle_outline,
            color: Color(0xFF2E7D32),
            softColor: _softGreen,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Semua stok menu masih aman.',
              style: TextStyle(fontSize: 13, color: _textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrderCard(OrderModel order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const _IconBox(
                icon: Icons.receipt_long_outlined,
                color: _primary,
                softColor: _softPrimary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.kodePesanan,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.namaPelanggan ?? 'Pelanggan'} · ${_formatDate(order.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: _textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                formatRupiah(order.totalHarga),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _primary,
                ),
              ),
              const Spacer(),
              Text(
                '${order.items.length} item',
                style: const TextStyle(fontSize: 10, color: _textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardTab() {
    if (_loadingOrders || _loadingMenu) {
      return const _AdminLoading(message: 'Memuat ringkasan...');
    }
    if (_errorOrders != null || _errorMenu != null) {
      return _AdminError(
        message: _errorOrders ?? _errorMenu!,
        onRetry: () {
          _loadOrders();
          _loadMenus();
        },
      );
    }

    final recentOrders = _orders.take(4).toList();
    final lowStock = _lowStockMenus;

    return RefreshIndicator(
      color: _primary,
      onRefresh: () async {
        await Future.wait([
          _loadMenus(showLoading: false),
          _loadOrders(showLoading: false),
        ]);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
        children: [
          const Text(
            'Ringkasan Hari Ini',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Pantau menu dan pesanan warung secara langsung.',
            style: TextStyle(fontSize: 12, color: _textMuted),
          ),
          const SizedBox(height: 16),
          _buildMetrics(),
          const SizedBox(height: 24),
          _SectionTitle(
            title: 'Stok Menipis',
            subtitle: 'Sisa 5 porsi atau kurang',
            action: _linkButton(
              'Lihat menu',
              () => _tabController.animateTo(1),
            ),
          ),
          const SizedBox(height: 10),
          if (lowStock.isEmpty)
            _buildEmptyLowStock()
          else
            _buildLowStockCard(lowStock.take(4).toList()),
          const SizedBox(height: 24),
          _SectionTitle(
            title: 'Pesanan Terbaru',
            subtitle: '${_orders.length} pesanan tercatat',
            action: _linkButton(
              'Lihat semua',
              () => _tabController.animateTo(2),
            ),
          ),
          const SizedBox(height: 10),
          if (recentOrders.isEmpty)
            const _AdminEmpty(
              icon: Icons.receipt_long_outlined,
              title: 'Belum ada pesanan',
              subtitle: 'Pesanan baru dari pelanggan akan muncul di sini.',
            )
          else
            ...recentOrders.map(_buildRecentOrderCard),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------- MENU

  Widget _buildMenuRow(MenuModel menu) {
    final hasPhoto = menu.foto != null && menu.foto!.isNotEmpty;
    final isEmpty = menu.stok == 0;
    final isLow = menu.stok > 0 && menu.stok <= 5;
    final stockColor = isEmpty
        ? const Color(0xFFC62828)
        : isLow
            ? const Color(0xFF9A6A00)
            : const Color(0xFF2E7D32);
    final stockBg = isEmpty
        ? _softRed
        : isLow
            ? _softYellow
            : _softGreen;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _showMenuForm(menu),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: hasPhoto
                        ? Image.network(
                            ApiService.imageUrl(menu.foto),
                            fit: BoxFit.cover,
                            semanticLabel: menu.nama,
                            errorBuilder: (_, __, ___) =>
                                const _MenuPhotoFallback(),
                          )
                        : const _MenuPhotoFallback(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        menu.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formatRupiah(menu.harga),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: _primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: stockBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isEmpty ? 'Stok habis' : 'Stok ${menu.stok}',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: stockColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Aksi menu',
                  icon: const Icon(Icons.more_vert, color: _textMuted),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showMenuForm(menu);
                    } else if (value == 'delete') {
                      _deleteMenu(menu);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Ubah')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Hapus',
                        style: TextStyle(color: Color(0xFFC62828)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuTab() {
    if (_loadingMenu) {
      return const _AdminLoading(message: 'Memuat menu...');
    }
    if (_errorMenu != null) {
      return _AdminError(message: _errorMenu!, onRetry: () => _loadMenus());
    }

    if (_menus.isEmpty) {
      return RefreshIndicator(
        color: _primary,
        onRefresh: () => _loadMenus(showLoading: false),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 50, 16, 120),
          children: [
            const _AdminEmpty(
              icon: Icons.restaurant_menu,
              title: 'Belum ada menu',
              subtitle: 'Tambahkan menu pertama agar pelanggan bisa memesan.',
            ),
            const SizedBox(height: 16),
            Center(
              child: FilledButton.icon(
                onPressed: () => _showMenuForm(null),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Menu'),
                style: FilledButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: _primary,
      onRefresh: () => _loadMenus(showLoading: false),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_menus.length} menu tersedia',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
              ),
              Text(
                'Kelola menu warung',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ..._menus.map(_buildMenuRow),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------ PESANAN

  Widget _buildOrderCard(OrderModel order) {
    final currentStatus = _statuses.contains(order.status.toLowerCase())
        ? order.status.toLowerCase()
        : 'pending';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.kodePesanan,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      order.namaPelanggan ?? 'Pelanggan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatDate(order.createdAt),
                      style: const TextStyle(fontSize: 10, color: _textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: 12),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.namaMenu ?? 'Menu #${item.menuId}'} × ${item.jumlah}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _textDark,
                      ),
                    ),
                  ),
                  Text(
                    formatRupiah(item.subtotal),
                    style: const TextStyle(fontSize: 12, color: _textMuted),
                  ),
                ],
              ),
            ),
          ),
          if (order.catatan != null && order.catatan!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Catatan: ${order.catatan}',
              style: const TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: _textMuted,
              ),
            ),
          ],
          const Divider(height: 22, color: _cardBorder),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(fontSize: 10, color: _textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatRupiah(order.totalHarga),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _primary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F7F7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _cardBorder),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: currentStatus,
                    isDense: true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 18,
                      color: _textMuted,
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _textDark,
                    ),
                    items: _statuses
                        .map(
                          (status) => DropdownMenuItem<String>(
                            value: status,
                            child: Text(_statusLabel(status)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null && value != currentStatus) {
                        _updateStatus(order, value);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 2),
              IconButton(
                tooltip: 'Hapus pesanan',
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFC62828),
                  size: 20,
                ),
                onPressed: () => _deleteOrder(order),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderTab() {
    if (_loadingOrders) {
      return const _AdminLoading(message: 'Memuat pesanan...');
    }
    if (_errorOrders != null) {
      return _AdminError(message: _errorOrders!, onRetry: () => _loadOrders());
    }

    final orders = _filteredOrders;

    return Column(
      children: [
        SizedBox(
          height: 54,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            children: _filters.map((filter) {
              final selected = _orderFilter == filter;
              final label = filter == 'all' ? 'Semua' : _statusLabel(filter);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => setState(() => _orderFilter = filter),
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: _primary,
                  side: BorderSide(
                    color: selected ? _primary : _cardBorder,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : _textDark,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: _primary,
            onRefresh: () => _loadOrders(showLoading: false),
            child: orders.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 60, 16, 40),
                    children: const [
                      _AdminEmpty(
                        icon: Icons.receipt_long_outlined,
                        title: 'Tidak ada pesanan',
                        subtitle: 'Coba pilih filter status yang lain.',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _buildOrderCard(orders[index]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _linkButton(String text, VoidCallback onTap) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: _primary,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
      child: Text(text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      appBar: AppBar(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 70,
        titleSpacing: 16,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Bakso Cahbumen',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Admin Dashboard',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          tabs: const [
            Tab(text: 'Dashboard'),
            Tab(text: 'Daftar Menu'),
            Tab(text: 'Daftar Pesanan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDashboardTab(),
          _buildMenuTab(),
          _buildOrderTab(),
        ],
      ),
      floatingActionButton: _tabController.index == 1
          ? FloatingActionButton.extended(
              onPressed: () => _showMenuForm(null),
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              elevation: 3,
              icon: const Icon(Icons.add),
              label: const Text(
                'Tambah Menu',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
    );
  }
}

// ------------------------------------------------------------- WIDGET BANTU

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.softColor,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color softColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: softColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const Spacer(),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: _textMuted),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
    this.action,
  });

  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: _textMuted),
              ),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    late final Color background;
    late final Color foreground;

    switch (status.toLowerCase()) {
      case 'pending':
        background = _softYellow;
        foreground = const Color(0xFF9A6A00);
        break;
      case 'diproses':
        background = _softBlue;
        foreground = const Color(0xFF1565C0);
        break;
      case 'selesai':
        background = _softGreen;
        foreground = const Color(0xFF2E7D32);
        break;
      case 'dibatalkan':
        background = _softRed;
        foreground = const Color(0xFFC62828);
        break;
      default:
        background = Colors.grey.shade200;
        foreground = Colors.grey.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _AdminField extends StatelessWidget {
  const _AdminField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: _cardBorder),
    );

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _textMuted),
        prefixIcon: Icon(icon, color: _primary, size: 20),
        filled: true,
        fillColor: const Color(0xFFFAFAFA),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: _primary, width: 1.5),
        ),
        errorBorder: border.copyWith(
          borderSide: const BorderSide(color: Color(0xFFC62828)),
        ),
        focusedErrorBorder: border.copyWith(
          borderSide: const BorderSide(color: Color(0xFFC62828), width: 1.5),
        ),
      ),
    );
  }
}

class _AdminButton extends StatelessWidget {
  const _AdminButton({
    required this.text,
    required this.icon,
    required this.onPressed,
    this.isLoading = false,
  });

  final String text;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: _primary.withAlpha(120),
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: isLoading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.4,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 19),
                const SizedBox(width: 8),
                Text(text),
              ],
            ),
    );
  }
}

class _AdminLoading extends StatelessWidget {
  const _AdminLoading({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: _primary),
          const SizedBox(height: 14),
          Text(message, style: const TextStyle(color: _textMuted)),
        ],
      ),
    );
  }
}

class _AdminError extends StatelessWidget {
  const _AdminError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: Color(0xFFBDBDBD)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _textMuted),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Coba lagi'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primary,
                side: const BorderSide(color: _primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminEmpty extends StatelessWidget {
  const _AdminEmpty({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: _softPrimary,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 38, color: _primary),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  const _IconBox({
    required this.icon,
    required this.color,
    required this.softColor,
  });

  final IconData icon;
  final Color color;
  final Color softColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: softColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 19),
    );
  }
}

class _MenuPhotoFallback extends StatelessWidget {
  const _MenuPhotoFallback();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: _softPrimary,
      child: Center(
        child: Icon(Icons.fastfood, color: _primary, size: 24),
      ),
    );
  }
}
