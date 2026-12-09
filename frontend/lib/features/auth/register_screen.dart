import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/utils/password_policy.dart';
import '../../theme/app_theme.dart';
import '../legal/legal_screen.dart';
import 'auth_controller.dart';
import 'body_data_screen.dart';
import 'google_auth.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _pageController = PageController();
  int _step = 0;

  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _bodyFatController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  static const _genders = [
    (label: 'Masculino', value: 'male'),
    (label: 'Femenino', value: 'female'),
    (label: 'Otro', value: 'other'),
  ];
  String? _gender;

  // Ambas casillas son obligatorias: Términos + Aviso de privacidad, y
  // consentimiento expreso para datos sensibles de salud (LFPDPPP).
  bool _acceptedLegal = false;
  bool _healthConsent = false;

  String? _formError;
  bool _checkingAvailability = false;

  @override
  void initState() {
    super.initState();
    // Redibuja la lista de requisitos mientras se escribe la contraseña.
    _passwordController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _bodyFatController.dispose();
    super.dispose();
  }

  bool _validateStep1() {
    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    String? error;
    if (name.isEmpty ||
        username.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      error = 'Completa todos los campos para continuar.';
    } else if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      error =
          'Escribe un correo válido: te mandaremos un código para '
          'verificarlo.';
    } else if (username.length < 3) {
      error = 'El nombre de usuario debe tener al menos 3 caracteres.';
    } else if (password != confirmPassword) {
      error = 'Las contraseñas no coinciden.';
    } else {
      error = passwordPolicyError(password, username: username, email: email);
    }

    setState(() => _formError = error);
    return error == null;
  }

  Future<void> _goToStep2() async {
    if (_checkingAvailability || !_validateStep1()) return;
    FocusScope.of(context).unfocus();
    ref.read(authControllerProvider.notifier).clearError();
    setState(() => _checkingAvailability = true);
    String? taken;
    try {
      taken = await ref
          .read(apiClientProvider)
          .checkAvailability(
            username: _usernameController.text.trim(),
            email: _emailController.text.trim(),
          );
    } on ApiException catch (e) {
      taken = e.message;
    } catch (_) {
      taken = 'Ocurrió un error inesperado. Intenta de nuevo.';
    }
    if (!mounted) return;
    setState(() {
      _checkingAvailability = false;
      _formError = taken;
    });
    if (taken != null) return;
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _goBack() {
    if (_step == 1) {
      setState(() => _step = 0);
      _pageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    } else {
      ref.read(authControllerProvider.notifier).clearError();
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _submitRegistration() async {
    FocusScope.of(context).unfocus();
    if (!_acceptedLegal || !_healthConsent) {
      setState(
        () => _formError =
            'Para crear tu cuenta acepta los Términos, el Aviso de '
            'privacidad y el tratamiento de tus datos de salud.',
      );
      return;
    }
    final weight = parseDecimal(_weightController.text);
    final height = parseDecimal(_heightController.text);
    final bodyFat = parseDecimal(_bodyFatController.text);
    final error = validateBodyData(
      weight: weight,
      height: height,
      bodyFatText: _bodyFatController.text.trim(),
      bodyFat: bodyFat,
    );
    setState(() => _formError = error);
    if (error != null) return;

    await ref
        .read(authControllerProvider.notifier)
        .register(
          fullName: _nameController.text.trim(),
          username: _usernameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          weight: weight,
          height: height,
          bodyFat: bodyFat,
          gender: _gender,
          acceptedLegalVersion: kLegalVersion,
          sensitiveDataConsent: _healthConsent,
        );

    if (ref.read(authControllerProvider).isAuthenticated) {
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final authState = ref.watch(authControllerProvider);
    final error = _formError ?? authState.error;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: _goBack,
                        icon: Icon(
                          Icons.arrow_back_ios_new,
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      'Paso ${_step + 1} de 2',
                      style: TextStyle(color: c.textSecondary, fontSize: 14),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (page) => setState(() => _step = page),
                  children: [
                    _buildStep1(context, error),
                    _buildStep2(context, error),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(BuildContext context, String? error) {
    final c = ThemeColors.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          Text(
            'Crea tu cuenta',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Únete a Macrobuddy para registrar tu progreso.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: c.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: 'Nombre'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _usernameController,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            decoration: const InputDecoration(hintText: 'Nombre de usuario'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            decoration: const InputDecoration(hintText: 'Correo electrónico'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              hintText: 'Contraseña',
              suffixIcon: IconButton(
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword ? Icons.visibility : Icons.visibility_off,
                  color: c.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmPasswordController,
            obscureText: _obscureConfirmPassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _goToStep2(),
            decoration: InputDecoration(
              hintText: 'Confirmar contraseña',
              suffixIcon: IconButton(
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility
                      : Icons.visibility_off,
                  color: c.textSecondary,
                ),
              ),
            ),
          ),
          if (_passwordController.text.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final r in passwordRequirements(_passwordController.text))
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      r.ok ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 16,
                      color: r.ok ? AppColors.successGreen : c.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      r.label,
                      style: TextStyle(
                        color: r.ok ? c.textPrimary : c.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(
              error,
              style: const TextStyle(color: AppColors.danger, fontSize: 14),
            ),
          ],
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _checkingAvailability ? null : _goToStep2,
            child: _checkingAvailability
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Siguiente'),
          ),
          const GoogleSignInButton(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildStep2(BuildContext context, String? error) {
    final c = ThemeColors.of(context);
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          Text(
            'Conozcámonos un poco',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Peso y estatura nos ayudan a calcular tus metas. La grasa corporal es opcional.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: c.textSecondary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            'Género',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _genders.map((gender) {
              final selected = _gender == gender.value;
              return GestureDetector(
                onTap: () => setState(() => _gender = gender.value),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: c.input,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected ? c.textPrimary : c.input,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    gender.label,
                    style: TextStyle(
                      color: selected ? c.textPrimary : c.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _weightController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: const InputDecoration(
                    hintText: 'Peso',
                    suffixText: 'kg',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _heightController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: const InputDecoration(
                    hintText: 'Estatura',
                    suffixText: 'cm',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bodyFatController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: const InputDecoration(
              hintText: 'Grasa corporal (opcional)',
              suffixText: '%',
            ),
          ),
          const SizedBox(height: 24),
          _ConsentTile(
            value: _acceptedLegal,
            onChanged: (v) => setState(() => _acceptedLegal = v),
            text:
                'Soy mayor de 18 años y acepto los Términos y condiciones y '
                'el Aviso de privacidad. Entiendo que MacroBuddy no es un '
                'profesional de la salud y no verifica a los entrenadores.',
            links: [
              (
                label: 'Términos',
                onTap: () => openLegalDoc(context, LegalDocKind.terms),
              ),
              (
                label: 'Aviso de privacidad',
                onTap: () => openLegalDoc(context, LegalDocKind.privacy),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _ConsentTile(
            value: _healthConsent,
            onChanged: (v) => setState(() => _healthConsent = v),
            text:
                'Doy mi consentimiento expreso para el tratamiento de mis '
                'datos de salud (peso, estatura, grasa corporal, alimentación '
                'y actividad física) según el Aviso de privacidad.',
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(
              error,
              style: const TextStyle(color: AppColors.danger, fontSize: 14),
            ),
          ],
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: isLoading ? null : _submitRegistration,
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text('Crear Cuenta y Comenzar'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Casilla de aceptación con texto y enlaces a los documentos legales.
class _ConsentTile extends StatelessWidget {
  const _ConsentTile({
    required this.value,
    required this.onChanged,
    required this.text,
    this.links = const [],
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String text;
  final List<({String label, VoidCallback onTap})> links;

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => onChanged(!value),
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    text,
                    style: TextStyle(
                      color: c.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              if (links.isNotEmpty)
                Wrap(
                  spacing: 4,
                  children: [
                    for (final l in links)
                      TextButton(
                        onPressed: l.onTap,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          minimumSize: const Size(0, 36),
                          foregroundColor: AppColors.secondaryCyan,
                        ),
                        child: Text('Leer ${l.label}'),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
