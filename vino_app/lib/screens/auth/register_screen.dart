import 'package:flutter/material.dart';
import '../../data/auth_service.dart';
import '../../models/user.dart';
import '../../theme/app_theme.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _auth = AuthService();

  int _step = 0;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorMessage;
  WineExperience _experience = WineExperience.aficionado;
  final Set<String> _favoriteTypes = {};

  static const _wineTypes = [
    ('Tinto', '🍷', 'Tinto'),
    ('Blanco', '🥂', 'Blanco'),
    ('Rosado', '🌸', 'Rosado'),
    ('Espumoso', '✨', 'Espumoso'),
    ('Dulce', '🍯', 'Dulce'),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final result = await _auth.register(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
      experience: _experience,
      favoriteTypes: _favoriteTypes.toList(),
      bio: _bioCtrl.text,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.ok) {
      // Volver al root para que AuthGate muestre MainNavigation
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      setState(() => _errorMessage = result.errorMessage);
    }
  }

  void _nextStep() {
    if (_step == 0 && !_formKey.currentState!.validate()) return;
    setState(() {
      _errorMessage = null;
      _step++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildProgressBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: _step == 0 ? _buildStep1() : _buildStep2(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 24, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                color: AppTheme.burgundy, size: 20),
            onPressed: () {
              if (_step > 0) {
                setState(() => _step--);
              } else {
                Navigator.pop(context);
              }
            },
          ),
          const Spacer(),
          Text(
            'Paso ${_step + 1} de 2',
            style: const TextStyle(color: AppTheme.textMedium, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: (_step + 1) / 2,
          backgroundColor: AppTheme.creamDark,
          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.burgundy),
          minHeight: 5,
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepTitle(
            '¡Bienvenido a VinoApp! 🍷',
            'Crea tu cuenta para guardar tus vinos y catas',
          ),
          const SizedBox(height: 28),
          _buildLabel('Nombre completo'),
          TextFormField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'Juan García',
              prefixIcon:
                  Icon(Icons.person_outline, color: AppTheme.burgundy),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Ingresa tu nombre';
              if (v.trim().length < 2) return 'Nombre muy corto';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildLabel('Correo electrónico'),
          TextFormField(
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'tu@correo.com',
              prefixIcon:
                  Icon(Icons.email_outlined, color: AppTheme.burgundy),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Ingresa tu correo';
              if (!v.contains('@') || !v.contains('.')) {
                return 'Ingresa un correo válido';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildLabel('Contraseña'),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Mínimo 6 caracteres',
              prefixIcon:
                  const Icon(Icons.lock_outline, color: AppTheme.burgundy),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppTheme.textMedium,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Ingresa una contraseña';
              if (v.length < 6) return 'Mínimo 6 caracteres';
              return null;
            },
          ),
          const SizedBox(height: 16),
          _buildLabel('Confirmar contraseña'),
          TextFormField(
            controller: _confirmCtrl,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _nextStep(),
            decoration: InputDecoration(
              hintText: '••••••••',
              prefixIcon:
                  const Icon(Icons.lock_outline, color: AppTheme.burgundy),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppTheme.textMedium,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Confirma tu contraseña';
              if (v != _passwordCtrl.text) return 'Las contraseñas no coinciden';
              return null;
            },
          ),
          const SizedBox(height: 28),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _nextStep,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Continuar',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('¿Ya tienes cuenta? ',
                  style:
                      TextStyle(color: AppTheme.textMedium, fontSize: 14)),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Text(
                  'Iniciar sesión',
                  style: TextStyle(
                    color: AppTheme.burgundy,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStepTitle(
          'Tu perfil de vino 🍇',
          'Cuéntanos sobre tus preferencias',
        ),
        const SizedBox(height: 28),
        _buildLabel('¿Cuánta experiencia tienes con el vino?'),
        const SizedBox(height: 10),
        ...WineExperience.values.map((exp) => _buildExperienceTile(exp)),
        const SizedBox(height: 24),
        _buildLabel('Tipos de vino favoritos (opcional)'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _wineTypes.map((t) {
            final selected = _favoriteTypes.contains(t.$3);
            return GestureDetector(
              onTap: () => setState(() {
                if (selected) {
                  _favoriteTypes.remove(t.$3);
                } else {
                  _favoriteTypes.add(t.$3);
                }
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? AppTheme.burgundy : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: selected
                        ? AppTheme.burgundy
                        : AppTheme.creamDark,
                    width: 1.5,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppTheme.burgundy.withValues(alpha: 0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          )
                        ]
                      : [],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t.$2, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 6),
                    Text(
                      t.$1,
                      style: TextStyle(
                        color: selected ? Colors.white : AppTheme.textDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
        _buildLabel('Bio (opcional)'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _bioCtrl,
          maxLines: 3,
          maxLength: 150,
          decoration: const InputDecoration(
            hintText: 'Cuéntanos un poco sobre ti y tu pasión por el vino...',
          ),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 8),
          _buildError(),
        ],
        const SizedBox(height: 8),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _loading ? null : _register,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text(
                    'Crear mi cuenta',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppTheme.textDark,
            fontFamily: 'Georgia',
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(color: AppTheme.textMedium, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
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

  Widget _buildExperienceTile(WineExperience exp) {
    final selected = _experience == exp;
    return GestureDetector(
      onTap: () => setState(() => _experience = exp),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppTheme.burgundy.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.burgundy : AppTheme.creamDark,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(exp.emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Text(
              exp.label,
              style: TextStyle(
                fontWeight:
                    selected ? FontWeight.w700 : FontWeight.normal,
                color: selected ? AppTheme.burgundy : AppTheme.textDark,
                fontSize: 15,
              ),
            ),
            const Spacer(),
            if (selected)
              const Icon(Icons.check_circle,
                  color: AppTheme.burgundy, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
