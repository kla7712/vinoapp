import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/storage_service.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';
import '../widgets/wine_image.dart';
import 'add_tasting_note_screen.dart';
import 'add_wine_screen.dart';

class WineDetailScreen extends StatefulWidget {
  final Wine wine;

  const WineDetailScreen({super.key, required this.wine});

  @override
  State<WineDetailScreen> createState() => _WineDetailScreenState();
}

class _WineDetailScreenState extends State<WineDetailScreen> {
  final _storage = StorageService();
  bool _inCellar = false;
  int _cellarQty = 1;
  bool _uploadingPhoto = false;
  int _notesCount = 0;
  StreamSubscription<List<dynamic>>? _notesSub;

  @override
  void initState() {
    super.initState();
    _checkCellar();
    _notesSub = _storage.notesStream().listen((notes) {
      if (mounted) {
        setState(() => _notesCount = notes.where((n) => n.wineId == widget.wine.id).length);
      }
    });
  }

  @override
  void dispose() {
    _notesSub?.cancel();
    super.dispose();
  }

  Future<void> _checkCellar() async {
    try {
      final inCellar = await _storage.isInCellar(widget.wine.id);
      final cellar = await _storage.getCellar();
      final match = cellar.where((w) => w.id == widget.wine.id).toList();
      setState(() {
        _inCellar = inCellar;
        _cellarQty = match.isNotEmpty ? (match.first.cellarQuantity ?? 1) : 1;
      });
    } catch (_) {}
  }

  Future<void> _toggleCellar() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_inCellar) {
        await _storage.removeFromCellar(widget.wine.id);
        if (!mounted) return;
        setState(() => _inCellar = false);
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Eliminado de tu bodega'),
            backgroundColor: AppTheme.textMedium,
          ),
        );
      } else {
        await _showAddCellarDialog();
      }
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Error al actualizar la bodega. Comprueba tu conexión.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showAddCellarDialog() async {
    final messenger = ScaffoldMessenger.of(context);
    int qty = 1;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Agregar a bodega',
            style: TextStyle(fontFamily: 'Georgia')),
        content: StatefulBuilder(
          builder: (ctx, setS) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('¿Cuántas botellas de ${widget.wine.name}?'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: qty > 1 ? () => setS(() => qty--) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                    color: AppTheme.burgundy,
                  ),
                  Container(
                    width: 48,
                    alignment: Alignment.center,
                    child: Text(
                      '$qty',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setS(() => qty++),
                    icon: const Icon(Icons.add_circle_outline),
                    color: AppTheme.burgundy,
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar',
                style: TextStyle(color: AppTheme.textMedium)),
          ),
          ElevatedButton(
            onPressed: () {
              _cellarQty = qty;
              Navigator.pop(ctx);
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
    await _storage.addToCellar(
      widget.wine.copyWith(isInCellar: true, cellarQuantity: _cellarQty),
    );
    if (!mounted) return;
    setState(() => _inCellar = true);
    messenger.showSnackBar(
      SnackBar(
        content: Text('$_cellarQty botellas agregadas a tu bodega'),
        backgroundColor: AppTheme.burgundy,
      ),
    );
  }

  void _shareWine() {
    final wine = widget.wine;
    final buffer = StringBuffer();
    buffer.writeln('${wine.type.emoji} ${wine.name}');
    buffer.writeln('${wine.winery} · ${wine.year}');
    buffer.writeln('${wine.region}, ${wine.country}');
    buffer.writeln('⭐ ${wine.rating.toStringAsFixed(1)}/5');
    if (wine.description.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(wine.description);
    }
    buffer.writeln();
    buffer.write('Compartido desde VinoApp 🍷');
    Share.share(buffer.toString());
  }

  Future<void> _editWine() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddWineScreen(existingWine: widget.wine),
      ),
    );
    if (saved == true && mounted) Navigator.pop(context, true);
  }

  Future<void> _changePhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final ref = FirebaseStorage.instance.ref('wine_images/$uid/${widget.wine.id}.jpg');
      if (kIsWeb) {
        final bytes = await file.readAsBytes();
        await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      } else {
        await ref.putFile(File(file.path));
      }
      final url = await ref.getDownloadURL();
      await _storage.updateWineInCatalog(widget.wine.copyWith(imageUrl: url));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error al subir la foto.'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Color get _typeColor {
    switch (widget.wine.type) {
      case WineType.tinto:
        return AppTheme.burgundy;
      case WineType.blanco:
        return const Color(0xFFB8A030);
      case WineType.rosado:
        return const Color(0xFFD4607A);
      case WineType.espumoso:
        return const Color(0xFF4A7EA5);
      case WineType.dulce:
        return const Color(0xFFB87333);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wine = widget.wine;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: _typeColor,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: _uploadingPhoto
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.add_a_photo_outlined, color: Colors.white),
                onPressed: _uploadingPhoto ? null : _changePhoto,
                tooltip: 'Cambiar foto',
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined, color: Colors.white),
                onPressed: _shareWine,
                tooltip: 'Compartir',
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
                onPressed: _editWine,
                tooltip: 'Editar',
              ),
              IconButton(
                icon: Icon(
                  _inCellar ? Icons.wine_bar : Icons.wine_bar_outlined,
                  color: Colors.white,
                ),
                onPressed: _toggleCellar,
                tooltip: _inCellar ? 'En bodega' : 'Agregar a bodega',
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_typeColor.withValues(alpha: 0.8), _typeColor],
                      ),
                    ),
                  ),
                  WineImage(wine: wine, fit: BoxFit.cover, emojiFallbackSize: 60),
                  Container(color: Colors.black.withValues(alpha: 0.35)),
                  Positioned(
                    bottom: 16,
                    left: 0,
                    right: 0,
                    child: _buildRatingRow(),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(wine),
                  const SizedBox(height: 20),
                  _buildInfoGrid(wine),
                  _buildDrinkingWindow(wine),
                  if (wine.description.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _buildSection('Descripción', wine.description),
                  ],
                  if (wine.grapes.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildChipSection('Uvas', wine.grapes, Icons.eco_outlined),
                  ],
                  if (wine.aromas.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildChipSection('Aromas y Sabores', wine.aromas,
                        Icons.air_outlined),
                  ],
                  if (wine.pairings.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _buildChipSection(
                        'Maridaje', wine.pairings, Icons.restaurant_outlined),
                  ],
                  const SizedBox(height: 24),
                  _buildWhereToFind(wine),
                  const SizedBox(height: 24),
                  _buildNoteButton(wine),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final full = i < widget.wine.rating.floor();
        final half = !full && i < widget.wine.rating;
        return Icon(
          full
              ? Icons.star_rounded
              : half
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
          color: AppTheme.gold,
          size: 22,
        );
      }),
    );
  }

  Widget _buildHeader(Wine wine) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: _typeColor.withValues(alpha: 0.4)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${wine.type.emoji}  ${wine.type.label.toUpperCase()}',
                style: GoogleFonts.jost(
                  color: _typeColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            if (_inCellar)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.burgundy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wine_bar_outlined, size: 11, color: AppTheme.burgundy),
                    const SizedBox(width: 4),
                    Text(
                      'En bodega · $_cellarQty bot.',
                      style: GoogleFonts.jost(
                        color: AppTheme.burgundy,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          wine.name,
          style: GoogleFonts.playfairDisplay(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: AppTheme.textDark,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          wine.winery,
          style: GoogleFonts.cormorantGaramond(
            fontSize: 17,
            color: AppTheme.textMedium,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoGrid(Wine wine) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.parchmentDeep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.18)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Row(
        children: [
          _InfoItem(label: 'Añada', value: wine.year.toString(),
              icon: Icons.calendar_today_outlined),
          _divider(),
          _InfoItem(label: 'Región', value: wine.region,
              icon: Icons.landscape_outlined),
          _divider(),
          _InfoItem(label: 'País', value: wine.country,
              icon: Icons.public_outlined),
          if (wine.price != null) ...[
            _divider(),
            _InfoItem(
              label: 'Precio',
              value: '${wine.price!.toStringAsFixed(0)} €',
              icon: Icons.euro_outlined,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDrinkingWindow(Wine wine) {
    if (wine.drinkFrom == null && wine.drinkUntil == null) return const SizedBox.shrink();
    final now = DateTime.now().year;
    final from = wine.drinkFrom;
    final until = wine.drinkUntil;
    final isOptimal = (from == null || now >= from) && (until == null || now <= until);
    final isPast = until != null && now > until;
    final color = isPast ? Colors.grey : isOptimal ? Colors.green.shade700 : AppTheme.gold;
    final label = isPast ? 'Pasado' : isOptimal ? 'Óptimo ahora' : 'Guardar hasta $from';

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.hourglass_top_outlined, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ventana de consumo',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMedium)),
                Text(
                  [if (from != null) 'Desde $from', if (until != null) 'hasta $until'].join(' '),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textDark),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
            child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        height: 40,
        width: 1,
        color: Colors.white,
        margin: const EdgeInsets.symmetric(horizontal: 4),
      );

  Widget _buildSection(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(title),
        const SizedBox(height: 10),
        Text(
          content,
          style: GoogleFonts.jost(
            height: 1.7,
            color: AppTheme.textMedium,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildChipSection(String title, List<String> items, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(title, icon: icon),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.parchmentDeep,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _typeColor.withValues(alpha: 0.25)),
            ),
            child: Text(
              item,
              style: GoogleFonts.jost(
                fontSize: 12,
                color: _typeColor,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.3,
              ),
            ),
          )).toList(),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, {IconData? icon}) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          margin: const EdgeInsets.only(right: 10),
          decoration: BoxDecoration(
            color: AppTheme.gold,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        if (icon != null) ...[
          Icon(icon, size: 15, color: AppTheme.gold),
          const SizedBox(width: 6),
        ],
        Text(
          title,
          style: GoogleFonts.playfairDisplay(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textDark,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el enlace.')),
        );
      }
    }
  }

  Widget _buildWhereToFind(Wine wine) {
    final q = Uri.encodeComponent('${wine.name} ${wine.winery}');
    final shops = [
      _ShopLink('Vivino', 'https://www.vivino.com/search/wines?q=$q', Icons.wine_bar_outlined, const Color(0xFFAA1733)),
      _ShopLink('Amazon', 'https://www.amazon.es/s?k=${Uri.encodeComponent('${wine.name} vino')}', Icons.shopping_bag_outlined, const Color(0xFFFF9900)),
      _ShopLink('Decántalo', 'https://www.decantalo.com/es/buscar?q=$q', Icons.local_shipping_outlined, const Color(0xFF2C5F8A)),
      _ShopLink('El Corte Inglés', 'https://www.elcorteingles.es/supermercado/buscar/?term=$q', Icons.store_outlined, const Color(0xFF006633)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Dónde conseguirlo', icon: Icons.shopping_bag_outlined),
        const SizedBox(height: 12),
        if (wine.purchaseUrl != null && wine.purchaseUrl!.isNotEmpty) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openUrl(wine.purchaseUrl!),
              icon: const Icon(Icons.link_outlined),
              label: const Text('Mi tienda favorita'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.burgundy,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Row(children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('o buscar en', style: TextStyle(fontSize: 12, color: AppTheme.textMedium)),
            ),
            Expanded(child: Divider()),
          ]),
          const SizedBox(height: 12),
        ],
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 3.2,
          children: shops.map((s) => _buildShopTile(s)).toList(),
        ),
      ],
    );
  }

  Widget _buildShopTile(_ShopLink shop) {
    return InkWell(
      onTap: () => _openUrl(shop.url),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: shop.color.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(10),
          color: shop.color.withValues(alpha: 0.05),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Icon(shop.icon, size: 18, color: shop.color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                shop.name,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: shop.color),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.open_in_new, size: 13, color: shop.color.withValues(alpha: 0.6)),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteButton(Wine wine) {
    return Column(
      children: [
        if (_notesCount > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.parchmentDeep,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.gold.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.history_edu_outlined, size: 18, color: AppTheme.gold),
                const SizedBox(width: 10),
                Text(
                  _notesCount == 1
                      ? '1 nota de cata registrada'
                      : '$_notesCount notas de cata registradas',
                  style: GoogleFonts.jost(
                    color: AppTheme.textMedium,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddTastingNoteScreen(wine: wine),
              ),
            ),
            icon: const Icon(Icons.edit_note),
            label: Text(
              _notesCount > 0 ? 'Añadir otra nota' : 'Registrar nota de cata',
              style: const TextStyle(fontSize: 15)),
          ),
        ),
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoItem(
      {required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 16, color: AppTheme.textMedium),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppTheme.textDark,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.textMedium),
          ),
        ],
      ),
    );
  }
}

class _ShopLink {
  final String name;
  final String url;
  final IconData icon;
  final Color color;

  const _ShopLink(this.name, this.url, this.icon, this.color);
}
