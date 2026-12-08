import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/menu.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_exception.dart';
import '../../services/menu_service.dart';
import '../../utils/money_formatter.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/message_state.dart';
import '../menu_detail_screen.dart';
import 'admin_menu_form_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late final MenuService _menuService;
  final _searchController = TextEditingController();

  List<MenuItem> _menus = [];
  String _query = '';
  String _selectedCategory = 'Semua';
  bool _isLoading = true;
  String? _errorMessage;
  int? _deletingMenuId;

  @override
  void initState() {
    super.initState();
    _menuService = context.read<MenuService>();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text);
    });
    _loadMenus();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMenus({bool showLoader = true}) async {
    if (showLoader) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final menus = await _menuService.fetchMenus();
      if (!mounted) return;

      setState(() {
        _menus = menus;
        _errorMessage = null;
        if (!_categories.contains(_selectedCategory)) {
          _selectedCategory = 'Semua';
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<String> get _categories => [
    'Semua',
    ...<String>{for (final menu in _menus) menu.category},
  ];

  List<MenuItem> get _visibleMenus {
    final query = _query.trim().toLowerCase();

    return _menus.where((menu) {
      final matchesCategory =
          _selectedCategory == 'Semua' || menu.category == _selectedCategory;
      final searchable =
          '${menu.name} ${menu.description ?? ''} ${menu.category}'
              .toLowerCase();
      return matchesCategory && searchable.contains(query);
    }).toList();
  }

  Future<void> _openForm(MenuItem? menu) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AdminMenuFormScreen(
          menu: menu,
          categories: _categories
              .where((category) => category != 'Semua')
              .toList(),
        ),
      ),
    );

    if (changed == true && mounted) {
      await _loadMenus(showLoader: false);
      if (mounted) {
        _showMessage(
          menu == null
              ? 'Menu berhasil ditambahkan'
              : 'Menu berhasil diperbarui',
        );
      }
    }
  }

  Future<void> _openDetail(MenuItem menu) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MenuDetailScreen(menu: menu, isAdmin: true),
      ),
    );

    if (changed == true && mounted) {
      await _loadMenus(showLoader: false);
    }
  }

  Future<void> _confirmDelete(MenuItem menu) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus menu ini?'),
        content: Text(
          '${menu.name} bakal dihapus permanen. Yakin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deletingMenuId = menu.id);
    try {
      await _menuService.deleteMenu(menu.id);
      if (!mounted) return;

      setState(() => _menus.removeWhere((item) => item.id == menu.id));
      _showMessage('${menu.name} berhasil dihapus');
    } on ApiException catch (error) {
      if (!mounted) return;
      _showMessage(error.message, isError: true);
    } finally {
      if (mounted) {
        setState(() => _deletingMenuId = null);
      }
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk lagi untuk membuka dashboard admin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.danger : AppColors.darkBrown,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleMenus = _visibleMenus;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.coffee,
          onRefresh: _loadMenus,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _AdminHeader(
                  auth: context.watch<AuthProvider>(),
                  menuCount: _menus.length,
                  availableCount: _menus
                      .where((menu) => menu.isAvailable)
                      .length,
                  onAdd: () => _openForm(null),
                  onLogout: _confirmLogout,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Cari menu...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: _searchController.clear,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 20,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final category in _categories)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(category),
                                  selected: _selectedCategory == category,
                                  onSelected: (_) {
                                    setState(
                                      () => _selectedCategory = category,
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Expanded(
                            child: Text(
                              'List Menu',
                              style: TextStyle(
                                color: AppColors.darkBrown,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          if (!_isLoading && _errorMessage == null)
                            Text(
                              '${visibleMenus.length} menu',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
              ),
              if (_isLoading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.coffee),
                  ),
                )
              else if (_errorMessage != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessageState(
                    icon: Icons.wifi_off_rounded,
                    title: 'Menu belum bisa dimuat',
                    message: _errorMessage!,
                    actionLabel: 'Coba lagi',
                    onAction: _loadMenus,
                  ),
                )
              else if (_menus.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessageState(
                    icon: Icons.coffee_maker_outlined,
                    title: 'Belum ada menu',
                    message:
                        'Tambah menu dulu biar customer bisa pesan.',
                    actionLabel: 'Tambah',
                    onAction: () => _openForm(null),
                  ),
                )
              else if (visibleMenus.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessageState(
                    icon: Icons.search_off_rounded,
                    title: 'Gak ketemu',
                    message: 'Coba kata kunci lain atau pilih "Semua".',
                    actionLabel: 'Reset',
                    onAction: () {
                      _searchController.clear();
                      setState(() => _selectedCategory = 'Semua');
                    },
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverList.separated(
                    itemCount: visibleMenus.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final menu = visibleMenus[index];
                      return _AdminMenuTile(
                        menu: menu,
                        isDeleting: _deletingMenuId == menu.id,
                        onView: () => _openDetail(menu),
                        onEdit: _deletingMenuId == null
                            ? () => _openForm(menu)
                            : null,
                        onDelete: _deletingMenuId == null
                            ? () => _confirmDelete(menu)
                            : null,
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  final AuthProvider auth;
  final int menuCount;
  final int availableCount;
  final VoidCallback onAdd;
  final VoidCallback onLogout;

  const _AdminHeader({
    required this.auth,
    required this.menuCount,
    required this.availableCount,
    required this.onAdd,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: BrandMark(iconSize: 39)),
              IconButton(
                tooltip: 'Keluar',
                onPressed: onLogout,
                icon: const Icon(Icons.logout_rounded),
                color: AppColors.coffee,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              color: AppColors.darkBrown,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${auth.user?.firstName ?? 'Admin'}.',
                  style: TextStyle(
                    color: AppColors.cream.withValues(alpha: 0.72),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Atur menu\ndi sini.',
                  style: TextStyle(
                    color: AppColors.paper,
                    fontSize: 26,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Tambah, edit, atur ketersediaan menu.',
                  style: TextStyle(
                    color: AppColors.cream.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _AdminStat(
                        label: 'Total menu',
                        value: '$menuCount',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _AdminStat(
                        label: 'Tersedia',
                        value: '$availableCount',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.cream,
                    foregroundColor: AppColors.darkBrown,
                  ),
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Tambah'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminStat extends StatelessWidget {
  final String label;
  final String value;

  const _AdminStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.coffee.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.paper,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: AppColors.cream.withValues(alpha: 0.72),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminMenuTile extends StatelessWidget {
  final MenuItem menu;
  final bool isDeleting;
  final VoidCallback? onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _AdminMenuTile({
    required this.menu,
    required this.isDeleting,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.paper,
      elevation: 2,
      shadowColor: AppColors.darkBrown.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onView,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: const BoxDecoration(
            border: Border.fromBorderSide(BorderSide(color: AppColors.line)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 82,
                height: 82,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _AdminMenuImage(menu: menu),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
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
                    const SizedBox(height: 4),
                    Text(
                      menu.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkBrown,
                        fontSize: 16,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.25,
                      ),
                    ),
                    if (menu.description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        menu.description!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: menu.isAvailable
                                ? AppColors.success.withValues(alpha: 0.1)
                                : AppColors.danger.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            menu.isAvailable ? 'Tersedia' : 'Habis',
                            style: TextStyle(
                              color: menu.isAvailable
                                  ? AppColors.success
                                  : AppColors.danger,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Column(
                children: [
                  IconButton(
                    tooltip: 'Edit ${menu.name}',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    color: AppColors.coffee,
                  ),
                  if (isDeleting)
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.danger,
                      ),
                    )
                  else
                    IconButton(
                      tooltip: 'Hapus ${menu.name}',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: AppColors.danger,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminMenuImage extends StatelessWidget {
  final MenuItem menu;

  const _AdminMenuImage({required this.menu});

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
        child: Icon(
          Icons.eco_outlined,
          color: AppColors.coffee.withValues(alpha: 0.72),
          size: 32,
        ),
      ),
    );
  }
}
