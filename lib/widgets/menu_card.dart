import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/menu.dart';
import '../utils/money_formatter.dart';
import 'pressable_scale.dart';

class MenuCard extends StatelessWidget {
  final MenuItem menu;
  final VoidCallback? onTap;

  const MenuCard({super.key, required this.menu, this.onTap});

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      enabled: onTap != null,
      child: Material(
        color: AppColors.paper,
        elevation: 2,
        shadowColor: AppColors.darkBrown.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(17),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _MenuImage(menu: menu),
                        if (!menu.isAvailable)
                          Align(
                            alignment: Alignment.topRight,
                            child: Container(
                              margin: const EdgeInsets.all(9),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.darkBrown.withValues(
                                  alpha: 0.86,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Habis',
                                style: TextStyle(
                                  color: AppColors.paper,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          menu.category.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.caramel,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          menu.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.darkBrown,
                            fontSize: 15,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.25,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                formatRupiah(menu.price),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.coffee,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (menu.isAvailable)
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: AppColors.success,
                                  shape: BoxShape.circle,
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
}

class _MenuImage extends StatelessWidget {
  final MenuItem menu;

  const _MenuImage({required this.menu});

  @override
  Widget build(BuildContext context) {
    if (menu.imageUrl == null) {
      return _MenuPlaceholder(category: menu.category);
    }

    return Image.network(
      menu.imageUrl!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _MenuPlaceholder(category: menu.category),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _MenuPlaceholder(category: menu.category);
      },
    );
  }
}

class _MenuPlaceholder extends StatelessWidget {
  final String category;

  const _MenuPlaceholder({required this.category});

  @override
  Widget build(BuildContext context) {
    final normalized = category.toLowerCase();
    if (normalized.contains('coffee') || normalized.contains('kopi')) {
      return Image.asset(
        'assets/images/coffee_beans.png',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      );
    }

    final background = normalized.contains('non')
        ? const Color(0xFFDFE7D5)
        : const Color(0xFFEFE1D3);

    return ColoredBox(
      color: background,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: AppColors.paper.withValues(alpha: 0.42),
                shape: BoxShape.circle,
              ),
            ),
            Icon(
              normalized.contains('coffee')
                  ? Icons.local_cafe_rounded
                  : Icons.eco_outlined,
              color: AppColors.coffee.withValues(alpha: 0.72),
              size: 34,
            ),
          ],
        ),
      ),
    );
  }
}
