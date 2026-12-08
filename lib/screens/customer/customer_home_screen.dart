import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/menu.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_exception.dart';
import '../../services/menu_service.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/menu_card.dart';
import '../../widgets/message_state.dart';
import '../menu_detail_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  late final MenuService _menuService;
  final _searchController = TextEditingController();

  List<MenuItem> _menus = [];
  String _query = '';
  String _selectedCategory = 'Semua';
  bool _isLoading = true;
  String? _errorMessage;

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

  Future<void> _confirmLogout() async {
    final auth = context.read<AuthProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk lagi untuk melanjutkan pemesanan.',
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

    if (confirmed ?? false) {
      await auth.logout();
    }
  }

  void _resetFilter() {
    _searchController.clear();
    setState(() => _selectedCategory = 'Semua');
  }

  Future<void> _openDetail(MenuItem menu) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => MenuDetailScreen(menu: menu)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final visibleMenus = _visibleMenus;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 1000
                ? 4
                : constraints.maxWidth >= 700
                ? 3
                : 2;

            return RefreshIndicator(
              color: AppColors.coffee,
              onRefresh: _loadMenus,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _HomeHeader(auth: auth, onLogout: _confirmLogout),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: 'Cari kopi kesukaanmu',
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
                                  'Menu Kita',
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
                        child: CircularProgressIndicator(
                          color: AppColors.coffee,
                        ),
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
                        title: 'Belum ada menu nih',
                        message: 'Admin belum upload menu. Refresh aja nanti ya.',
                        actionLabel: 'Refresh',
                        onAction: _loadMenus,
                      ),
                    )
                  else if (visibleMenus.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: MessageState(
                        icon: Icons.search_off_rounded,
                        title: 'Gak ketemu',
                        message:
                            'Coba kata kunci lain atau pilih "Semua" ya.',
                        actionLabel: 'Reset filter',
                        onAction: _resetFilter,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: crossAxisCount == 2 ? 0.73 : 0.82,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => MenuCard(
                            menu: visibleMenus[index],
                            onTap: () => _openDetail(visibleMenus[index]),
                          ),
                          childCount: visibleMenus.length,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final AuthProvider auth;
  final VoidCallback onLogout;

  const _HomeHeader({required this.auth, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 11
        ? 'Selamat pagi'
        : hour < 15
        ? 'Selamat siang'
        : hour < 19
        ? 'Selamat sore'
        : 'Selamat malam';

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
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$greeting, ${auth.user?.firstName ?? 'Kamu'}.',
                        style: TextStyle(
                          color: AppColors.cream.withValues(alpha: 0.72),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Mau seduh apa\nhari ini?',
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
                        'Cus kopi apa aja di bawah.',
                        style: TextStyle(
                          color: AppColors.cream.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 79,
                  height: 105,
                  decoration: BoxDecoration(
                    color: AppColors.coffee.withValues(alpha: 0.58),
                    borderRadius: BorderRadius.circular(48),
                  ),
                  child: const Icon(
                    Icons.local_cafe_rounded,
                    color: AppColors.cream,
                    size: 39,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
