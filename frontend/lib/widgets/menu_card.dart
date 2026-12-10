import 'package:flutter/material.dart';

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
        width: 178,
        margin: const EdgeInsets.only(right: 12),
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
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 108,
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
                            return const ColoredBox(
                              color: Color(0xFFEFF2EA),
                              child: Center(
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
                      Positioned(
                        right: 2,
                        top: 2,
                        child: Semantics(
                          button: true,
                          label: isFavorite
                              ? 'Remove ${menu.nama} from favorites'
                              : 'Save ${menu.nama} to favorites',
                          child: InkWell(
                            onTap: onFavoriteToggle,
                            customBorder: const CircleBorder(),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(235),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    isFavorite
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    size: 17,
                                    color: isFavorite
                                        ? const Color(0xFFC0392B)
                                        : kMuted,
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
                  padding: const EdgeInsets.fromLTRB(11, 10, 11, 11),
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
                      const SizedBox(height: 3),
                      Text(
                        soldOut ? 'Currently unavailable' : '${menu.stok} in stock',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 10, color: kMuted),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        formatRupiah(menu.harga),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: kPrimary,
                        ),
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
    return const ColoredBox(
      color: Color(0xFFEFF2EA),
      child: Center(
        child: Icon(Icons.restaurant_menu, size: 34, color: kPrimary),
      ),
    );
  }
}
