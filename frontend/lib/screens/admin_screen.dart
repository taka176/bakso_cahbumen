import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/menu_model.dart';
import '../models/order_model.dart';
import '../services/api_service.dart';
import '../widgets/app_widgets.dart';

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

  String _statusLabel(String status) {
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

  int get _activeMenuCount =>
      _menus.where((menu) => menu.stok > 0).length;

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

  Future<bool> _confirmDelete(String title, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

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
                showAppSnackBar(
                  sheetContext,
                  'Photo is larger than 2 MB. Choose a smaller image.',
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
                showAppSnackBar(
                  sheetContext,
                  'Could not open the image picker. Try again.',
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
              showAppSnackBar(
                sheetContext,
                'Enter a name, a price above 0, and a valid stock count.',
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
              showAppSnackBar(
                context,
                menu == null ? 'Menu added.' : 'Menu updated.',
              );
            } on ApiException catch (e) {
              if (sheetContext.mounted) {
                showAppSnackBar(sheetContext, e.message, isError: true);
              }
            } catch (e) {
              if (sheetContext.mounted) {
                showAppSnackBar(
                  sheetContext,
                  'Could not save the menu: $e',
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
                semanticLabel: 'Selected menu photo',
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
                maxHeight: MediaQuery.of(context).size.height * 0.88,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, kPad * 1.5),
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
                    const SizedBox(height: 14),
                    Text(
                      menu == null ? 'Add a menu' : 'Edit menu',
                      style: GoogleFonts.poppins(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      button: true,
                      label: hasImage
                          ? 'Change menu photo'
                          : 'Add a menu photo',
                      child: InkWell(
                        onTap: picking || saving ? null : pickImage,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 168,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8EFE5),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFE7D6C4),
                            ),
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
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.photo_camera_outlined,
                                          size: 15,
                                          color: kPrimary,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          'Change photo',
                                          style: GoogleFonts.poppins(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: kDeep,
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
                    const SizedBox(height: 14),
                    AppTextField(
                      controller: namaController,
                      label: 'Menu name',
                      icon: Icons.restaurant_menu,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: deskripsiController,
                      label: 'Description',
                      icon: Icons.description_outlined,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: hargaController,
                      label: 'Price (Rp)',
                      icon: Icons.attach_money,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: stokController,
                      label: 'Stock',
                      icon: Icons.inventory_2_outlined,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      text: menu == null ? 'Save menu' : 'Update menu',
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
          const Icon(Icons.add_photo_alternate_outlined, size: 38, color: kAccent),
          const SizedBox(height: 8),
          Text(
            'Add a menu photo',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kDeep,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'JPG, PNG, or WEBP up to 2 MB',
            style: GoogleFonts.poppins(
              fontSize: 10,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteMenu(MenuModel menu) async {
    final ok = await _confirmDelete(
      'Delete menu?',
      '${menu.nama} will be removed permanently.',
    );
    if (!ok || !mounted) return;

    try {
      await ApiService.deleteMenu(menu.id);
      await _loadMenus(showLoading: false);
      if (mounted) showAppSnackBar(context, 'Menu deleted.');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    }
  }

  Future<void> _updateStatus(OrderModel order, String status) async {
    try {
      await ApiService.updateOrderStatus(order.id, status);
      await _loadOrders(showLoading: false);
      if (mounted) showAppSnackBar(context, 'Order status updated.');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    }
  }

  Future<void> _deleteOrder(OrderModel order) async {
    final ok = await _confirmDelete(
      'Delete order?',
      'Order ${order.kodePesanan} will be removed permanently.',
    );
    if (!ok || !mounted) return;

    try {
      await ApiService.deleteOrder(order.id);
      await _loadOrders(showLoading: false);
      if (mounted) showAppSnackBar(context, 'Order deleted.');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    }
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (mounted) widget.onLogout();
  }

  Widget _buildMetrics() {
    final metrics = [
      StatCard(
        label: 'Revenue',
        value: _compactRupiah(_omzet),
        icon: Icons.payments_outlined,
        accent: kGold,
      ),
      StatCard(
        label: 'Orders',
        value: '${_orders.length}',
        icon: Icons.receipt_long_outlined,
        accent: kPrimary,
      ),
      StatCard(
        label: 'Active menu',
        value: '$_activeMenuCount',
        icon: Icons.restaurant_menu,
        accent: kAccent,
      ),
      StatCard(
        label: 'Pending',
        value: '$_pendingCount',
        icon: Icons.hourglass_top,
        accent: Colors.amber.shade700,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: metrics.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 124,
          ),
          itemBuilder: (context, index) => metrics[index],
        );
      },
    );
  }

  Widget _buildQuickActionItem(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: kPrimary, size: 23),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1E3D4)),
      ),
      child: Row(
        children: [
          _buildQuickActionItem(
            Icons.add_circle_outline,
            'New menu',
            () => _showMenuForm(null),
          ),
          Container(width: 1, height: 34, color: const Color(0xFFF1E3D4)),
          _buildQuickActionItem(
            Icons.restaurant_menu,
            'Manage menu',
            () => _tabController.animateTo(1),
          ),
          Container(width: 1, height: 34, color: const Color(0xFFF1E3D4)),
          _buildQuickActionItem(
            Icons.receipt_long,
            'Orders',
            () => _tabController.animateTo(2),
          ),
        ],
      ),
    );
  }

  Widget _buildLowStockRow(MenuModel menu) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF2DFC0)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            size: 18,
            color: Colors.amber.shade900,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              menu.nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            menu.stok == 0 ? 'Out of stock' : '${menu.stok} left',
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Colors.amber.shade900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentOrderCard(OrderModel order) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1E3D4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: kPrimary.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.receipt_long, color: kPrimary, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.kodePesanan,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: kDeep,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${order.namaPelanggan ?? 'Customer'} · ${_formatDate(order.createdAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRupiah(order.totalHarga),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: kPrimary,
                ),
              ),
              const SizedBox(height: 5),
              StatusBadge(status: order.statusLabel),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardTab() {
    if (_loadingOrders || _loadingMenu) {
      return const LoadingView(message: 'Loading overview...');
    }
    if (_errorOrders != null || _errorMenu != null) {
      return ErrorView(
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
      color: kPrimary,
      onRefresh: () async {
        await Future.wait([
          _loadMenus(showLoading: false),
          _loadOrders(showLoading: false),
        ]);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(kPad, kPad, kPad, 40),
        children: [
          Text(
            'Today at a glance',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: kDeep,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Live numbers from your menu and orders.',
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),
          _buildMetrics(),
          const SizedBox(height: 18),
          _buildQuickActions(),
          if (lowStock.isNotEmpty) ...[
            const SizedBox(height: 24),
            const SectionHeading(
              title: 'Low stock',
              subtitle: 'Five portions or fewer',
            ),
            const SizedBox(height: 10),
            ...lowStock.take(4).map(_buildLowStockRow),
          ],
          const SizedBox(height: 24),
          SectionHeading(
            title: 'Recent orders',
            subtitle: '${_orders.length} orders recorded',
            action: TextButton(
              onPressed: () => _tabController.animateTo(2),
              child: const Text('View all'),
            ),
          ),
          const SizedBox(height: 10),
          if (recentOrders.isEmpty)
            const EmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              subtitle: 'New customer orders will appear here.',
            )
          else
            ...recentOrders.map(_buildRecentOrderCard),
        ],
      ),
    );
  }

  Widget _buildMenuRow(MenuModel menu) {
    final hasPhoto = menu.foto != null && menu.foto!.isNotEmpty;
    final stockColor = menu.stok == 0
        ? Colors.red.shade700
        : menu.stok <= 5
            ? Colors.orange.shade800
            : Colors.green.shade700;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1E3D4)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _showMenuForm(menu),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 58,
                    height: 58,
                    child: hasPhoto
                        ? Image.network(
                            ApiService.imageUrl(menu.foto),
                            fit: BoxFit.cover,
                            semanticLabel: menu.nama,
                            errorBuilder: (_, __, ___) => const _MenuPhotoFallback(),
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
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatRupiah(menu.harga),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: kPrimary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: stockColor.withAlpha(22),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          menu.stok == 0
                              ? 'Out of stock'
                              : '${menu.stok} in stock',
                          style: GoogleFonts.poppins(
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
                  tooltip: 'Menu actions',
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showMenuForm(menu);
                    } else if (value == 'delete') {
                      _deleteMenu(menu);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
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
    if (_loadingMenu) return const LoadingView(message: 'Loading menu...');
    if (_errorMenu != null) {
      return ErrorView(message: _errorMenu!, onRetry: () => _loadMenus());
    }

    if (_menus.isEmpty) {
      return RefreshIndicator(
        color: kPrimary,
        onRefresh: () => _loadMenus(showLoading: false),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(kPad, 40, kPad, 110),
          children: [
            const EmptyView(
              icon: Icons.restaurant_menu,
              title: 'No menu yet',
              subtitle: 'Add your first item so customers can order.',
            ),
            const SizedBox(height: 8),
            Center(
              child: FilledButton.icon(
                onPressed: () => _showMenuForm(null),
                icon: const Icon(Icons.add),
                label: const Text('Add menu'),
                style: FilledButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: kPrimary,
      onRefresh: () => _loadMenus(showLoading: false),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(kPad, kPad, kPad, 110),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_menus.length} menu items',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: kDeep,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _showMenuForm(null),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New menu'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ..._menus.map(_buildMenuRow),
        ],
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    final currentStatus = _statuses.contains(order.status.toLowerCase())
        ? order.status.toLowerCase()
        : 'pending';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1E3D4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.kodePesanan,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.namaPelanggan ?? 'Customer'} · ${_formatDate(order.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: order.statusLabel),
            ],
          ),
          const SizedBox(height: 10),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '${item.namaMenu ?? 'Menu #${item.menuId}'} x ${item.jumlah}',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
            ),
          ),
          if (order.catatan != null && order.catatan!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Note: ${order.catatan}',
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: Colors.grey.shade600,
              ),
            ),
          ],
          const Divider(height: 20),
          Row(
            children: [
              Text(
                formatRupiah(order.totalHarga),
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: kPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: kBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE7D6C4)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: currentStatus,
                    isDense: true,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: Colors.black87,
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
                tooltip: 'Delete order',
                icon: Icon(
                  Icons.delete_outline,
                  color: Colors.red.shade700,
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
      return const LoadingView(message: 'Loading orders...');
    }
    if (_errorOrders != null) {
      return ErrorView(message: _errorOrders!, onRetry: () => _loadOrders());
    }

    final orders = _filteredOrders;

    return Column(
      children: [
        SizedBox(
          height: 54,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(kPad, 10, kPad, 6),
            children: _filters.map((filter) {
              final selected = _orderFilter == filter;
              final label = filter == 'all' ? 'All' : _statusLabel(filter);
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => setState(() => _orderFilter = filter),
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: kPrimary,
                  side: BorderSide(
                    color: selected ? kPrimary : const Color(0xFFE7D6C4),
                  ),
                  labelStyle: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.black87,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: kPrimary,
            onRefresh: () => _loadOrders(showLoading: false),
            child: orders.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(kPad, 60, kPad, 40),
                    children: const [
                      EmptyView(
                        icon: Icons.receipt_long_outlined,
                        title: 'No orders in this view',
                        subtitle: 'Try another status filter.',
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(kPad, 4, kPad, 40),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        backgroundColor: kPrimary,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [kAccent, kPrimary],
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Cahbumen Admin',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Manage menu and orders',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.white.withAlpha(220),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: GoogleFonts.poppins(fontSize: 12),
          tabs: const [
            Tab(text: 'Dashboard'),
            Tab(text: 'Menu'),
            Tab(text: 'Orders'),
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
              backgroundColor: kDeep,
              foregroundColor: Colors.white,
              elevation: 4,
              icon: const Icon(Icons.add),
              label: Text(
                'New menu',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
    );
  }
}

class _MenuPhotoFallback extends StatelessWidget {
  const _MenuPhotoFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF6EADF),
      child: const Center(
        child: Icon(Icons.fastfood, color: kAccent, size: 22),
      ),
    );
  }
}
