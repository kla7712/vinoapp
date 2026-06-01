import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../data/storage_service.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';
import '../widgets/empty_state.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _storage = StorageService();
  List<Wine> _catalog = [];
  bool _loading = true;
  StreamSubscription<List<Wine>>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = _storage.catalogStream().listen(
      (c) {
        if (mounted) setState(() { _catalog = c; _loading = false; });
      },
      onError: (_) { if (mounted) setState(() => _loading = false); },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // ── computed stats ────────────────────────────────────────────────────────

  Map<WineType, int> get _byType {
    final m = <WineType, int>{};
    for (final w in _catalog) { m[w.type] = (m[w.type] ?? 0) + 1; }
    return m;
  }

  Map<String, int> get _byCountry {
    final m = <String, int>{};
    for (final w in _catalog) { m[w.country] = (m[w.country] ?? 0) + 1; }
    final sorted = Map.fromEntries(
      m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );
    return Map.fromEntries(sorted.entries.take(6));
  }

  double get _avgRating {
    if (_catalog.isEmpty) return 0;
    return _catalog.map((w) => w.rating).reduce((a, b) => a + b) / _catalog.length;
  }

  double get _totalValue {
    return _catalog.fold(0.0, (s, w) => s + (w.price ?? 0));
  }

  Map<int, int> get _ratingBuckets {
    final m = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    for (final w in _catalog) {
      final bucket = w.rating.ceil().clamp(1, 5);
      m[bucket] = m[bucket]! + 1;
    }
    return m;
  }

  static Color _typeColor(WineType t) {
    switch (t) {
      case WineType.tinto: return AppTheme.burgundy;
      case WineType.blanco: return const Color(0xFFB8A030);
      case WineType.rosado: return const Color(0xFFD4607A);
      case WineType.espumoso: return const Color(0xFF4A7EA5);
      case WineType.dulce: return const Color(0xFFB87333);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas'),
        backgroundColor: AppTheme.burgundy,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.burgundy))
          : _catalog.isEmpty
              ? _buildEmpty()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    _buildSummaryRow(),
                    const SizedBox(height: 20),
                    _buildCard('Vinos por tipo', _buildPieChart()),
                    const SizedBox(height: 16),
                    _buildCard('Top países', _buildCountryBars()),
                    const SizedBox(height: 16),
                    _buildCard('Distribución de puntuaciones', _buildRatingBars()),
                  ],
                ),
    );
  }

  Widget _buildEmpty() => const AppEmptyState(
        emoji: '📊',
        title: 'Sin datos todavía',
        subtitle: 'Agrega vinos a tu catálogo para ver estadísticas de tu colección.',
      );

  Widget _buildSummaryRow() {
    final hasPrice = _catalog.any((w) => w.price != null);
    return Row(
      children: [
        _StatTile(value: '${_catalog.length}', label: 'Vinos', icon: Icons.wine_bar_outlined, color: AppTheme.burgundy),
        const SizedBox(width: 12),
        _StatTile(
          value: _avgRating.toStringAsFixed(1),
          label: 'Media ⭐',
          icon: Icons.star_rounded,
          color: AppTheme.gold,
        ),
        if (hasPrice) ...[
          const SizedBox(width: 12),
          _StatTile(
            value: '${_totalValue.toStringAsFixed(0)} €',
            label: 'Valor total',
            icon: Icons.euro_outlined,
            color: const Color(0xFF4A7EA5),
          ),
        ],
      ],
    );
  }

  Widget _buildCard(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppTheme.textDark)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildPieChart() {
    final byType = _byType;
    if (byType.isEmpty) return const SizedBox.shrink();

    final sections = byType.entries.map((e) {
      final pct = e.value / _catalog.length * 100;
      return PieChartSectionData(
        value: e.value.toDouble(),
        color: _typeColor(e.key),
        title: '${pct.toStringAsFixed(0)}%',
        radius: 60,
        titleStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
      );
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PieChart(PieChartData(sections: sections, sectionsSpace: 2, centerSpaceRadius: 32)),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: byType.entries.map((e) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: _typeColor(e.key), shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text('${e.key.label} (${e.value})', style: const TextStyle(fontSize: 12, color: AppTheme.textMedium)),
            ],
          )).toList(),
        ),
      ],
    );
  }

  Widget _buildCountryBars() {
    final countries = _byCountry;
    if (countries.isEmpty) return const SizedBox.shrink();
    final maxVal = countries.values.reduce((a, b) => a > b ? a : b).toDouble();
    final entries = countries.entries.toList();

    return Column(
      children: entries.asMap().entries.map((entry) {
        final i = entry.key;
        final country = entry.value.key;
        final count = entry.value.value;
        final barColor = HSLColor.fromColor(AppTheme.burgundy)
            .withLightness(0.3 + i * 0.08)
            .toColor();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              SizedBox(
                width: 90,
                child: Text(country,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMedium),
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: count / maxVal,
                    minHeight: 14,
                    backgroundColor: AppTheme.creamDark,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text('$count', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.textDark)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildRatingBars() {
    final buckets = _ratingBuckets;
    final maxVal = buckets.values.reduce((a, b) => a > b ? a : b).toDouble();
    if (maxVal == 0) return const SizedBox.shrink();

    return SizedBox(
      height: 120,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxVal + 1,
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) => Text(
                  '${v.toInt()}★',
                  style: const TextStyle(fontSize: 11, color: AppTheme.textMedium),
                ),
              ),
            ),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: buckets.entries.map((e) => BarChartGroupData(
            x: e.key,
            barRods: [
              BarChartRodData(
                toY: e.value.toDouble(),
                color: e.value > 0 ? AppTheme.gold : AppTheme.creamDark,
                width: 28,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          )).toList(),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatTile({required this.value, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
            Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.textMedium), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
