import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/purchase_service.dart';
import '../theme/app_theme.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  String? _error;

  Future<void> _buy() async {
    setState(() => _error = null);
    final err = await PurchaseService.instance.buy();
    if (err != null && mounted) setState(() => _error = err);
  }

  Future<void> _restore() async {
    setState(() => _error = null);
    await PurchaseService.instance.restore();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Compras restauradas correctamente.'),
        backgroundColor: AppTheme.burgundy,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.parchment,
      appBar: AppBar(
        title: Text('VinoApp Premium',
            style: GoogleFonts.playfairDisplay(
                color: Colors.white, fontWeight: FontWeight.w700)),
        backgroundColor: AppTheme.burgundyDark,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHero(),
            _buildBenefits(),
            const SizedBox(height: 8),
            _buildPurchaseSection(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.burgundyDark, AppTheme.burgundy],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 48),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.gold, width: 2),
              color: AppTheme.gold.withValues(alpha: 0.15),
            ),
            child: const Center(
              child: Text('👑', style: TextStyle(fontSize: 38)),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Experiencia sin anuncios',
            style: GoogleFonts.playfairDisplay(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            'Una sola vez. Para siempre.',
            style: GoogleFonts.cormorantGaramond(
              color: AppTheme.goldLight,
              fontSize: 17,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefits() {
    final benefits = [
      (icon: Icons.block_outlined,         text: 'Sin anuncios en ninguna pantalla'),
      (icon: Icons.devices_outlined,        text: 'Se aplica en todos tus dispositivos'),
      (icon: Icons.all_inclusive_outlined,  text: 'Acceso completo para siempre'),
      (icon: Icons.favorite_border_outlined,text: 'Apoyas el desarrollo de VinoApp'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
      child: Column(
        children: benefits.map((b) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.gold.withValues(alpha: 0.25)),
                ),
                child: Icon(b.icon, color: AppTheme.gold, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  b.text,
                  style: GoogleFonts.jost(
                    fontSize: 15,
                    color: AppTheme.textDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildPurchaseSection() {
    final product = PurchaseService.instance.productDetails;
    final priceLabel = product?.price ?? '—';

    return ValueListenableBuilder<bool>(
      valueListenable: PurchaseService.instance.isAdsFree,
      builder: (_, adsFree, __) {
        if (adsFree) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle_outline_rounded,
                      color: Colors.green.shade700, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Premium activado',
                            style: GoogleFonts.jost(
                              fontWeight: FontWeight.w700,
                              color: Colors.green.shade800,
                              fontSize: 15,
                            )),
                        Text('Disfruta de VinoApp sin anuncios',
                            style: GoogleFonts.jost(
                              color: Colors.green.shade700,
                              fontSize: 13,
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              if (!kIsWeb) ...[
                ValueListenableBuilder<bool>(
                  valueListenable: PurchaseService.instance.isPurchasing,
                  builder: (_, buying, __) => SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: buying ? null : _buy,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.burgundy,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: buying
                          ? const SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white))
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Quitar anuncios para siempre',
                                  style: GoogleFonts.jost(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15),
                                ),
                                if (priceLabel != '—')
                                  Text(
                                    priceLabel,
                                    style: GoogleFonts.jost(
                                        fontSize: 12,
                                        color: Colors.white70),
                                  ),
                              ],
                            ),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      style: GoogleFonts.jost(
                          color: Colors.red.shade700, fontSize: 13),
                      textAlign: TextAlign.center),
                ],
                const SizedBox(height: 14),
                TextButton(
                  onPressed: _restore,
                  child: Text(
                    'Restaurar compra anterior',
                    style: GoogleFonts.jost(
                        color: AppTheme.textMedium,
                        fontSize: 13,
                        decoration: TextDecoration.underline),
                  ),
                ),
              ] else
                Text(
                  'La compra está disponible en la app móvil (iOS y Android).',
                  style: GoogleFonts.jost(
                      color: AppTheme.textMedium, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 20),
              Text(
                'El pago se realiza a través de la tienda de tu dispositivo.\n'
                'No se realizan cargos recurrentes.',
                style: GoogleFonts.jost(
                    color: AppTheme.textLight, fontSize: 11, height: 1.6),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}
