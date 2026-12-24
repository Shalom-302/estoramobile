import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/admin_entities.dart';
import '../../domain/usecases/admin_usecases.dart';
import '../providers/admin_providers.dart';

/// Affiche un justificatif IMAGE en plein écran (zoom au pincement).
///
/// Le fichier est téléchargé par une route authentifiée et gardé en
/// mémoire uniquement : rien n'est écrit sur l'appareil.
class DocumentViewerScreen extends ConsumerStatefulWidget {
  const DocumentViewerScreen({
    super.key,
    required this.propertyId,
    required this.document,
  });

  final int propertyId;
  final PropertyDocumentInfo document;

  @override
  ConsumerState<DocumentViewerScreen> createState() =>
      _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends ConsumerState<DocumentViewerScreen> {
  late Future<DocumentContent> _content;

  @override
  void initState() {
    super.initState();
    _content = _load();
  }

  Future<DocumentContent> _load() async {
    final result = await ref.read(downloadDocumentUseCaseProvider).call(
          DownloadDocumentParams(
            propertyId: widget.propertyId,
            documentId: widget.document.id,
          ),
        );
    return result.match((failure) => throw failure, (content) => content);
  }

  void _retry() => setState(() => _content = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.document.typeLabel,
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: FutureBuilder<DocumentContent>(
        future: _content,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingSpinner();
          }
          final content = snapshot.data;
          if (snapshot.hasError || content == null) {
            return ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: ErrorView(
                error: snapshot.error ?? 'erreur',
                onRetry: _retry,
              ),
            );
          }
          return InteractiveViewer(
            maxScale: 5,
            child: Center(
              child: Image.memory(
                content.bytes,
                fit: BoxFit.contain,
                semanticLabel:
                    '${widget.document.typeLabel} : ${widget.document.fileName}',
                // Fichier illisible (image corrompue) : message clair
                // plutôt qu'un écran noir.
                errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Ce fichier ne peut pas être affiché sur le téléphone. '
                    'Consultez-le depuis un ordinateur.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
