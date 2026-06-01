import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../data/storage_service.dart';
import '../data/wine_data.dart';
import '../models/tasting_note.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';

class AddTastingNoteScreen extends StatefulWidget {
  final Wine wine;
  final TastingNote? existingNote;

  const AddTastingNoteScreen({super.key, required this.wine, this.existingNote});

  @override
  State<AddTastingNoteScreen> createState() => _AddTastingNoteScreenState();
}

class _AddTastingNoteScreenState extends State<AddTastingNoteScreen> {
  final _storage = StorageService();
  final _notesCtrl = TextEditingController();
  final _foodCtrl = TextEditingController();
  double _rating = 3.0;
  String _occasion = WineData.occasions.first;
  final Set<String> _selectedFlavors = {};
  bool _saving = false;

  bool get _isEditing => widget.existingNote != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final note = widget.existingNote!;
      _rating = note.rating;
      _occasion = note.occasion;
      _selectedFlavors.addAll(note.flavors);
      _notesCtrl.text = note.notes;
      _foodCtrl.text = note.companionFood ?? '';
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _foodCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_notesCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor escribe tus notas de cata'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final note = TastingNote(
      id: _isEditing ? widget.existingNote!.id : _storage.newNoteId(),
      wineId: widget.wine.id,
      wineName: widget.wine.name,
      winery: widget.wine.winery,
      wineYear: widget.wine.year,
      date: _isEditing ? widget.existingNote!.date : DateTime.now(),
      rating: _rating,
      notes: _notesCtrl.text.trim(),
      flavors: _selectedFlavors.toList(),
      occasion: _occasion,
      companionFood:
          _foodCtrl.text.trim().isNotEmpty ? _foodCtrl.text.trim() : null,
    );

    try {
      if (_isEditing) {
        await _storage.updateNote(note);
      } else {
        await _storage.addNote(note);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Nota actualizada' : 'Nota de cata guardada'),
            backgroundColor: AppTheme.burgundy,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al guardar. Comprueba tu conexión.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar nota de cata' : 'Nueva Nota de Cata'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Guardar',
                    style: TextStyle(
                        color: AppTheme.goldLight,
                        fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWineHeader(),
            const SizedBox(height: 24),
            _buildRatingSection(),
            const SizedBox(height: 24),
            _buildOccasionSection(),
            const SizedBox(height: 24),
            _buildFlavorsSection(),
            const SizedBox(height: 24),
            _buildNotesField(),
            const SizedBox(height: 20),
            _buildFoodField(),
            const SizedBox(height: 32),
            _buildSaveButton(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildWineHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.burgundy, AppTheme.burgundyLight],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Text(widget.wine.type.emoji,
              style: const TextStyle(fontSize: 36)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.wine.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${widget.wine.winery} · ${widget.wine.year}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tu valoración',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark),
        ),
        const SizedBox(height: 12),
        Center(
          child: RatingBar.builder(
            initialRating: _rating,
            minRating: 1,
            allowHalfRating: true,
            itemCount: 5,
            itemSize: 44,
            unratedColor: AppTheme.creamDark,
            itemBuilder: (_, __) => const Icon(
              Icons.star_rounded,
              color: AppTheme.gold,
            ),
            onRatingUpdate: (r) => setState(() => _rating = r),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            _ratingLabel,
            style: const TextStyle(
              color: AppTheme.textMedium,
              fontSize: 13,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      ],
    );
  }

  String get _ratingLabel {
    if (_rating >= 4.5) return 'Excepcional';
    if (_rating >= 4.0) return 'Muy bueno';
    if (_rating >= 3.0) return 'Bueno';
    if (_rating >= 2.0) return 'Regular';
    return 'No recomendado';
  }

  Widget _buildOccasionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ocasión',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: WineData.occasions
              .map(
                (occ) => ChoiceChip(
                  label: Text(occ, style: const TextStyle(fontSize: 12)),
                  selected: _occasion == occ,
                  onSelected: (_) => setState(() => _occasion = occ),
                  selectedColor: AppTheme.burgundy,
                  labelStyle: TextStyle(
                    color:
                        _occasion == occ ? Colors.white : AppTheme.textDark,
                    fontWeight: _occasion == occ
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                  side: BorderSide.none,
                  backgroundColor: AppTheme.creamDark,
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildFlavorsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sabores detectados',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark),
        ),
        const SizedBox(height: 6),
        const Text(
          'Selecciona los que percibiste',
          style: TextStyle(fontSize: 12, color: AppTheme.textMedium),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: WineData.commonFlavors
              .map(
                (f) => FilterChip(
                  label: Text(f, style: const TextStyle(fontSize: 12)),
                  selected: _selectedFlavors.contains(f),
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _selectedFlavors.add(f);
                      } else {
                        _selectedFlavors.remove(f);
                      }
                    });
                  },
                  selectedColor: AppTheme.burgundy,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: _selectedFlavors.contains(f)
                        ? Colors.white
                        : AppTheme.textDark,
                  ),
                  side: BorderSide.none,
                  backgroundColor: AppTheme.creamDark,
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildNotesField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Notas de cata',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _notesCtrl,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Describe el color, aroma, sabor, sensación en boca...',
          ),
        ),
      ],
    );
  }

  Widget _buildFoodField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Comida acompañante (opcional)',
          style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _foodCtrl,
          decoration: const InputDecoration(
            hintText: 'Ej: Carne asada con chimichurri',
            prefixIcon:
                Icon(Icons.restaurant_outlined, color: AppTheme.burgundy),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.save_outlined),
        label: Text(
          _isEditing ? 'Guardar cambios' : 'Guardar nota de cata',
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
  }
}
