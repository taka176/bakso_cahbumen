// file: lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/menu_model.dart';
import '../services/api_service.dart';
import '../widgets/app_widgets.dart';
import '../widgets/menu_card.dart';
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
      showAppSnackBar(context, '${menu.nama} is out of stock.', isError: true);
      return;
    }
    setState(() {
      final current = _cart[menu.id] ?? 0;
      if (current < menu.stok) _cart[menu.id] = current + 1;
    });
    showAppSnackBar(context, '${menu.nama} added to cart');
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
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(kPad),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: hasPhoto
                  ? Image.network(
                      ApiService.imageUrl(menu.foto),
                      height: 160,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _detailPlaceholder(),
                    )
                  : _detailPlaceholder(),
            ),
            const SizedBox(height: 14),
            Text(
              menu.nama,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              menu.deskripsi ?? 'A Cahbumen house favorite.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  formatRupiah(menu.harga),
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: kPrimary,
                  ),
                ),
                const Spacer(),
                Text(
                  'Stock: ${menu.stok}',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              text: menu.stok > 0 ? 'Add to Cart' : 'Out of Stock',
              icon: Icons.add_shopping_cart,
              onPressed: menu.stok > 0
                  ? () {
                      _addToCart(menu);
                      Navigator.of(sheetContext).pop();
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailPlaceholder() {
    return Container(
      height: 160,
      color: const Color(0xFFFFE0B2),
      child: const Icon(Icons.restaurant_menu, size: 46, color: kPrimary),
    );
  }

  

  void _openCart() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: StatefulBuilder(
          builder: (sheetContext, setSheet) {
            final cartMenus =
                _menus.where((m) => _cart.containsKey(m.id)).toList();

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.82,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, kPad * 1.5),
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
                      Text(
                        'Cart',
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setState(() => _cart.clear());
                          setSheet(() {});
                        },
                        child: Text(
                          'Clear',
                          style: GoogleFonts.poppins(color: kPrimary),
                        ),
                      ),
                    ],
                  ),
                  const Divider(),
                  if (cartMenus.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'Your cart is empty.',
                        textAlign: TextAlign.center,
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
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(formatRupiah(menu.harga)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _QtyButton(
                                  icon: Icons.remove,
                                  onTap: () => _changeQty(menu.id, -1,
                                      setSheet: setSheet),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    '$qty',
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                _QtyButton(
                                  icon: Icons.add,
                                  onTap: () =>
                                      _changeQty(menu.id, 1, setSheet: setSheet),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _noteController,
                    style: GoogleFonts.poppins(fontSize: 13),
                    decoration: InputDecoration(
                      labelText: 'Note (optional)',
                      labelStyle: GoogleFonts.poppins(fontSize: 12),
                      prefixIcon: const Icon(Icons.note_alt_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        'Total ($_totalQty items)',
                        style: GoogleFonts.poppins(fontSize: 12),
                      ),
                      const Spacer(),
                      Text(
                        formatRupiah(_totalPrice),
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: kPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    text: 'Place Order',
                    icon: Icons.check_circle_outline,
                    isLoading: _submitting,
                    onPressed: _cart.isEmpty
                        ? null
                        : () => _submitOrder(setSheet),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _submitOrder(StateSetter setSheet) async {
    var popped = false;
    setSheet(() => _submitting = true);
    try {
      final note = _noteController.text.trim();
      await ApiService.createOrder(
        items: _cart.entries
            .map((e) => {'menu_id': e.key, 'jumlah': e.value})
            .toList(),
        catatan: note.isEmpty ? null : note,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      popped = true;
      setState(() {
        _cart.clear();
        _noteController.clear();
        _tab = 1;
      });
      _orderRefresh.value++;
      showAppSnackBar(context, 'Order placed successfully. Thank you!');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } finally {
      if (!popped) setSheet(() => _submitting = false);
    }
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
      style: GoogleFonts.poppins(fontSize: 13),
      decoration: InputDecoration(
        hintText: 'What do you want to eat today?',
        hintStyle: GoogleFonts.poppins(
          fontSize: 12,
          color: Colors.grey.shade500,
        ),
        prefixIcon: const Icon(Icons.search, color: kPrimary),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 18),
                color: Colors.grey.shade600,
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: kPrimary, size: 23),
        const SizedBox(height: 6),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1E3D4)),
        boxShadow: [
          BoxShadow(
            color: kDeep.withAlpha(20),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildFeatureItem(Icons.soup_kitchen, 'Dine In'),
          Container(width: 1, height: 34, color: const Color(0xFFF1E3D4)),
          _buildFeatureItem(Icons.shopping_bag_outlined, 'Pickup'),
          Container(width: 1, height: 34, color: const Color(0xFFF1E3D4)),
          _buildFeatureItem(Icons.two_wheeler, 'Delivery'),
        ],
      ),
    );
  }

  Widget _buildPromoBanner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Material(
        color: kDeep,
        child: SizedBox(
          height: 188,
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
                    colors: [Color(0xF23A1704), Color(0x143A1704)],
                    stops: [0.0, 0.78],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Beef meatballs,\nwarm broth.',
                      style: GoogleFonts.poppins(
                        fontSize: 21,
                        height: 1.22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Served with sambal and lime.',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.white.withAlpha(226),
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
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: GoogleFonts.poppins(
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
          padding: EdgeInsets.fromLTRB(kPad, topPadding + 16, kPad, 68),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [kAccent, kPrimary],
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _buildSearchBar()),
                  const SizedBox(width: 10),
                  CircleAvatar(
                    backgroundColor: Colors.white.withAlpha(64),
                    child: IconButton(
                      tooltip: 'Profile',
                      icon: const Icon(Icons.person, color: Colors.white),
                      onPressed: () => setState(() => _tab = 3),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Text(
                'Bakso Cahbumen',
                style: GoogleFonts.poppins(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Order your favorite meatballs now',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.white.withAlpha(230),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: kPad,
          right: kPad,
          bottom: -34,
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1E3D4)),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _showDetail(menu),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1.4,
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
                          color: Colors.black.withAlpha(96),
                          alignment: Alignment.center,
                          child: Text(
                            'Sold out',
                            style: GoogleFonts.poppins(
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
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Bakso Cahbumen',
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                formatRupiah(menu.harga),
                                style: GoogleFonts.poppins(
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
          const SliverToBoxAdapter(child: SizedBox(height: 52)),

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
                      style: GoogleFonts.poppins(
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
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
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
              40,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [kAccent, kPrimary]),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(28),
                bottomRight: Radius.circular(28),
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white.withAlpha(64),
                  child: const Icon(Icons.person, size: 36, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.user.nama,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.user.email,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Colors.white.withAlpha(230),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(kPad),
            child: Card(
              elevation: 3,
              shadowColor: Colors.black.withAlpha(16),
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline, color: kPrimary),
                    title: Text(
                      'My Account',
                      style: GoogleFonts.poppins(fontSize: 13),
                    ),
                    trailing: Text(
                      widget.user.role,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading:
                        const Icon(Icons.receipt_long_outlined, color: kPrimary),
                    title: Text(
                      'My Orders',
                      style: GoogleFonts.poppins(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => setState(() => _tab = 1),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.history, color: kPrimary),
                    title: Text(
                      'Order History',
                      style: GoogleFonts.poppins(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                    onTap: () => setState(() => _tab = 2),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title: Text(
                      'Log out',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.red,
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
              backgroundColor: kDeep,
              foregroundColor: Colors.white,
              elevation: 6,
              icon: const Icon(Icons.shopping_cart_outlined),
              label: Text(
                'Cart ($_totalQty)',
                style: GoogleFonts.poppins(fontSize: 12),
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _tab,
        onTap: (index) => setState(() => _tab = index),
        selectedItemColor: kPrimary,
        unselectedItemColor: Colors.grey.shade500,
        showUnselectedLabels: true,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        selectedLabelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        unselectedLabelStyle: GoogleFonts.poppins(),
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
          color: kPrimary.withAlpha(26),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: kPrimary),
      ),
    );
  }
}
