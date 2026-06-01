import 'dart:async';

import 'package:flutter/material.dart';
import '../data/storage_service.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/wine_card.dart';
import 'wine_detail_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  final _storage = StorageService();
  List<Wine> _wishlist = [];
  bool _loading = true;
  StreamSubscription<List<Wine>>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = _storage.wishlistStream().listen(
      (list) {
        if (mounted) setState(() { _wishlist = list; _loading = false; });
      },
      onError: (_) { if (mounted) setState(() => _loading = false); },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _remove(Wine wine) async {
    await _storage.removeFromWishlist(wine.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${wine.name} eliminado de la lista'),
        backgroundColor: AppTheme.textMedium,
      ));
    }
  }

  Future<void> _moveToCatalog(Wine wine) async {
    await _storage.moveWishlistToCatalog(wine);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${wine.name} agregado a tu catálogo'),
        backgroundColor: AppTheme.burgundy,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de deseos'),
        backgroundColor: AppTheme.burgundy,
        foregroundColor: Colors.white,
        actions: [
          if (_wishlist.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_wishlist.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.burgundy))
          : _wishlist.isEmpty
              ? _buildEmpty()
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: _wishlist.length,
                  itemBuilder: (ctx, i) => _buildItem(_wishlist[i]),
                ),
    );
  }

  Widget _buildEmpty() => const AppEmptyState(
        emoji: '🥂',
        title: 'Lista de deseos vacía',
        subtitle: 'Cuando encuentres un vino que quieras probar, toca 🔖 en la pantalla de descubrimiento.',
      );

  Widget _buildItem(Wine wine) {
    return Dismissible(
      key: Key(wine.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.red[700],
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) async {
        await _remove(wine);
        return false;
      },
      child: Stack(
        children: [
          WineCard(
            wine: wine,
            showCellarButton: false,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => WineDetailScreen(wine: wine)),
            ),
          ),
          Positioned(
            right: 24,
            top: 0,
            bottom: 0,
            child: Center(
              child: TextButton.icon(
                onPressed: () => _moveToCatalog(wine),
                icon: const Icon(Icons.add_circle_outline, size: 16),
                label: const Text('Al catálogo', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.burgundy,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  backgroundColor: AppTheme.cream,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
