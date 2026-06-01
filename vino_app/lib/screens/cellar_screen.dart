import 'dart:async';

import 'package:flutter/material.dart';
import '../data/storage_service.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/empty_state.dart';
import '../widgets/wine_card.dart';
import '../widgets/section_header.dart';
import 'wine_detail_screen.dart';

class CellarScreen extends StatefulWidget {
  const CellarScreen({super.key});

  @override
  State<CellarScreen> createState() => _CellarScreenState();
}

class _CellarScreenState extends State<CellarScreen> {
  final _storage = StorageService();
  List<Wine> _cellar = [];
  bool _loading = true;
  StreamSubscription<List<Wine>>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = _storage.cellarStream().listen(
      (cellar) {
        if (mounted) setState(() { _cellar = cellar; _loading = false; });
      },
      onError: (_) {
        if (mounted) setState(() => _loading = false);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _remove(Wine wine) async {
    await _storage.removeFromCellar(wine.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('"${wine.name}" eliminado de bodega'),
      backgroundColor: AppTheme.textMedium,
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: 'Deshacer',
        textColor: AppTheme.goldLight,
        onPressed: () => _storage.addToCellar(wine),
      ),
    ));
  }

  Map<WineType, List<Wine>> get _grouped {
    final map = <WineType, List<Wine>>{};
    for (final wine in _cellar) {
      map.putIfAbsent(wine.type, () => []).add(wine);
    }
    return map;
  }

  int get _totalBottles =>
      _cellar.fold(0, (sum, w) => sum + (w.cellarQuantity ?? 1));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Bodega'),
        actions: [
          if (_cellar.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$_totalBottles bot.',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.burgundy))
          : _cellar.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  color: AppTheme.burgundy,
                  onRefresh: () => _storage.forceRefreshCellar().catchError((_) {}),
                  child: _buildCellarList(),
                ),
    );
  }

  Widget _buildEmpty() => const AppEmptyState(
        emoji: '🍾',
        title: 'Bodega vacía',
        subtitle: 'Abre cualquier vino y toca el icono de copa para añadirlo a tu bodega.',
      );

  Widget _buildCellarList() {
    final groups = _grouped;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const AdBanner(),
        _buildSummaryCard(),
        ...groups.entries.map((entry) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title:
                      '${entry.key.emoji} ${entry.key.label}s',
                  subtitle: '${entry.value.length} vino(s)',
                ),
                ...entry.value.map(
                  (wine) => Dismissible(
                    key: Key(wine.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      margin:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.red[700],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.delete_outline,
                          color: Colors.white, size: 28),
                    ),
                    onDismissed: (_) => _remove(wine),
                    confirmDismiss: (_) async {
                      return true;
                    },
                    child: WineCard(
                      wine: wine,
                      showCellarButton: false,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => WineDetailScreen(wine: wine)),
                      ),
                    ),
                  ),
                ),
              ],
            )),
      ],
    );
  }

  Widget _buildSummaryCard() {
    final grouped = _grouped;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.burgundyDark, AppTheme.burgundy],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.burgundy.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SummaryItem(
              value: '${_cellar.length}',
              label: 'Vinos',
              icon: Icons.wine_bar),
          _SummaryItem(
              value: '$_totalBottles',
              label: 'Botellas',
              icon: Icons.liquor_outlined),
          _SummaryItem(
              value: '${grouped.keys.length}',
              label: 'Tipos',
              icon: Icons.category_outlined),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _SummaryItem(
      {required this.value, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.goldLight, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}
