import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

/// RTL-aligned search input with the shared filled-pill decoration.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
    this.autofocus = false,
    this.onClear,
    this.clearTooltip,
    this.onSubmitted,
    this.textInputAction,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool autofocus;

  /// When set (and [controller] has text), a clear button is shown. The
  /// caller owns the rebuild: clear the controller and rebuild in the
  /// callback, exactly like a local TextField would.
  final VoidCallback? onClear;
  final String? clearTooltip;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      autofocus: autofocus,
      onSubmitted: onSubmitted,
      textInputAction: textInputAction,
      // `start` follows the ambient direction: right in Arabic, left in
      // English. The field used to hard-code right, which put English input
      // against the wrong edge.
      textAlign: TextAlign.start,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: hint,
        suffixIcon: onClear == null || (controller?.text.isEmpty ?? true)
            ? null
            : IconButton(
                tooltip: clearTooltip,
                icon: const Icon(Icons.clear),
                onPressed: onClear,
              ),
        filled: true,
        fillColor: Theme.of(context).colorScheme.secondary
            .withValues(alpha: AppColors.fieldTintAlpha),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
