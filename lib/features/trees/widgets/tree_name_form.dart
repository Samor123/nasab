import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';

/// Single-field form for creating a local tree from a name only.
///
/// The form validates that the trimmed name is not empty before invoking
/// [onSubmit]. It never asks for dates, gender, owner data or any other field.
class TreeNameForm extends StatefulWidget {
  const TreeNameForm({
    super.key,
    required this.fieldKey,
    required this.submitKey,
    required this.submitLabel,
    required this.onSubmit,
    this.autofocus = false,
  });

  final Key fieldKey;
  final Key submitKey;
  final String submitLabel;
  final ValueChanged<String> onSubmit;
  final bool autofocus;

  @override
  State<TreeNameForm> createState() => _TreeNameFormState();
}

class _TreeNameFormState extends State<TreeNameForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final FormState? form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    widget.onSubmit(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations localizations = AppLocalizations.of(context);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            key: widget.fieldKey,
            controller: _controller,
            autofocus: widget.autofocus,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: localizations.startNameLabel,
              hintText: localizations.startNameHint,
              prefixIcon: const Icon(Icons.park_outlined),
              border: const OutlineInputBorder(),
            ),
            validator: (String? value) {
              if (value == null || value.trim().isEmpty) {
                return localizations.startNameRequired;
              }
              return null;
            },
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: widget.submitKey,
            onPressed: _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            icon: const Icon(Icons.add_rounded),
            label: Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}
