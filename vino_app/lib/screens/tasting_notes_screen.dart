import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/storage_service.dart';
import '../models/tasting_note.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';
import '../widgets/ad_banner.dart';
import '../widgets/empty_state.dart';
import 'add_tasting_note_screen.dart';

class TastingNotesScreen extends StatefulWidget {
  const TastingNotesScreen({super.key});

  @override
  State<TastingNotesScreen> createState() => _TastingNotesScreenState();
}

class _TastingNotesScreenState extends State<TastingNotesScreen> {
  final _storage = StorageService();
  List<TastingNote> _notes = [];
  bool _loading = true;
  String _search = '';
  StreamSubscription<List<TastingNote>>? _sub;
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _sub = _storage.notesStream().listen(
      (notes) {
        if (mounted) setState(() { _notes = notes; _loading = false; });
      },
      onError: (_) {
        if (mounted) setState(() => _loading = false);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _searchDebounce?.cancel();
    super.dispose();
  }

  List<TastingNote> get _filtered {
    if (_search.isEmpty) return _notes;
    final q = _search.toLowerCase();
    return _notes.where((n) =>
        n.wineName.toLowerCase().contains(q) ||
        n.winery.toLowerCase().contains(q) ||
        n.notes.toLowerCase().contains(q) ||
        n.occasion.toLowerCase().contains(q)).toList();
  }

  Future<void> _deleteNote(TastingNote note) async {
    await _storage.deleteNote(note.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Nota de "${note.wineName}" eliminada'),
      backgroundColor: AppTheme.textMedium,
      duration: const Duration(seconds: 5),
      action: SnackBarAction(
        label: 'Deshacer',
        textColor: AppTheme.goldLight,
        onPressed: () => _storage.addNote(note),
      ),
    ));
  }

  Future<void> _editNote(TastingNote note) async {
    try {
      final catalog = await _storage.getCatalog();
      final wine = catalog.firstWhere(
        (w) => w.id == note.wineId,
        orElse: () => Wine(
          id: note.wineId,
          name: note.wineName,
          winery: note.winery,
          region: '',
          country: '',
          type: WineType.tinto,
          year: note.wineYear,
          rating: note.rating,
          description: '',
          grapes: [],
          pairings: [],
          aromas: [],
        ),
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AddTastingNoteScreen(wine: wine, existingNote: note),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo abrir la nota.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Scaffold(
      appBar: AppBar(title: const Text('Notas de Cata')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.burgundy))
          : Column(
              children: [
                _buildSearchBar(),
                const AdBanner(),
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmpty()
                      : RefreshIndicator(
                          color: AppTheme.burgundy,
                          onRefresh: () => _storage.forceRefreshNotes().catchError((_) {}),
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                            itemCount: filtered.length,
                            itemBuilder: (ctx, i) => _buildNoteCard(filtered[i]),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextField(
        onChanged: (v) {
          _searchDebounce?.cancel();
          _searchDebounce = Timer(const Duration(milliseconds: 300),
              () { if (mounted) setState(() => _search = v); });
        },
        decoration: InputDecoration(
          hintText: 'Buscar por vino, bodega, notas...',
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: AppTheme.burgundy),
          suffixIcon: _search.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () => setState(() => _search = ''),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildEmpty() => AppEmptyState(
        emoji: _search.isNotEmpty ? '🔍' : '📝',
        title: _search.isNotEmpty ? 'Sin resultados' : 'Sin notas de cata',
        subtitle: _search.isNotEmpty
            ? 'Prueba con otros términos de búsqueda'
            : 'Abre cualquier vino y registra tu experiencia de cata',
      );

  Widget _buildNoteCard(TastingNote note) {
    return Dismissible(
      key: Key(note.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red[700],
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) async {
        await _deleteNote(note);
        return false;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.burgundy.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: _buildRatingBadge(note.rating),
          title: Text(
            note.wineName,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppTheme.textDark,
            ),
          ),
          subtitle: Text(
            '${note.winery} · ${note.wineYear}',
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textMedium,
              fontStyle: FontStyle.italic,
            ),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                DateFormat('dd MMM yyyy', 'es').format(note.date),
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textMedium),
              ),
              const SizedBox(height: 4),
              Text(
                note.occasion,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.burgundy,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          children: [
            const Divider(color: AppTheme.creamDark),
            const SizedBox(height: 4),
            _buildNoteDetail(note),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _editNote(note),
                icon: const Icon(Icons.edit_outlined,
                    size: 16, color: AppTheme.burgundy),
                label: const Text('Editar nota',
                    style: TextStyle(
                        color: AppTheme.burgundy,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingBadge(double rating) {
    return Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(
        color: AppTheme.burgundy,
        shape: BoxShape.circle,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const Icon(Icons.star_rounded, color: AppTheme.goldLight, size: 11),
        ],
      ),
    );
  }

  Widget _buildNoteDetail(TastingNote note) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (note.notes.isNotEmpty) ...[
          const Text(
            'Mis notas',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
                fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            note.notes,
            style: const TextStyle(
                color: AppTheme.textMedium, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 12),
        ],
        if (note.flavors.isNotEmpty) ...[
          const Text(
            'Sabores',
            style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.textDark,
                fontSize: 13),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: note.flavors
                .map(
                  (f) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.creamDark,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      f,
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textMedium),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
        ],
        if (note.companionFood != null) ...[
          Row(
            children: [
              const Icon(Icons.restaurant_outlined,
                  size: 14, color: AppTheme.burgundy),
              const SizedBox(width: 6),
              const Text(
                'Maridado con: ',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                    fontSize: 13),
              ),
              Expanded(
                child: Text(
                  note.companionFood!,
                  style: const TextStyle(
                      color: AppTheme.textMedium, fontSize: 13),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
