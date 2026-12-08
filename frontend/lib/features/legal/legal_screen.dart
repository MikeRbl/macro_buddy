import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/config/api_config.dart';
import '../../theme/app_theme.dart';

/// Versión de los documentos legales que acepta el usuario al registrarse.
/// Debe coincidir con `LEGAL_VERSION` en `backend/lib/legal.ts`; si no, el
/// registro responde 400 y pide actualizar la app.
const kLegalVersion = '2026-12-08';

enum LegalDocKind {
  privacy('privacidad', 'Aviso de privacidad'),
  terms('terminos', 'Términos y condiciones');

  const LegalDocKind(this.slug, this.label);
  final String slug;
  final String label;
}

void openLegalDoc(BuildContext context, LegalDocKind kind) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => LegalScreen(kind: kind)));
}

/// Muestra el Aviso de privacidad o los Términos. El texto vive en el
/// backend (una sola fuente, también publicada en /privacidad y /terminos).
class LegalScreen extends ConsumerStatefulWidget {
  const LegalScreen({super.key, required this.kind});

  final LegalDocKind kind;

  @override
  ConsumerState<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends ConsumerState<LegalScreen> {
  late Future<Map<String, dynamic>> _doc = _load();

  Future<Map<String, dynamic>> _load() =>
      ref.read(apiClientProvider).getLegalDoc(widget.kind.slug);

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.kind.label)),
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: _doc,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final doc = snap.data;
            if (doc == null) {
              return _ErrorView(
                message: snap.error?.toString() ?? 'No se pudo cargar.',
                url: '${ApiConfig.baseUrl}/${widget.kind.slug}',
                onRetry: () => setState(() => _doc = _load()),
              );
            }
            return _DocView(doc: doc, colors: c, slug: widget.kind.slug);
          },
        ),
      ),
    );
  }
}

class _DocView extends StatelessWidget {
  const _DocView({required this.doc, required this.colors, required this.slug});

  final Map<String, dynamic> doc;
  final ThemeColors colors;
  final String slug;

  @override
  Widget build(BuildContext context) {
    final c = colors;
    final body = TextStyle(color: c.textSecondary, fontSize: 14, height: 1.5);
    final draftNotice = doc['draftNotice'] as String?;
    final sections = (doc['sections'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();

    final children = <Widget>[
      if (draftNotice != null)
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.warningAmber.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.warningAmber),
          ),
          child: Text(
            draftNotice,
            style: const TextStyle(color: AppColors.warningAmber, fontSize: 13),
          ),
        ),
      Text(
        doc['title'] as String? ?? '',
        style: TextStyle(
          color: c.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Última actualización: ${doc['updated']} · Versión ${doc['version']}',
        style: TextStyle(color: c.textSecondary, fontSize: 12),
      ),
      const SizedBox(height: 12),
      Text(doc['intro'] as String? ?? '', style: body),
    ];

    for (final s in sections) {
      children
        ..add(const SizedBox(height: 20))
        ..add(
          Text(
            s['title'] as String? ?? '',
            style: TextStyle(
              color: c.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        )
        ..add(const SizedBox(height: 8));
      for (final b in s['blocks'] as List<dynamic>? ?? const []) {
        if (b is String) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(b, style: body),
            ),
          );
        } else if (b is Map<String, dynamic>) {
          for (final item in (b['list'] as List<dynamic>? ?? const [])) {
            children.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('•  ', style: body),
                    Expanded(child: Text('$item', style: body)),
                  ],
                ),
              ),
            );
          }
        }
      }
    }

    children
      ..add(const SizedBox(height: 24))
      ..add(Text('Versión web:', style: body))
      ..add(
        SelectableText(
          '${ApiConfig.baseUrl}/$slug',
          style: const TextStyle(color: AppColors.secondaryCyan, fontSize: 14),
        ),
      );

    return ListView(
      padding: const EdgeInsets.all(AppColors.screenPadding),
      children: children,
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.url,
    required this.onRetry,
  });

  final String message;
  final String url;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppColors.screenPadding),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.textSecondary),
          ),
          const SizedBox(height: 8),
          SelectableText(
            url,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.secondaryCyan),
          ),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
