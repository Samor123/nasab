import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../shared/design/app_design.dart';
import '../state/export_controller.dart';

/// Screen that prepares and previews a privacy-safe exported tree image.
class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key, required this.controller});

  final ExportController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, _) {
        final snapshot = controller.snapshot;
        return AppSheetSurface(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              title: const Text('Export tree image'),
            ),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                if (controller.isPreparing)
                  const Center(child: CircularProgressIndicator())
                else if (snapshot != null) ...<Widget>[
                  AppCard(
                    index: 0,
                    showDeco: false,
                    radius: 20,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(snapshot.title),
                        const SizedBox(height: 8),
                        Text('File: ${snapshot.fileName}'),
                        const SizedBox(height: 8),
                        Text('People: ${snapshot.metadata.personCount}'),
                        Text(
                          'Redacted: ${snapshot.metadata.redactedPersonCount}',
                        ),
                        const SizedBox(height: 12),
                        _Preview(snapshot.previewBytes),
                        const SizedBox(height: 12),
                        const Text(
                          'Living and unknown-status people are hidden by default. '
                          'Branch shapes may still reveal relationships.',
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.bytes);

  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    if (bytes == null || bytes!.isEmpty) {
      return Container(
        height: 160,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppDesignColors.of(context).border),
        ),
        child: const Text('Preview'),
      );
    }
    return Image.memory(bytes!, fit: BoxFit.contain);
  }
}
