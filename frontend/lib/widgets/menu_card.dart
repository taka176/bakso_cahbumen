import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/menu_model.dart';
import '../services/api_service.dart';
import 'app_widgets.dart';

class FoodMenuCard extends StatelessWidget {
  const FoodMenuCard({
    super.key,
    required this.menu,
    required this.isFavorite,
    required this.onFavoriteToggle,
    required this.onTap,
  });

  final MenuModel menu;
  final bool isFavorite;
  final VoidCallback onFavoriteToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = menu.foto != null && menu.foto!.isNotEmpty;
    final soldOut = menu.stok <= 0;

    return Semantics(
      button: true,
      label: 'View ${menu.nama}',
      child: Container(
        width: 176,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF1E3D4)),
          boxShadow: [
            BoxShadow(
              color: kDeep.withAlpha(14),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 112,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasPhoto)
                        Image.network(
                          ApiService.imageUrl(menu.foto),
                          fit: BoxFit.cover,
                          semanticLabel: menu.nama,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              color: const Color(0xFFF6EADF),
                              child: const Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: kPrimary,
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            );
                          },
                          errorBuilder: (_, __, ___) => const _FoodPlaceholder(),
                        )
                      else
                        const _FoodPlaceholder(),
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
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Semantics(
                          button: true,
                          label: isFavorite
                              ? 'Remove ${menu.nama} from favorites'
                              : 'Save ${menu.nama} to favorites',
                          child: InkWell(
                            onTap: onFavoriteToggle,
                            customBorder: const CircleBorder(),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(240),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isFavorite
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    size: 18,
                                    color: isFavorite
                                        ? Colors.red.shade500
                                        : Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bakso Cahbumen',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 9,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        menu.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 14, color: kGold),
                          const SizedBox(width: 3),
                          Text(
                            '4.8',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            formatRupiah(menu.harga),
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: kPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FoodPlaceholder extends StatelessWidget {
  const _FoodPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF6EADF),
      child: const Center(
        child: Icon(Icons.restaurant_menu, size: 38, color: kAccent),
      ),
    );
  }
}
