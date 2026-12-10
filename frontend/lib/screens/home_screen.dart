// file: lib/screens/home_screen.dart

import 'package:flutter/material.dart';

import '../models/menu_model.dart';
import '../services/api_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/menu_card.dart';
import 'midtrans_webview_screen.dart';
import 'my_orders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  final AppUser user;
  final VoidCallback onLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Map<int, int> _cart = {};
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<int> _orderRefresh = ValueNotifier<int>(0);
  final Set<int> _favorites = <int>{};
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _menuSectionKey = GlobalKey();

  List<MenuModel> _menus = [];
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  String _query = '';
  int _tab = 0;
  bool _showAll = false;
  String _tipePesanan = 'dine_in';

  int get _totalQty => _cart.values.fold(0, (sum, qty) => sum + qty);

  double get _totalPrice {
    var total = 0.0;
    for (final entry in _cart.entries) {
      for (final menu in _menus) {
        if (menu.id == entry.key) {
          total += menu.harga * entry.value;
          break;
        }
      }
    }
    return total;
  }

  List<MenuModel> get _filteredMenus {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _menus;
    return _menus.where((menu) {
      return menu.nama.toLowerCase().contains(query) ||
          (menu.deskripsi ?? '').toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadMenus();
  }

  @override
  void dispose() {
    _noteController.dispose();
    _searchController.dispose();
    _orderRefresh.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToMenu() {
    setState(() => _showAll = true);
    final target = _menuSectionKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _loadMenus({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final menus = await ApiService.getMenus();
      if (mounted) setState(() => _menus = menus);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _addToCart(MenuModel menu) {
    if (menu.stok <= 0) {
      showAppSnackBar(context, 'Stok ${menu.nama} sedang habis.',
          isError: true);
      return;
    }
    setState(() {
      final current = _cart[menu.id] ?? 0;
      if (current < menu.stok) _cart[menu.id] = current + 1;
    });
    showAppSnackBar(context, '${menu.nama} masuk ke keranjang');
  }

  void _changeQty(int menuId, int delta, {StateSetter? setSheet}) {
    MenuModel? menu;
    for (final item in _menus) {
      if (item.id == menuId) {
        menu = item;
        break;
      }
    }
    final next = (_cart[menuId] ?? 0) + delta;
    final max = menu?.stok ?? 0;

    void update() {
      if (next <= 0) {
        _cart.remove(menuId);
      } else if (next <= max) {
        _cart[menuId] = next;
      }
    }

    setState(update);
    setSheet?.call(() {});
  }

  void _showDetail(MenuModel menu) {
    final hasPhoto = menu.foto != null && menu.foto!.isNotEmpty;
    final deskripsi = (menu.deskripsi ?? '').trim();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.78,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(kPad, 10, 8, 0),
              child: Row(
                children: [
                  const SizedBox(width: 32),
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close, size: 18, color: kMuted),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(kPad, 8, kPad, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: hasPhoto
                          ? Image.network(
                              ApiService.imageUrl(menu.foto),
                              height: 210,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _detailPlaceholder(height: 210),
                            )
                          : _detailPlaceholder(height: 210),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      menu.nama,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: kDeep,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _infoPill(
                          Icons.inventory_2_outlined,
                          menu.stok > 0 ? 'Stok ${menu.stok}' : 'Stok habis',
                        ),
                        _infoPill(
                          Icons.restaurant_outlined,
                          'Dine In / Pickup',
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Deskripsi',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: kMuted,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      deskripsi.isEmpty
                          ? 'Bakso Cahbumen dibuat dari daging sapi pilihan '
                              'dengan kuah kaldu yang dimasak segar setiap hari. '
                              'Paling nikmat disantap hangat bersama sambal dan '
                              'perasan jeruk nipis.'
                          : deskripsi,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: kDeep,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      menu.stok > 0
                          ? 'Pilih Dine In atau Pickup saat checkout.'
                          : 'Menu ini sedang tidak tersedia. Coba menu lain ya.',
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: kMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 14),
              decoration: const BoxDecoration(
                color: kSurface,
                border: Border(top: BorderSide(color: kBorder)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Harga',
                          style: TextStyle(fontSize: 10, color: kMuted),
                        ),
                        Text(
                          formatRupiah(menu.harga),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: kPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: PrimaryButton(
                        text: menu.stok > 0
                            ? 'Tambah ke Keranjang'
                            : 'Stok Habis',
                        icon: Icons.add_shopping_cart,
                        onPressed: menu.stok > 0
                            ? () {
                                _addToCart(menu);
                                Navigator.of(sheetContext).pop();
                              }
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: kPrimary.withAlpha(16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: kPrimary),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: kPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailPlaceholder({double height = 160}) {
    return Container(
      height: height,
      color: const Color(0xFFEFF2EA),
      child: const Icon(Icons.restaurant_menu, size: 46, color: kPrimary),
    );
  }

  void _openCart() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: StatefulBuilder(
          builder: (context, setSheet) {
            final cartMenus =
                _menus.where((m) => _cart.containsKey(m.id)).toList();

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.85,
              ),
              decoration: const BoxDecoration(
                color: kSurface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, kPad),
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
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Text(
                            'Keranjang',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: kDeep,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setState(() => _cart.clear());
                              setSheet(() {});
                            },
                            child: const Text(
                              'Hapus',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 1),
                      if (cartMenus.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'Keranjang masih kosong.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: kMuted),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: cartMenus.length,
                            itemBuilder: (context, index) {
                              final menu = cartMenus[index];
                              final qty = _cart[menu.id] ?? 0;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  menu.nama,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Text(
                                  formatRupiah(menu.harga),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: kMuted,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _QtyButton(
                                      icon: Icons.remove,
                                      onTap: () => _changeQty(menu.id, -1,
                                          setSheet: setSheet),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8),
                                      child: Text(
                                        '$qty',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    _QtyButton(
                                      icon: Icons.add,
                                      onTap: () => _changeQty(menu.id, 1,
                                          setSheet: setSheet),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 12),
                      const Text(
                        'Tipe Pesanan',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: kMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'dine_in',
                            label: Text('Dine In'),
                            icon: Icon(Icons.restaurant, size: 16),
                          ),
                          ButtonSegment(
                            value: 'pickup',
                            label: Text('Pickup'),
                            icon: Icon(Icons.shopping_bag_outlined, size: 16),
                          ),
                        ],
                        selected: {_tipePesanan},
                        showSelectedIcon: false,
                        expandedInsets: EdgeInsets.zero,
                        style: SegmentedButton.styleFrom(
                          selectedBackgroundColor: kPrimary,
                          selectedForegroundColor: Colors.white,
                          foregroundColor: kDeep,
                          side: const BorderSide(color: kBorder),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onSelectionChanged: (values) {
                          setState(() => _tipePesanan = values.first);
                          setSheet(() {});
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _noteController,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'Catatan (opsional)',
                          labelStyle:
                              const TextStyle(fontSize: 12, color: kMuted),
                          prefixIcon:
                              const Icon(Icons.note_alt_outlined, size: 20),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: kBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: kBorder),
                          ),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            'Total ($_totalQty item)',
                            style: const TextStyle(fontSize: 12, color: kMuted),
                          ),
                          const Spacer(),
                          Text(
                            formatRupiah(_totalPrice),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: kPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      PrimaryButton(
                        text: 'Bayar Sekarang',
                        icon: Icons.payments_outlined,
                        isLoading: _submitting,
                        onPressed: _cart.isEmpty
                            ? null
                            : () => _submitOrder(setSheet, bayarSekarang: true),
                      ),
                      TextButton(
                        onPressed: _cart.isEmpty || _submitting
                            ? null
                            : () =>
                                _submitOrder(setSheet, bayarSekarang: false),
                        child: const Text(
                          'Pesan dulu, bayar nanti',
                          style: TextStyle(fontSize: 12, color: kMuted),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _submitOrder(
    StateSetter setSheet, {
    required bool bayarSekarang,
  }) async {
    var popped = false;
    final total = _totalPrice;
    final totalQty = _totalQty;
    setSheet(() => _submitting = true);
    try {
      final note = _noteController.text.trim();
      final order = await ApiService.createOrder(
        items: _cart.entries
            .map((e) => {'menu_id': e.key, 'jumlah': e.value})
            .toList(),
        catatan: note.isEmpty ? null : note,
        tipePesanan: _tipePesanan,
      );
      if (!mounted) return;

      if (!bayarSekarang) {
        Navigator.of(context).pop();
        popped = true;
        _selesaikanPesanan();
        showAppSnackBar(
          context,
          'Pesanan berhasil dibuat ($totalQty item).',
        );
        return;
      }

      setSheet(() => _submitting = false);
      final hasil = await _bayarSekarang(order, total);
      if (!mounted || hasil == null) return;

      final kode = order['kodePesanan']?.toString() ?? '';
      if (hasil == 'success') {
        Navigator.of(context).pop();
        popped = true;
        _selesaikanPesanan();
        showAppSnackBar(
          context,
          'Pembayaran berhasil. Pesanan '
          '${kode.isEmpty ? 'kamu' : kode} sudah dibayar.',
        );
      } else if (hasil == 'pending') {
        Navigator.of(context).pop();
        popped = true;
        _selesaikanPesanan();
        await _showPaymentResult(
          icon: Icons.schedule,
          color: kGold,
          title: 'Menunggu Pembayaran',
          message: 'Pesanan ${kode.isEmpty ? 'kamu' : kode} sudah dibuat. '
              'Selesaikan pembayaran sesuai instruksi Midtrans.',
        );
      } else {
        setSheet(() => _submitting = false);
        await _showPaymentResult(
          icon: Icons.error_outline,
          color: const Color(0xFFB3261E),
          title: 'Pembayaran Gagal',
          message: 'Pesanan ${kode.isEmpty ? 'kamu' : kode} tetap tersimpan, '
              'tetapi pembayaran belum berhasil. Silakan coba lagi.',
        );
      }
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } finally {
      if (!popped && mounted) setSheet(() => _submitting = false);
    }
  }

  void _selesaikanPesanan() {
    setState(() {
      _cart.clear();
      _noteController.clear();
      _tab = 1;
    });
    _orderRefresh.value++;
  }

  Future<String?> _bayarSekarang(
    Map<String, dynamic> order,
    double total,
  ) async {
    final kode = order['kodePesanan']?.toString() ?? '';
    if (kode.isEmpty) {
      if (mounted) {
        showAppSnackBar(context, 'Kode pesanan tidak ditemukan.',
            isError: true);
      }
      return null;
    }

    final String snapToken;
    try {
      snapToken = await ApiService.createSnapToken(
        orderId: kode,
        total: total,
      );
    } on ApiException catch (e) {
      if (mounted) {
        await _showPaymentResult(
          icon: Icons.error_outline,
          color: const Color(0xFFB3261E),
          title: 'Gagal Membuat Pembayaran',
          message: 'Pesanan sudah dibuat, tetapi pembayaran belum bisa '
              'dimulai.\n\n${e.message}',
        );
      }
      return null;
    }

    if (!mounted) return null;
    final hasil = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => MidtransWebViewScreen(snapToken: snapToken),
      ),
    );
    return hasil ?? 'failed';
  }

  Future<void> _showPaymentResult({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withAlpha(22),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: color),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: kDeep,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: kMuted,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await ApiService.logout();
    if (mounted) widget.onLogout();
  }

  // ---------------------------------------------------------------- HEADER

  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _query = value),
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        hintText: 'What do you want to eat today?',
        hintStyle: const TextStyle(fontSize: 12, color: kMuted),
        prefixIcon: const Icon(Icons.search, color: kMuted),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 18),
                color: kMuted,
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
              ),
        filled: true,
        fillColor: kSurface,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: kPrimary, width: 1.4),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String label) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: kPrimary, size: 22),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: kDeep,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBorder),
        boxShadow: kSoftShadow,
      ),
      child: Row(
        children: [
          _buildFeatureItem(Icons.restaurant, 'Dine In'),
          Container(width: 1, height: 34, color: kBorder),
          _buildFeatureItem(Icons.shopping_bag_outlined, 'Pickup'),
        ],
      ),
    );
  }

  Widget _buildPromoBanner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 172,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/bakso_hero.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              semanticLabel:
                  'A bowl of bakso with meatballs, noodles, and broth',
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xF00E3B2A), Color(0x140E3B2A)],
                  stops: [0.0, 0.85],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Beef meatballs,\nwarm broth.',
                    style: TextStyle(
                      fontSize: 21,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Served with sambal and lime.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withAlpha(220),
                    ),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _menus.isEmpty ? null : _scrollToMenu,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: kDeep,
                      disabledBackgroundColor: Colors.white.withAlpha(150),
                      disabledForegroundColor: kDeep.withAlpha(150),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      minimumSize: const Size(0, 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.arrow_downward, size: 16),
                    label: const Text('See menu'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final topPadding = MediaQuery.of(context).padding.top;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(kPad, topPadding + 14, kPad, 66),
          decoration: const BoxDecoration(
            color: kDeep,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _buildSearchBar()),
                  const SizedBox(width: 10),
                  Material(
                    color: Colors.white.withAlpha(26),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Profile',
                      icon:
                          const Icon(Icons.person_outline, color: Colors.white),
                      onPressed: () => setState(() => _tab = 3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Bakso Cahbumen',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Order your favorite meatballs now',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withAlpha(220),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: kPad,
          right: kPad,
          bottom: -32,
          child: _buildFeatureCard(),
        ),
      ],
    );
  }

  // ------------------------------------------------------------- MENU LIST

  Widget _buildGridCard(MenuModel menu) {
    final hasPhoto = menu.foto != null && menu.foto!.isNotEmpty;
    final soldOut = menu.stok <= 0;

    return Semantics(
      button: true,
      label: 'View ${menu.nama}',
      child: Container(
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(kRadius),
          border: Border.all(color: kBorder),
          boxShadow: kSoftShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(kRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _showDetail(menu),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1.35,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasPhoto)
                        Image.network(
                          ApiService.imageUrl(menu.foto),
                          fit: BoxFit.cover,
                          semanticLabel: menu.nama,
                          errorBuilder: (_, __, ___) => _detailPlaceholder(),
                        )
                      else
                        _detailPlaceholder(),
                      if (soldOut)
                        Container(
                          color: Colors.black.withAlpha(90),
                          alignment: Alignment.center,
                          child: const Text(
                            'Sold out',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(11, 8, 6, 8),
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
                            color: kDeep,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          soldOut
                              ? 'Currently unavailable'
                              : '${menu.stok} in stock',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 9, color: kMuted),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                formatRupiah(menu.harga),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: kPrimary,
                                ),
                              ),
                            ),
                            Semantics(
                              button: true,
                              label: 'Add ${menu.nama} to cart',
                              child: InkWell(
                                onTap: () => _addToCart(menu),
                                customBorder: const CircleBorder(),
                                child: const SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Icon(
                                    Icons.add_circle,
                                    color: kPrimary,
                                    size: 26,
                                  ),
                                ),
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildHomeTab() {
    final menus = _filteredMenus;

    return RefreshIndicator(
      color: kPrimary,
      onRefresh: () => _loadMenus(showLoading: false),
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          SliverToBoxAdapter(child: _buildHeader()),
          const SliverToBoxAdapter(child: SizedBox(height: 50)),
          if (!_loading && _error == null && _menus.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 20),
                child: _buildPromoBanner(),
              ),
            ),
          if (_loading)
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 260,
                child: LoadingView(message: 'Loading menu...'),
              ),
            ),
          if (!_loading && _error != null)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 260,
                child: ErrorView(
                  message: _error!,
                  onRetry: () => _loadMenus(),
                ),
              ),
            ),
          if (!_loading && _error == null && _menus.isEmpty)
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 260,
                child: EmptyView(
                  icon: Icons.restaurant_menu,
                  title: 'No menu available yet',
                  subtitle: 'New items will show up here once they are added.',
                ),
              ),
            ),
          if (!_loading && _error == null && _menus.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(kPad, 4, kPad, 12),
                child: SectionHeading(
                  key: _menuSectionKey,
                  title: 'Popular Picks',
                  subtitle: 'A few favorites worth trying',
                  action: TextButton(
                    onPressed: () => setState(() => _showAll = !_showAll),
                    child: Text(
                      _showAll ? 'Show less' : 'See all',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: kPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (menus.isEmpty)
              const SliverToBoxAdapter(
                child: SizedBox(
                  height: 220,
                  child: EmptyView(
                    icon: Icons.search_off,
                    title: 'No results found',
                    subtitle: 'Try a different keyword.',
                  ),
                ),
              )
            else if (_showAll)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 110),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.74,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildGridCard(menus[index]),
                    childCount: menus.length,
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 196,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: kPad),
                    itemCount: menus.length,
                    itemBuilder: (context, index) {
                      final menu = menus[index];
                      return FoodMenuCard(
                        menu: menu,
                        isFavorite: _favorites.contains(menu.id),
                        onFavoriteToggle: () => setState(() {
                          if (_favorites.contains(menu.id)) {
                            _favorites.remove(menu.id);
                          } else {
                            _favorites.add(menu.id);
                          }
                        }),
                        onTap: () => _showDetail(menu),
                      );
                    },
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- PROFIL

  Widget _buildProfileTab() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              kPad,
              MediaQuery.of(context).padding.top + 24,
              kPad,
              36,
            ),
            decoration: const BoxDecoration(
              color: kDeep,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white.withAlpha(30),
                  child:
                      const Icon(Icons.person, size: 34, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.user.nama,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.user.email,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withAlpha(220),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(kPad),
            child: Container(
              decoration: BoxDecoration(
                color: kSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kBorder),
                boxShadow: kSoftShadow,
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline, color: kPrimary),
                    title: const Text(
                      'My Account',
                      style: TextStyle(fontSize: 13),
                    ),
                    trailing: Text(
                      widget.user.role,
                      style: const TextStyle(fontSize: 10, color: kMuted),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined,
                        color: kPrimary),
                    title: const Text(
                      'My Orders',
                      style: TextStyle(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => setState(() => _tab = 1),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.history, color: kPrimary),
                    title: const Text(
                      'Order History',
                      style: TextStyle(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => setState(() => _tab = 2),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Color(0xFFB3261E)),
                    title: const Text(
                      'Log out',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFFB3261E),
                      ),
                    ),
                    onTap: _logout,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          _buildHomeTab(),
          MyOrdersScreen(refreshTick: _orderRefresh),
          MyOrdersScreen(refreshTick: _orderRefresh, onlyHistory: true),
          _buildProfileTab(),
        ],
      ),
      floatingActionButton: _cart.isEmpty || _tab != 0
          ? null
          : FloatingActionButton.extended(
              onPressed: _openCart,
              backgroundColor: kPrimary,
              foregroundColor: Colors.white,
              elevation: 4,
              icon: const Icon(Icons.shopping_cart_outlined),
              label: Text(
                'Cart ($_totalQty)',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (index) => setState(() => _tab = index),
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: kPrimary.withAlpha(20),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: kPrimary),
      ),
    );
  }
}
