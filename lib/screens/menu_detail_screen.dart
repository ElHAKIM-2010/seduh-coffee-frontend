import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/menu.dart';
import '../providers/cart_provider.dart';
import '../utils/money_formatter.dart';
import '../widgets/primary_button.dart';
import '../widgets/quantity_stepper.dart';
import 'admin/admin_menu_form_screen.dart';

class MenuDetailScreen extends StatelessWidget {
  final MenuItem menu;
  final bool isAdmin;

  const MenuDetailScreen({super.key, required this.menu, this.isAdmin = false});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider?>();
    final quantity = cart?.quantityOf(menu.id) ?? 0;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppColors.darkBrown,
            foregroundColor: AppColors.paper,
            title: const Text('Detail menu'),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  _DetailImage(menu: menu),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.darkBrown.withValues(alpha: 0.42),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              menu.category.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.caramel,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                          _AvailabilityBadge(isAvailable: menu.isAvailable),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        menu.name,
                        style: const TextStyle(
                          color: AppColors.darkBrown,
                          fontSize: 30,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        formatRupiah(menu.price),
                        style: const TextStyle(
                          color: AppColors.coffee,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 26),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.paper,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Tentang menu',
                              style: TextStyle(
                                color: AppColors.darkBrown,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              menu.description ??
                                  'Deskripsi menu belum ditambahkan.',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 14,
                                height: 1.65,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: menu.isAvailable
                              ? AppColors.success.withValues(alpha: 0.08)
                              : AppColors.danger.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: menu.isAvailable
                                ? AppColors.success.withValues(alpha: 0.2)
                                : AppColors.danger.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              menu.isAvailable
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.block_rounded,
                              color: menu.isAvailable
                                  ? AppColors.success
                                  : AppColors.danger,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                menu.isAvailable
                                    ? 'Menu ini tersedia untuk dipesan.'
                                    : 'Menu ini sedang habis.',
                                style: TextStyle(
                                  color: menu.isAvailable
                                      ? AppColors.success
                                      : AppColors.danger,
                                  fontSize: 13,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isAdmin && cart != null && menu.isAvailable) ...[
                        const SizedBox(height: 24),
                        if (quantity == 0)
                          PrimaryButton(
                            label: 'Tambah ke keranjang',
                            icon: Icons.add_shopping_cart_rounded,
                            onPressed: () => cart.add(menu),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$quantity sudah di keranjang',
                                  style: const TextStyle(
                                    color: AppColors.coffee,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              QuantityStepper(
                                quantity: quantity,
                                onDecrement: () => cart.decrement(menu.id),
                                onIncrement: () => cart.increment(menu.id),
                              ),
                            ],
                          ),
                      ],
                      if (isAdmin) ...[
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: () => _editMenu(context),
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          label: const Text('Edit menu'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editMenu(BuildContext context) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            AdminMenuFormScreen(menu: menu, categories: [menu.category]),
      ),
    );

    if (changed == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }
}

class _AvailabilityBadge extends StatelessWidget {
  final bool isAvailable;

  const _AvailabilityBadge({required this.isAvailable});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isAvailable
            ? AppColors.success.withValues(alpha: 0.1)
            : AppColors.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isAvailable ? 'Tersedia' : 'Habis',
        style: TextStyle(
          color: isAvailable ? AppColors.success : AppColors.danger,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _DetailImage extends StatelessWidget {
  final MenuItem menu;

  const _DetailImage({required this.menu});

  @override
  Widget build(BuildContext context) {
    if (menu.imageUrl != null) {
      return Image.network(
        menu.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : _placeholder(),
      );
    }

    return _placeholder();
  }

  Widget _placeholder() {
    final category = menu.category.toLowerCase();
    final isCoffee = category.contains('coffee') || category.contains('kopi');

    if (isCoffee) {
      return Image.asset(
        'assets/images/coffee_beans.png',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      );
    }

    return ColoredBox(
      color: const Color(0xFFDFE7D5),
      child: Center(
        child: Container(
          width: 108,
          height: 108,
          decoration: BoxDecoration(
            color: AppColors.paper.withValues(alpha: 0.42),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.eco_outlined,
            color: AppColors.coffee.withValues(alpha: 0.72),
            size: 48,
          ),
        ),
      ),
    );
  }
}
