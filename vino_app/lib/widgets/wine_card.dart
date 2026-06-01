import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';
import 'wine_image.dart';

class WineCard extends StatelessWidget {
  final Wine wine;
  final VoidCallback? onTap;
  final VoidCallback? onCellarToggle;
  final bool showCellarButton;

  const WineCard({
    super.key,
    required this.wine,
    this.onTap,
    this.onCellarToggle,
    this.showCellarButton = true,
  });

  Color get _typeColor {
    switch (wine.type) {
      case WineType.tinto:    return AppTheme.burgundy;
      case WineType.blanco:   return const Color(0xFF8B6914);
      case WineType.rosado:   return const Color(0xFFB54A6A);
      case WineType.espumoso: return const Color(0xFF3A6680);
      case WineType.dulce:    return const Color(0xFF8B5A1A);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: AppTheme.ink.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left colour accent bar
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: _typeColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                  ),
                ),
              ),
              // Image section
              ClipRRect(
                borderRadius: BorderRadius.zero,
                child: SizedBox(
                  width: 88,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: _typeColor.withValues(alpha: 0.08)),
                      WineImage(wine: wine, fit: BoxFit.cover, emojiFallbackSize: 32),
                    ],
                  ),
                ),
              ),
              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              wine.name,
                              style: GoogleFonts.playfairDisplay(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textDark,
                                height: 1.25,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (showCellarButton) ...[
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: onCellarToggle,
                              child: Icon(
                                wine.isInCellar ? Icons.wine_bar : Icons.wine_bar_outlined,
                                color: wine.isInCellar ? AppTheme.burgundy : AppTheme.textLight,
                                size: 20,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        wine.winery,
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: 13,
                          color: AppTheme.textMedium,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          _Tag(
                            label: wine.region,
                            icon: Icons.place_outlined,
                          ),
                          const SizedBox(width: 10),
                          _Tag(
                            label: '${wine.year}',
                            icon: Icons.calendar_today_outlined,
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              Icon(Icons.star_rounded,
                                  size: 13, color: AppTheme.gold),
                              const SizedBox(width: 3),
                              Text(
                                wine.rating.toStringAsFixed(1),
                                style: GoogleFonts.jost(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.gold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (wine.price != null || wine.drinkFrom != null || wine.drinkUntil != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            if (wine.price != null)
                              Text(
                                '${wine.price!.toStringAsFixed(0)} €',
                                style: GoogleFonts.jost(
                                  color: _typeColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            if (wine.price != null && (wine.drinkFrom != null || wine.drinkUntil != null))
                              const SizedBox(width: 8),
                            if (wine.drinkFrom != null || wine.drinkUntil != null)
                              _DrinkWindowChip(wine: wine),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final IconData icon;

  const _Tag({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: AppTheme.textLight),
        const SizedBox(width: 3),
        Text(
          label,
          style: GoogleFonts.jost(
            fontSize: 11,
            color: AppTheme.textLight,
            letterSpacing: 0.2,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _DrinkWindowChip extends StatelessWidget {
  final Wine wine;
  const _DrinkWindowChip({required this.wine});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().year;
    final from = wine.drinkFrom;
    final until = wine.drinkUntil;
    final isPast    = until != null && now > until;
    final isOptimal = !isPast && (from == null || now >= from) && (until == null || now <= until);
    final color = isPast ? Colors.grey : isOptimal ? const Color(0xFF2E7D32) : AppTheme.gold;
    final label = isPast
        ? 'Pasado'
        : isOptimal
            ? '✓ Óptimo'
            : from != null
                ? 'Desde $from'
                : 'Hasta $until';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Text(
        label,
        style: GoogleFonts.jost(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
