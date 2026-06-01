import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/storage_service.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/empty_state.dart';
import '../widgets/wine_card.dart';
import '../widgets/wine_image.dart';
import '../widgets/section_header.dart';
import 'wine_detail_screen.dart';
import 'wine_discovery_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  WineType? _selectedType;
  String _search = '';
  List<Wine> _catalog = [];
  Set<String> _cellarIds = {};
  bool _loading = true;
  bool _cellarToggling = false;
  StreamSubscription<List<Wine>>? _catalogSub;
  StreamSubscription<List<Wine>>? _cellarSub;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _catalogSub = _storage.catalogStream().listen(
      (catalog) {
        if (mounted) setState(() { _catalog = catalog; _loading = false; });
      },
      onError: (_) {
        if (mounted) setState(() => _loading = false);
      },
    );
    _cellarSub = _storage.cellarStream().listen(
      (cellar) {
        if (mounted) setState(() => _cellarIds = cellar.map((w) => w.id).toSet());
      },
    );
  }

  @override
  void dispose() {
    _catalogSub?.cancel();
    _cellarSub?.cancel();
    _searchDebounce?.cancel();
    super.dispose();
  }

  List<Wine> get _filtered {
    return _catalog.where((w) {
      final matchesType = _selectedType == null || w.type == _selectedType;
      final q = _search.toLowerCase();
      final matchesSearch = q.isEmpty ||
          w.name.toLowerCase().contains(q) ||
          w.winery.toLowerCase().contains(q) ||
          w.region.toLowerCase().contains(q);
      return matchesType && matchesSearch;
    }).toList();
  }

  Future<void> _toggleCellar(Wine wine) async {
    if (_cellarToggling) return;
    _cellarToggling = true;
    try {
      if (_cellarIds.contains(wine.id)) {
        await _storage.removeFromCellar(wine.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('"${wine.name}" eliminado de bodega'),
            backgroundColor: AppTheme.textMedium,
            action: SnackBarAction(
              label: 'Deshacer',
              textColor: AppTheme.goldLight,
              onPressed: () => _storage.addToCellar(wine),
            ),
          ));
        }
      } else {
        await _storage.addToCellar(wine);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('"${wine.name}" añadido a bodega'),
            backgroundColor: AppTheme.burgundy,
            action: SnackBarAction(
              label: 'Deshacer',
              textColor: AppTheme.goldLight,
              onPressed: () => _storage.removeFromCellar(wine.id),
            ),
          ));
        }
      }
    } finally {
      _cellarToggling = false;
    }
  }

  Future<void> _deleteFromCatalog(Wine wine) async {
    await _storage.deleteWineFromCatalog(wine.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('"${wine.name}" eliminado del catálogo'),
      backgroundColor: AppTheme.textMedium,
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: 'Deshacer',
        textColor: AppTheme.goldLight,
        onPressed: () => _storage.addWineToCatalog(wine),
      ),
    ));
  }

  Future<void> _openAddWine() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WineDiscoveryScreen()),
    );
    // stream updates _catalog automatically
  }

  void _openDetail(Wine wine) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WineDetailScreen(wine: wine)),
    );
    // stream updates _catalog and _cellarIds automatically
  }

  @override
  Widget build(BuildContext context) {
    final featured =
        _catalog.where((w) => w.rating >= 4.5).take(3).toList();

    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: FloatingActionButton.extended(
          onPressed: _openAddWine,
          icon: const Icon(Icons.explore_outlined),
          label: Text('Descubrir vinos', style: GoogleFonts.jost(fontWeight: FontWeight.w600, letterSpacing: 0.4)),
          backgroundColor: AppTheme.burgundy,
          foregroundColor: Colors.white,
          elevation: 6,
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.burgundy))
          : RefreshIndicator(
              color: AppTheme.burgundy,
              onRefresh: () => _storage.forceRefreshCatalog().catchError((_) {}),
              child: CustomScrollView(
                slivers: [
                  _buildAppBar(),
                  SliverToBoxAdapter(child: _buildSearchBar()),
                  const SliverToBoxAdapter(child: AdBanner()),
                  SliverToBoxAdapter(child: _buildTypeFilter()),
                  if (_search.isEmpty && _selectedType == null) ...[
                    if (featured.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: SectionHeader(
                          title: 'Destacados',
                          subtitle: 'Los mejor valorados',
                        ),
                      ),
                      SliverToBoxAdapter(
                          child: _buildFeaturedCarousel(featured)),
                    ],
                    SliverToBoxAdapter(
                      child: SectionHeader(
                        title: 'Mi catálogo',
                        subtitle: '${_catalog.length} vinos',
                      ),
                    ),
                  ] else
                    SliverToBoxAdapter(
                      child: SectionHeader(
                        title: 'Resultados',
                        subtitle: '${_filtered.length} vinos encontrados',
                      ),
                    ),
                  if (_filtered.isEmpty)
                    SliverToBoxAdapter(child: _buildEmpty())
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) {
                          final wine = _filtered[i];
                          return Dismissible(
                            key: Key(wine.id),
                            direction: DismissDirection.startToEnd,
                            background: Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(left: 20),
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.red[700],
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.delete_outline,
                                  color: Colors.white, size: 28),
                            ),
                            onDismissed: (_) => _deleteFromCatalog(wine),
                            child: WineCard(
                              wine: wine.copyWith(
                                  isInCellar: _cellarIds.contains(wine.id)),
                              onTap: () => _openDetail(wine),
                              onCellarToggle: () => _toggleCellar(wine),
                            ),
                          );
                        },
                        childCount: _filtered.length,
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            ),
    );
  }

  Widget _buildEmpty() {
    final hasFilter = _search.isNotEmpty || _selectedType != null;
    return AppEmptyState(
      emoji: hasFilter ? '🔍' : '🍾',
      title: hasFilter ? 'Sin resultados' : 'Tu colección está vacía',
      subtitle: hasFilter
          ? 'Prueba con otros términos o filtros'
          : 'Descubre vinos y añádelos a tu catálogo personal',
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 170,
      pinned: true,
      backgroundColor: AppTheme.burgundyDark,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.burgundyDark, Color(0xFF5A1222)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mi colección',
                    style: GoogleFonts.jost(
                      color: Colors.white38,
                      fontSize: 12,
                      letterSpacing: 2.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'VinoApp',
                    style: GoogleFonts.playfairDisplay(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 1.5,
                        color: AppTheme.gold,
                        margin: const EdgeInsets.only(right: 8),
                      ),
                      Text(
                        'Tu sommelier personal',
                        style: GoogleFonts.cormorantGaramond(
                          color: AppTheme.goldLight,
                          fontSize: 15,
                          fontStyle: FontStyle.italic,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        titlePadding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: TextField(
        onChanged: (v) {
          _searchDebounce?.cancel();
          _searchDebounce = Timer(const Duration(milliseconds: 300),
              () { if (mounted) setState(() => _search = v); });
        },
        style: GoogleFonts.jost(fontSize: 14, color: AppTheme.textDark),
        decoration: InputDecoration(
          hintText: 'Buscar vinos, bodegas, regiones...',
          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.gold, size: 20),
          suffixIcon: _search.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppTheme.textLight, size: 18),
                  onPressed: () => setState(() => _search = ''),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildTypeFilter() {
    final types = [null, ...WineType.values];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: types.map((type) {
          final isSelected = _selectedType == type;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(
                type == null ? 'Todos' : '${type.emoji} ${type.label}',
                style: TextStyle(
                  fontSize: 13,
                  color: isSelected ? Colors.white : AppTheme.textDark,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedType = type),
              backgroundColor: AppTheme.creamDark,
              selectedColor: AppTheme.burgundy,
              checkmarkColor: Colors.white,
              side: BorderSide.none,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFeaturedCarousel(List<Wine> wines) {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
        itemCount: wines.length,
        itemBuilder: (ctx, i) {
          final wine = wines[i];
          return GestureDetector(
            onTap: () => _openDetail(wine),
            child: Container(
              width: 260,
              margin: const EdgeInsets.only(right: 14),
              decoration: BoxDecoration(
                color: AppTheme.burgundyDark,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.ink.withValues(alpha: 0.18),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Wine image background
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      width: 110,
                      child: Opacity(
                        opacity: 0.45,
                        child: WineImage(wine: wine, fit: BoxFit.cover),
                      ),
                    ),
                    // Gradient overlay
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [
                            AppTheme.burgundyDark.withValues(alpha: 0.0),
                            AppTheme.burgundyDark.withValues(alpha: 0.95),
                          ],
                          stops: const [0.0, 0.65],
                        ),
                      ),
                    ),
                    // Content
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppTheme.gold.withValues(alpha: 0.5)),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  wine.type.label.toUpperCase(),
                                  style: GoogleFonts.jost(
                                    color: AppTheme.goldLight,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Icon(Icons.star_rounded, size: 12, color: AppTheme.gold),
                              const SizedBox(width: 3),
                              Text(
                                wine.rating.toStringAsFixed(1),
                                style: GoogleFonts.jost(
                                  color: AppTheme.gold,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            wine.name,
                            style: GoogleFonts.playfairDisplay(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              height: 1.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            wine.winery,
                            style: GoogleFonts.cormorantGaramond(
                              color: Colors.white60,
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text(
                                wine.country,
                                style: GoogleFonts.jost(
                                  color: Colors.white38,
                                  fontSize: 11,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              Container(
                                width: 3,
                                height: 3,
                                margin: const EdgeInsets.symmetric(horizontal: 6),
                                decoration: const BoxDecoration(
                                  color: Colors.white24,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Text(
                                '${wine.year}',
                                style: GoogleFonts.jost(
                                  color: AppTheme.goldLight,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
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
          );
        },
      ),
    );
  }
}
