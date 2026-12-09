import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/app_theme.dart';
import 'auth_controller.dart';

/// Pide el código de 6 dígitos que el backend mandó al correo del usuario.
/// Se muestra después de crear la cuenta y en cada inicio de sesión hasta
/// que el correo quede verificado.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _codeController = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      setState(() => _error = 'Escribe el código de 6 dígitos.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final error = await ref
        .read(authControllerProvider.notifier)
        .verifyEmail(code);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  Future<void> _resend() async {
    setState(() {
      _error = null;
      _info = null;
    });
    final error = await ref
        .read(authControllerProvider.notifier)
        .resendVerification();
    if (!mounted) return;
    setState(() {
      _error = error;
      _info = error == null ? 'Te mandamos un código nuevo.' : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final email = ref.watch(authControllerProvider).user?.email ?? '';

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 48),
              Icon(
                Icons.mark_email_unread_outlined,
                size: 48,
                color: c.textPrimary,
              ),
              const SizedBox(height: 16),
              Text(
                'Verifica tu correo',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Escribe el código de 6 dígitos que mandamos a $email. '
                'Revisa también la carpeta de spam.',
                style: TextStyle(color: c.textSecondary, fontSize: 16),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onSubmitted: (_) => _verify(),
                style: const TextStyle(
                  fontSize: 28,
                  letterSpacing: 10,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  hintText: '000000',
                  counterText: '',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 14),
                ),
              ],
              if (_info != null) ...[
                const SizedBox(height: 16),
                Text(_info!, style: TextStyle(color: c.textSecondary)),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _busy ? null : _verify,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Verificar'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _resend,
                child: const Text('Reenviar código'),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).logout(),
                child: Text(
                  'Usar otra cuenta',
                  style: TextStyle(color: c.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
