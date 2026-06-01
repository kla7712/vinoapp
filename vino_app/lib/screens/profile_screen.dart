import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../data/auth_service.dart';
import '../data/purchase_service.dart';
import 'premium_screen.dart';
import '../data/storage_service.dart';
import '../models/user.dart';
import '../models/wine.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = AuthService();
  final _storage = StorageService();

  AppUser? _user;
  int _catalogCount = 0;
  int _bottleCount = 0;
  int _notesCount = 0;
  double _avgRating = 0;
  String? _topWineName;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = await _auth.getCurrentUser();
    final catalog = await _storage.getCatalog();
    final cellar = await _storage.getCellar();
    final notes = await _storage.getNotes();
    final avg = notes.isEmpty
        ? 0.0
        : notes.map((n) => n.rating).reduce((a, b) => a + b) / notes.length;

    // Most-rated wine from catalog
    String? topWine;
    if (catalog.isNotEmpty) {
      final best = catalog.reduce((a, b) => a.rating >= b.rating ? a : b);
      topWine = best.rating >= 4.0 ? best.name : null;
    }

    setState(() {
      _user = user;
      _catalogCount = catalog.length;
      _bottleCount = cellar.fold(0, (s, w) => s + (w.cellarQuantity ?? 1));
      _notesCount = notes.length;
      _avgRating = avg;
      _topWineName = topWine;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Estás seguro que deseas salir?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar',
                style: TextStyle(color: AppTheme.textMedium)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _auth.logout();
    }
  }

  Future<void> _exportCatalog() async {
    final catalog = await _storage.getCatalog();
    if (catalog.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tu catálogo está vacío.')));
      }
      return;
    }
    final buf = StringBuffer();
    buf.writeln('🍷 Mi Catálogo VinoApp\n');
    for (final Wine w in catalog) {
      buf.writeln('${w.type.emoji} ${w.name} — ${w.winery}');
      buf.writeln('   ${w.region}, ${w.country} · ${w.year}');
      buf.writeln('   ⭐ ${w.rating.toStringAsFixed(1)}/5'
          '${w.price != null ? ' · ${w.price!.toStringAsFixed(2)} €' : ''}');
      buf.writeln();
    }
    buf.writeln('Total: ${catalog.length} vinos');
    Share.share(buf.toString(), subject: 'Mi Catálogo VinoApp');
  }

  void _openEdit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _EditProfileScreen(
          user: _user!,
          onSaved: _load,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.burgundy))
          : _user == null
              ? const Center(child: Text('No se encontró el usuario'))
              : CustomScrollView(
                  slivers: [
                    _buildAppBar(),
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          _buildStatsRow(),
                          _buildInfoSection(),
                          if (_user!.favoriteTypes.isNotEmpty)
                            _buildFavoriteTypes(),
                          if (_user!.bio != null && _user!.bio!.isNotEmpty)
                            _buildBio(),
                          _buildRatingSection(),
                          if (_topWineName != null) _buildTopWine(),
                          const SizedBox(height: 16),
                          _buildPremiumButton(),
                          const SizedBox(height: 10),
                          _buildExportButton(),
                          const SizedBox(height: 12),
                          _buildLogoutButton(),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: AppTheme.burgundy,
      actions: [
        IconButton(
          icon: const Icon(Icons.edit_outlined, color: Colors.white),
          onPressed: _openEdit,
          tooltip: 'Editar perfil',
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppTheme.burgundyDark, AppTheme.burgundy],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                _buildAvatar(),
                const SizedBox(height: 12),
                Text(
                  _user!.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Georgia',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _user!.email,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 8),
                _buildExperienceBadge(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    final initials = _user!.name.trim().split(' ').take(2).map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').join();
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.gold,
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildExperienceBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.gold,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${_user!.experience.emoji}  ${_user!.experience.label}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppTheme.burgundy.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _StatItem(
              value: '$_catalogCount', label: 'Catálogo', icon: Icons.menu_book_outlined),
          _vDivider(),
          _StatItem(
              value: '$_bottleCount',
              label: 'Botellas',
              icon: Icons.liquor_outlined),
          _vDivider(),
          _StatItem(
              value: '$_notesCount',
              label: 'Catas',
              icon: Icons.edit_note_outlined),
        ],
      ),
    );
  }

  Widget _vDivider() => Container(
      width: 1, height: 40, color: AppTheme.creamDark);

  Widget _buildInfoSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.burgundy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.calendar_today_outlined,
            label: 'Miembro desde',
            value: _formatDate(_user!.createdAt),
          ),
          const Divider(color: AppTheme.creamDark, height: 20),
          _InfoRow(
            icon: Icons.email_outlined,
            label: 'Correo',
            value: _user!.email,
          ),
        ],
      ),
    );
  }

  Widget _buildFavoriteTypes() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.burgundy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.favorite_outline,
                  size: 18, color: AppTheme.burgundy),
              SizedBox(width: 8),
              Text(
                'Vinos favoritos',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _user!.favoriteTypes
                .map(
                  (t) => Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppTheme.burgundy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppTheme.burgundy.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      t,
                      style: const TextStyle(
                        color: AppTheme.burgundy,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBio() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.burgundy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.person_outline, size: 18, color: AppTheme.burgundy),
              SizedBox(width: 8),
              Text(
                'Bio',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _user!.bio!,
            style: const TextStyle(
              color: AppTheme.textMedium,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSection() {
    if (_notesCount == 0) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.burgundy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.star_outline, size: 18, color: AppTheme.gold),
              SizedBox(width: 8),
              Text(
                'Valoración media de tus catas',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _avgRating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                  fontFamily: 'Georgia',
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RatingBarIndicator(
                    rating: _avgRating,
                    itemBuilder: (_, __) =>
                        const Icon(Icons.star_rounded, color: AppTheme.gold),
                    itemCount: 5,
                    itemSize: 22,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'sobre $_notesCount cata${_notesCount != 1 ? 's' : ''}',
                    style: const TextStyle(
                        color: AppTheme.textMedium, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopWine() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.burgundy.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_outlined, color: AppTheme.gold, size: 20),
          const SizedBox(width: 10),
          const Text(
            'Mejor valorado',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppTheme.textDark,
              fontSize: 14,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              _topWineName!,
              style: const TextStyle(
                color: AppTheme.burgundy,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumButton() {
    return ValueListenableBuilder<bool>(
      valueListenable: PurchaseService.instance.isAdsFree,
      builder: (_, adsFree, __) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: adsFree
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.gold.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Text('👑', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Text(
                      'Premium activo · Sin anuncios',
                      style: GoogleFonts.jost(
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            : ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PremiumScreen()),
                ),
                icon: const Text('👑', style: TextStyle(fontSize: 16)),
                label: Text(
                  'Quitar anuncios para siempre',
                  style: GoogleFonts.jost(fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
      ),
    );
  }

  Widget _buildExportButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: OutlinedButton.icon(
        onPressed: _exportCatalog,
        icon: const Icon(Icons.ios_share_outlined, size: 18),
        label: const Text('Exportar catálogo'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTheme.burgundy,
          side: const BorderSide(color: AppTheme.burgundy),
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: OutlinedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout, size: 18),
        label: const Text('Cerrar sesión'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red[700],
          side: BorderSide(color: Colors.red.shade300),
          minimumSize: const Size(double.infinity, 48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
    ];
    return '${date.day} de ${months[date.month - 1]} de ${date.year}';
  }
}

// ── Edit Profile Screen ────────────────────────────────────────────────────

class _EditProfileScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback onSaved;

  const _EditProfileScreen({required this.user, required this.onSaved});

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _auth = AuthService();
  late final _nameCtrl = TextEditingController(text: widget.user.name);
  late final _bioCtrl = TextEditingController(text: widget.user.bio ?? '');
  final _currentPwdCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();
  late WineExperience _experience = widget.user.experience;
  late final Set<String> _favoriteTypes =
      widget.user.favoriteTypes.toSet();
  bool _loading = false;
  bool _changePassword = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  String? _errorMessage;

  static const _wineTypes = [
    ('Tinto', '🍷'), ('Blanco', '🥂'), ('Rosado', '🌸'),
    ('Espumoso', '✨'), ('Dulce', '🍯'),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    _currentPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final result = await _auth.updateProfile(
      userId: widget.user.id,
      name: _nameCtrl.text,
      experience: _experience,
      favoriteTypes: _favoriteTypes.toList(),
      bio: _bioCtrl.text,
      newPassword: _changePassword && _newPwdCtrl.text.isNotEmpty
          ? _newPwdCtrl.text
          : null,
      currentPassword:
          _changePassword ? _currentPwdCtrl.text : null,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.ok) {
      widget.onSaved();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil actualizado'),
          backgroundColor: AppTheme.burgundy,
        ),
      );
    } else {
      setState(() => _errorMessage = result.errorMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar perfil'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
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
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label('Nombre'),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person_outline,
                      color: AppTheme.burgundy),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Ingresa tu nombre'
                    : null,
              ),
              const SizedBox(height: 20),
              _label('Nivel de experiencia'),
              const SizedBox(height: 8),
              ...WineExperience.values.map((exp) => GestureDetector(
                    onTap: () => setState(() => _experience = exp),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: _experience == exp
                            ? AppTheme.burgundy.withValues(alpha: 0.08)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _experience == exp
                              ? AppTheme.burgundy
                              : AppTheme.creamDark,
                          width: _experience == exp ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(exp.emoji,
                              style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 12),
                          Text(
                            exp.label,
                            style: TextStyle(
                              color: _experience == exp
                                  ? AppTheme.burgundy
                                  : AppTheme.textDark,
                              fontWeight: _experience == exp
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                            ),
                          ),
                          const Spacer(),
                          if (_experience == exp)
                            const Icon(Icons.check_circle,
                                color: AppTheme.burgundy, size: 18),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 20),
              _label('Tipos favoritos'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _wineTypes.map((t) {
                  final sel = _favoriteTypes.contains(t.$1);
                  return GestureDetector(
                    onTap: () => setState(() {
                      if (sel) {
                        _favoriteTypes.remove(t.$1);
                      } else {
                        _favoriteTypes.add(t.$1);
                      }
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: sel ? AppTheme.burgundy : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: sel ? AppTheme.burgundy : AppTheme.creamDark,
                        ),
                      ),
                      child: Text(
                        '${t.$2}  ${t.$1}',
                        style: TextStyle(
                          color: sel ? Colors.white : AppTheme.textDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              _label('Bio'),
              TextFormField(
                controller: _bioCtrl,
                maxLines: 3,
                maxLength: 150,
                decoration: const InputDecoration(
                    hintText: 'Cuéntanos sobre ti...'),
              ),
              const SizedBox(height: 8),
              _buildPasswordSection(),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline,
                          color: Colors.red.shade700, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                              color: Colors.red.shade700, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  child: const Text('Guardar cambios',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _label('Cambiar contraseña'),
            const Spacer(),
            Switch(
              value: _changePassword,
              onChanged: (v) => setState(() => _changePassword = v),
              activeThumbColor: AppTheme.burgundy,
            ),
          ],
        ),
        if (_changePassword) ...[
          const SizedBox(height: 8),
          TextFormField(
            controller: _currentPwdCtrl,
            obscureText: _obscureCurrent,
            decoration: InputDecoration(
              hintText: 'Contraseña actual',
              prefixIcon:
                  const Icon(Icons.lock_outline, color: AppTheme.burgundy),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureCurrent
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppTheme.textMedium,
                ),
                onPressed: () =>
                    setState(() => _obscureCurrent = !_obscureCurrent),
              ),
            ),
            validator: (v) {
              if (_changePassword && (v == null || v.isEmpty)) {
                return 'Ingresa tu contraseña actual';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _newPwdCtrl,
            obscureText: _obscureNew,
            decoration: InputDecoration(
              hintText: 'Nueva contraseña (mínimo 6 caracteres)',
              prefixIcon: const Icon(Icons.lock_reset_outlined,
                  color: AppTheme.burgundy),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNew
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppTheme.textMedium,
                ),
                onPressed: () =>
                    setState(() => _obscureNew = !_obscureNew),
              ),
            ),
            validator: (v) {
              if (_changePassword) {
                if (v == null || v.isEmpty) {
                  return 'Ingresa la nueva contraseña';
                }
                if (v.length < 6) return 'Mínimo 6 caracteres';
              }
              return null;
            },
          ),
        ],
      ],
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppTheme.textDark,
            fontSize: 14,
          ),
        ),
      );
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _StatItem(
      {required this.value, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.burgundy, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        Text(label,
            style: const TextStyle(
                fontSize: 12, color: AppTheme.textMedium)),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.burgundy),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(color: AppTheme.textMedium, fontSize: 13),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.textDark,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
