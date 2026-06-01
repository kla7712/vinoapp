import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';
import '../data/auth_service.dart';
import '../data/storage_service.dart';
import '../data/wine_data.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/wine_image.dart';
import 'add_wine_screen.dart';

class WineDiscoveryScreen extends StatefulWidget {
  const WineDiscoveryScreen({super.key});

  @override
  State<WineDiscoveryScreen> createState() => _WineDiscoveryScreenState();
}

class _WineDiscoveryScreenState extends State<WineDiscoveryScreen> {
  final _storage = StorageService();
  final _auth = AuthService();
  final _searchCtrl = TextEditingController();
  StreamSubscription<List<Wine>>? _catalogSub;
  StreamSubscription<List<Wine>>? _wishlistSub;
  Set<String> _catalogIds = {};
  Set<String> _wishlistIds = {};
  Set<String> _favoriteTypeLabels = {};
  WineType? _selectedType;
  String _search = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _catalogSub = _storage.catalogStream().listen(
      (catalog) {
        if (mounted) setState(() { _catalogIds = catalog.map((w) => w.id).toSet(); _loading = false; });
      },
      onError: (_) { if (mounted) setState(() => _loading = false); },
    );
    _wishlistSub = _storage.wishlistStream().listen(
      (list) { if (mounted) setState(() => _wishlistIds = list.map((w) => w.id).toSet()); },
    );
    _auth.getCurrentUser().then((user) {
      if (mounted && user != null) {
        setState(() => _favoriteTypeLabels = user.favoriteTypes.map((t) => t.toLowerCase()).toSet());
      }
    });
  }

  @override
  void dispose() {
    _catalogSub?.cancel();
    _wishlistSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Wine> get _filtered {
    final wines = WineData.globalCatalog.where((w) {
      final matchesType = _selectedType == null || w.type == _selectedType;
      final q = _search.toLowerCase();
      final matchesSearch = q.isEmpty ||
          w.name.toLowerCase().contains(q) ||
          w.winery.toLowerCase().contains(q) ||
          w.region.toLowerCase().contains(q) ||
          w.country.toLowerCase().contains(q) ||
          w.grapes.any((g) => g.toLowerCase().contains(q));
      return matchesType && matchesSearch;
    }).toList();

    // When no active filters, put user's favorite types at the top
    if (_search.isEmpty && _selectedType == null && _favoriteTypeLabels.isNotEmpty) {
      wines.sort((a, b) {
        final aFav = _favoriteTypeLabels.contains(a.type.label.toLowerCase());
        final bFav = _favoriteTypeLabels.contains(b.type.label.toLowerCase());
        if (aFav && !bFav) return -1;
        if (!aFav && bFav) return 1;
        return 0;
      });
    }
    return wines;
  }

  Future<void> _toggleCatalog(Wine wine) async {
    try {
      if (_catalogIds.contains(wine.id)) {
        await _storage.deleteWineFromCatalog(wine.id);
      } else {
        await _storage.addWineToCatalog(wine);
        if (_wishlistIds.contains(wine.id)) await _storage.removeFromWishlist(wine.id);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Error al guardar. Comprueba tu conexión.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  Future<void> _toggleWishlist(Wine wine) async {
    try {
      if (_wishlistIds.contains(wine.id)) {
        await _storage.removeFromWishlist(wine.id);
      } else {
        await _storage.addToWishlist(wine);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Error al guardar. Comprueba tu conexión.'),
        backgroundColor: Colors.red,
      ));
    }
  }

  Future<void> _openManual() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddWineScreen()),
    );
  }

  Future<void> _openScanner() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _BarcodeScannerSheet(
        onBarcode: (barcode) async {
          Navigator.pop(context);
          await _lookupBarcode(barcode);
        },
      ),
    );
  }

  Future<void> _lookupBarcode(String barcode) async {
    final snack = ScaffoldMessenger.of(context);
    try {
      final res = await http
          .get(Uri.parse('https://world.openfoodfacts.org/api/v0/product/$barcode.json'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        if (data['status'] == 1) {
          final product = data['product'] as Map<String, dynamic>;
          final name = (product['product_name'] as String?)?.trim() ?? '';
          if (name.isNotEmpty && mounted) {
            _searchCtrl.text = name;
            setState(() => _search = name);
            return;
          }
        }
      }
    } catch (_) {}
    if (mounted) {
      snack.showSnackBar(const SnackBar(
        content: Text('Código no encontrado. Prueba buscar manualmente.'),
        backgroundColor: AppTheme.textMedium,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wines = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Descubrir vinos'),
        backgroundColor: AppTheme.burgundy,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_outlined),
            tooltip: 'Escanear código',
            onPressed: _openScanner,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildTypeFilter(),
          if (_loading)
            const Expanded(child: Center(child: CircularProgressIndicator(color: AppTheme.burgundy)))
          else
            Expanded(
              child: wines.isEmpty
                  ? _buildEmpty()
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      itemCount: wines.length,
                      itemBuilder: (ctx, i) => _buildWineRow(wines[i]),
                    ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openManual,
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Agregar manualmente'),
        backgroundColor: AppTheme.gold,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (v) => setState(() => _search = v),
        decoration: InputDecoration(
          hintText: 'Buscar por nombre, bodega, uva, región...',
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: AppTheme.burgundy),
          suffixIcon: _search.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () { _searchCtrl.clear(); setState(() => _search = ''); },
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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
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
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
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

  Widget _buildEmpty() => AppEmptyState(
        emoji: '🔍',
        title: 'Sin resultados',
        subtitle: 'Prueba con otros términos o agrega el vino manualmente.',
        action: ElevatedButton.icon(
          onPressed: _openManual,
          icon: const Icon(Icons.add),
          label: const Text('Agregar manualmente'),
        ),
      );

  Widget _buildWineRow(Wine wine) {
    final inCatalog = _catalogIds.contains(wine.id);
    final inWishlist = _wishlistIds.contains(wine.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: inCatalog
            ? Border.all(color: AppTheme.burgundy.withValues(alpha: 0.3), width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 44,
                height: 44,
                color: _typeColor(wine.type).withValues(alpha: 0.15),
                child: WineImage(wine: wine, width: 44, height: 44, emojiFallbackSize: 22),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(wine.name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppTheme.textDark),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(wine.winery,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMedium, fontStyle: FontStyle.italic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.public_outlined, size: 11, color: Colors.grey[400]),
                      const SizedBox(width: 3),
                      Text('${wine.country} · ${wine.year}',
                          style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                      const SizedBox(width: 8),
                      const Icon(Icons.star_rounded, size: 11, color: AppTheme.gold),
                      const SizedBox(width: 2),
                      Text(wine.rating.toStringAsFixed(1),
                          style: const TextStyle(fontSize: 11, color: AppTheme.gold, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (!inCatalog)
              GestureDetector(
                onTap: () => _toggleWishlist(wine),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 32,
                  height: 32,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: inWishlist ? AppTheme.gold.withValues(alpha: 0.15) : Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    inWishlist ? Icons.bookmark : Icons.bookmark_border_outlined,
                    color: inWishlist ? AppTheme.gold : Colors.grey,
                    size: 17,
                  ),
                ),
              ),
            GestureDetector(
              onTap: () => _toggleCatalog(wine),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: inCatalog ? AppTheme.burgundy.withValues(alpha: 0.12) : AppTheme.burgundy,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  inCatalog ? Icons.check : Icons.add,
                  color: inCatalog ? AppTheme.burgundy : Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _typeColor(WineType type) {
    switch (type) {
      case WineType.tinto: return AppTheme.burgundy;
      case WineType.blanco: return const Color(0xFFB8A030);
      case WineType.rosado: return const Color(0xFFD4607A);
      case WineType.espumoso: return const Color(0xFF4A7EA5);
      case WineType.dulce: return const Color(0xFFB87333);
    }
  }
}

class _BarcodeScannerSheet extends StatefulWidget {
  final void Function(String) onBarcode;
  const _BarcodeScannerSheet({required this.onBarcode});

  @override
  State<_BarcodeScannerSheet> createState() => _BarcodeScannerSheetState();
}

class _BarcodeScannerSheetState extends State<_BarcodeScannerSheet> {
  bool _detected = false;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.6,
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 16),
          const Text('Apunta al código de barras',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: MobileScanner(
                onDetect: (capture) {
                  if (_detected) return;
                  final barcode = capture.barcodes.firstOrNull?.rawValue;
                  if (barcode != null) {
                    _detected = true;
                    widget.onBarcode(barcode);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white70)),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
