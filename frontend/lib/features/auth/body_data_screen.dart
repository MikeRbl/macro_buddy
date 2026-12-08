import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/app_theme.dart';
import 'auth_controller.dart';

/// Validación compartida con el registro. Devuelve el error o `null`.
String? validateBodyData({
  required double? weight,
  required double? height,
  required String bodyFatText,
  required double? bodyFat,
}) {
  if (weight == null || height == null) {
    return 'Escribe tu peso y tu estatura para calcular tus metas.';
  }
  if (weight < 20 || weight > 400)
    return 'El peso debe estar entre 20 y 400 kg.';
  if (height < 80 || height > 260) {
    return 'La estatura debe estar entre 80 y 260 cm.';
  }
  if (bodyFatText.isNotEmpty &&
      (bodyFat == null || bodyFat < 2 || bodyFat > 70)) {
    return 'La grasa corporal debe estar entre 2 y 70 %.';
  }
  return null;
}

double? parseDecimal(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// Paso del onboarding para cuentas sin peso o estatura (p. ej. las que se
/// crean con Google): peso y estatura obligatorios, grasa corporal opcional.
class BodyDataScreen extends ConsumerStatefulWidget {
  const BodyDataScreen({super.key});

  @override
  ConsumerState<BodyDataScreen> createState() => _BodyDataScreenState();
}

class _BodyDataScreenState extends ConsumerState<BodyDataScreen> {
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _bodyFat = TextEditingController();
  String? _gender;
  bool _busy = false;
  String? _error;

  static const _genders = [
    (label: 'Masculino', value: 'male'),
    (label: 'Femenino', value: 'female'),
    (label: 'Otro', value: 'other'),
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    _gender = user?.gender;
    if (user?.weight != null) _weight.text = _fmt(user!.weight!);
    if (user?.height != null) _height.text = _fmt(user!.height!);
    if (user?.bodyFat != null) _bodyFat.text = _fmt(user!.bodyFat!);
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  @override
  void dispose() {
    _weight.dispose();
    _height.dispose();
    _bodyFat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final weight = parseDecimal(_weight.text);
    final height = parseDecimal(_height.text);
    final bodyFat = parseDecimal(_bodyFat.text);
    final error = validateBodyData(
      weight: weight,
      height: height,
      bodyFatText: _bodyFat.text.trim(),
      bodyFat: bodyFat,
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final user = ref.read(authControllerProvider).user!;
    final saveError = await ref
        .read(authControllerProvider.notifier)
        .updateProfile(
          fullName: user.fullName ?? '',
          username: user.username,
          weight: weight,
          height: height,
          bodyFat: bodyFat,
          gender: _gender,
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = saveError;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    final numberFormat = [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
    ];
    const numberKeyboard = TextInputType.numberWithOptions(decimal: true);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              Text(
                'Tus datos corporales',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: c.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 28,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Los usamos para calcular tus metas. Puedes cambiarlos '
                'cuando quieras desde tu perfil.',
                style: TextStyle(color: c.textSecondary, fontSize: 16),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final g in _genders)
                    ChoiceChip(
                      label: Text(g.label),
                      selected: _gender == g.value,
                      onSelected: (_) => setState(() => _gender = g.value),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weight,
                      keyboardType: numberKeyboard,
                      inputFormatters: numberFormat,
                      decoration: const InputDecoration(
                        hintText: 'Peso',
                        suffixText: 'kg',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _height,
                      keyboardType: numberKeyboard,
                      inputFormatters: numberFormat,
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
                controller: _bodyFat,
                keyboardType: numberKeyboard,
                inputFormatters: numberFormat,
                onSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  hintText: 'Grasa corporal (opcional)',
                  suffixText: '%',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 14),
                ),
              ],
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Continuar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
