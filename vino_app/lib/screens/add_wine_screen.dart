import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:image_picker/image_picker.dart';
import '../data/storage_service.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';

class AddWineScreen extends StatefulWidget {
  final Wine? existingWine;

  const AddWineScreen({super.key, this.existingWine});

  @override
  State<AddWineScreen> createState() => _AddWineScreenState();
}

class _AddWineScreenState extends State<AddWineScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storage = StorageService();

  final _nameCtrl = TextEditingController();
  final _wineryCtrl = TextEditingController();
  final _regionCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _grapeCtrl = TextEditingController();
  final _purchaseUrlCtrl = TextEditingController();

  WineType _type = WineType.tinto;
  int _year = DateTime.now().year;
  double _rating = 3.5;
  final List<String> _grapes = [];
  bool _saving = false;
  int? _drinkFrom;
  int? _drinkUntil;
  XFile? _pickedImage;
  String? _existingImageUrl;

  bool get _isEditing => widget.existingWine != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final w = widget.existingWine!;
      _nameCtrl.text = w.name;
      _wineryCtrl.text = w.winery;
      _regionCtrl.text = w.region;
      _countryCtrl.text = w.country;
      _descCtrl.text = w.description;
      _priceCtrl.text = w.price != null ? w.price!.toStringAsFixed(2) : '';
      _purchaseUrlCtrl.text = w.purchaseUrl ?? '';
      _grapes.addAll(w.grapes);
      _type = w.type;
      _year = w.year;
      _rating = w.rating;
      _drinkFrom = w.drinkFrom;
      _drinkUntil = w.drinkUntil;
      _existingImageUrl = w.imageUrl;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _wineryCtrl.dispose();
    _regionCtrl.dispose();
    _countryCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _grapeCtrl.dispose();
    _purchaseUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file != null) setState(() => _pickedImage = file);
  }

  Future<String?> _uploadImage(String wineId) async {
    if (_pickedImage == null) return _existingImageUrl;
    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final ref = FirebaseStorage.instance.ref('wine_images/$uid/$wineId.jpg');
      if (kIsWeb) {
        final bytes = await _pickedImage!.readAsBytes();
        await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
      } else {
        await ref.putFile(File(_pickedImage!.path));
      }
      return await ref.getDownloadURL();
    } catch (_) {
      return _existingImageUrl;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final wineId = _isEditing ? widget.existingWine!.id : _storage.newWineId();
    final imageUrl = await _uploadImage(wineId);

    final wine = Wine(
      id: wineId,
      name: _nameCtrl.text.trim(),
      winery: _wineryCtrl.text.trim(),
      region: _regionCtrl.text.trim(),
      country: _countryCtrl.text.trim(),
      type: _type,
      year: _year,
      rating: _rating,
      description: _descCtrl.text.trim(),
      grapes: _grapes,
      pairings: _isEditing ? widget.existingWine!.pairings : [],
      aromas: _isEditing ? widget.existingWine!.aromas : [],
      price: double.tryParse(_priceCtrl.text.replaceAll(',', '.')),
      drinkFrom: _drinkFrom,
      drinkUntil: _drinkUntil,
      imageUrl: imageUrl,
      purchaseUrl: _purchaseUrlCtrl.text.trim().isEmpty ? null : _purchaseUrlCtrl.text.trim(),
    );

    try {
      if (_isEditing) {
        await _storage.updateWineInCatalog(wine);
      } else {
        await _storage.addWineToCatalog(wine);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_isEditing ? 'Vino actualizado' : 'Vino agregado a tu catálogo'),
          backgroundColor: AppTheme.burgundy,
        ));
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Error al guardar. Comprueba tu conexión.'),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _addGrape() {
    final grape = _grapeCtrl.text.trim();
    if (grape.isNotEmpty && !_grapes.contains(grape)) {
      setState(() { _grapes.add(grape); _grapeCtrl.clear(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar vino' : 'Agregar vino'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Guardar',
                    style: TextStyle(color: AppTheme.goldLight, fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildPhotoSection(),
            const SizedBox(height: 20),
            _buildTypeSelector(),
            const SizedBox(height: 20),
            _label('Nombre del vino *'),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Gran Reserva Cabernet',
                prefixIcon: Icon(Icons.wine_bar_outlined, color: AppTheme.burgundy),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Campo requerido' : null,
            ),
            const SizedBox(height: 16),
            _label('Bodega *'),
            TextFormField(
              controller: _wineryCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Concha y Toro',
                prefixIcon: Icon(Icons.store_outlined, color: AppTheme.burgundy),
              ),
              validator: (v) => v == null || v.trim().isEmpty ? 'Campo requerido' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('Región *'),
                    TextFormField(
                      controller: _regionCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'Valle del Maipo',
                        prefixIcon: Icon(Icons.landscape_outlined, color: AppTheme.burgundy),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                    ),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('País *'),
                    TextFormField(
                      controller: _countryCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        hintText: 'España',
                        prefixIcon: Icon(Icons.public_outlined, color: AppTheme.burgundy),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Requerido' : null,
                    ),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildYearPicker()),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _label('Precio en € (opcional)'),
                    TextFormField(
                      controller: _priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        hintText: '25.00',
                        prefixIcon: Icon(Icons.euro_outlined, color: AppTheme.burgundy),
                      ),
                    ),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildDrinkingWindow(),
            const SizedBox(height: 20),
            _label('Tu valoración'),
            const SizedBox(height: 8),
            Center(
              child: RatingBar.builder(
                initialRating: _rating,
                minRating: 1,
                allowHalfRating: true,
                itemCount: 5,
                itemSize: 40,
                unratedColor: AppTheme.creamDark,
                itemBuilder: (_, __) => const Icon(Icons.star_rounded, color: AppTheme.gold),
                onRatingUpdate: (r) => setState(() => _rating = r),
              ),
            ),
            const SizedBox(height: 20),
            _label('Descripción (opcional)'),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Notas de cata, carácter del vino...'),
            ),
            const SizedBox(height: 20),
            _label('Dónde comprarlo (opcional)'),
            TextFormField(
              controller: _purchaseUrlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                hintText: 'https://www.vivino.com/...',
                prefixIcon: Icon(Icons.shopping_cart_outlined, color: AppTheme.burgundy),
              ),
            ),
            const SizedBox(height: 20),
            _label('Uvas (opcional)'),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _grapeCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'Cabernet Sauvignon',
                      prefixIcon: Icon(Icons.eco_outlined, color: AppTheme.burgundy),
                    ),
                    onFieldSubmitted: (_) => _addGrape(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _addGrape,
                  icon: const Icon(Icons.add_circle, color: AppTheme.burgundy, size: 32),
                ),
              ],
            ),
            if (_grapes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _grapes.map((g) => Chip(
                  label: Text(g, style: const TextStyle(fontSize: 13)),
                  onDeleted: () => setState(() => _grapes.remove(g)),
                  deleteIconColor: AppTheme.burgundy,
                  backgroundColor: AppTheme.creamDark,
                  side: BorderSide.none,
                )).toList(),
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  _isEditing ? 'Guardar cambios' : 'Guardar en catálogo',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    final hasImage = _pickedImage != null || _existingImageUrl != null;
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          color: AppTheme.creamDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.burgundy.withValues(alpha: 0.3), width: 1.5),
        ),
        child: hasImage
            ? ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_pickedImage != null)
                      kIsWeb
                          ? Image.network(_pickedImage!.path, fit: BoxFit.cover)
                          : Image.file(File(_pickedImage!.path), fit: BoxFit.cover)
                    else
                      Image.network(_existingImageUrl!, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                    Container(
                      color: Colors.black.withValues(alpha: 0.3),
                      child: const Center(
                        child: Icon(Icons.camera_alt, color: Colors.white, size: 32),
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_outlined, color: AppTheme.burgundy.withValues(alpha: 0.6), size: 36),
                  const SizedBox(height: 8),
                  Text('Añadir foto del vino',
                      style: TextStyle(color: AppTheme.burgundy.withValues(alpha: 0.8), fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  const Text('Toca para seleccionar', style: TextStyle(color: AppTheme.textMedium, fontSize: 12)),
                ],
              ),
      ),
    );
  }

  Widget _buildDrinkingWindow() {
    final currentYear = DateTime.now().year;
    final years = List.generate(currentYear + 30 - currentYear + 1, (i) => currentYear + i);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Ventana de consumo (opcional)'),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _drinkFrom,
                decoration: const InputDecoration(
                  labelText: 'Desde',
                  prefixIcon: Icon(Icons.hourglass_top_outlined, color: AppTheme.burgundy),
                ),
                items: [
                  const DropdownMenuItem<int>(value: null, child: Text('–')),
                  ...years.map((y) => DropdownMenuItem(value: y, child: Text('$y'))),
                ],
                onChanged: (v) => setState(() => _drinkFrom = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _drinkUntil,
                decoration: const InputDecoration(
                  labelText: 'Hasta',
                  prefixIcon: Icon(Icons.hourglass_bottom_outlined, color: AppTheme.burgundy),
                ),
                items: [
                  const DropdownMenuItem<int>(value: null, child: Text('–')),
                  ...years.map((y) => DropdownMenuItem(value: y, child: Text('$y'))),
                ],
                onChanged: (v) => setState(() => _drinkUntil = v),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Tipo de vino *'),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: WineType.values.map((t) {
              final selected = _type == t;
              return GestureDetector(
                onTap: () => setState(() => _type = t),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.burgundy : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: selected ? AppTheme.burgundy : AppTheme.creamDark,
                      width: 1.5,
                    ),
                    boxShadow: selected
                        ? [BoxShadow(color: AppTheme.burgundy.withValues(alpha: 0.2), blurRadius: 6, offset: const Offset(0, 2))]
                        : [],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(t.emoji, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 6),
                      Text(t.label,
                          style: TextStyle(
                            color: selected ? Colors.white : AppTheme.textDark,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          )),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildYearPicker() {
    final currentYear = DateTime.now().year;
    final years = List.generate(currentYear - 1950 + 1, (i) => currentYear - i);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Añada *'),
        DropdownButtonFormField<int>(
          initialValue: _year,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.calendar_today_outlined, color: AppTheme.burgundy),
          ),
          items: years.map((y) => DropdownMenuItem(value: y, child: Text('$y'))).toList(),
          onChanged: (v) => setState(() => _year = v!),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textDark, fontSize: 14)),
      );
}
