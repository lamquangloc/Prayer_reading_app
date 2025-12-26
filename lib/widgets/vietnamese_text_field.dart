import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:super_editor/super_editor.dart';
import 'package:attributed_text/attributed_text.dart';

/// Vietnamese-safe TextField that prevents IME composition loss
/// Completely isolated from parent rebuilds
class VietnameseTextField extends StatefulWidget {
  final TextEditingController controller;
  final String? hintText;
  final IconData? prefixIcon;
  final Function(String)? onSubmitted;
  final VoidCallback? onClear;
  final bool showClearButton;

  const VietnameseTextField({
    super.key,
    required this.controller,
    this.hintText,
    this.prefixIcon,
    this.onSubmitted,
    this.onClear,
    this.showClearButton = true,
  });

  @override
  State<VietnameseTextField> createState() => _VietnameseTextFieldState();
}

class _VietnameseTextFieldState extends State<VietnameseTextField>
    with AutomaticKeepAliveClientMixin {
  // Keep this widget alive even when not visible to preserve IME state
  @override
  bool get wantKeepAlive => true;

  // Local state for clear button to avoid external rebuilds
  bool _hasText = false;
  late final AttributedTextEditingController _superController;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.isNotEmpty;
    _superController = AttributedTextEditingController(
      text: AttributedText(widget.controller.text),
    );
    _superController.addListener(_onSuperTextChanged);
    // Mirror external controller to internal only initially
    widget.controller.addListener(_onExternalChanged);
  }

  @override
  void didUpdateWidget(VietnameseTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onExternalChanged);
      widget.controller.addListener(_onExternalChanged);
      _hasText = widget.controller.text.isNotEmpty;
    }
  }

  void _onExternalChanged() {
    // Keep internal in sync if external changes programmatically
    final externalText = widget.controller.text;
    if (externalText != _superController.text.text) {
      _superController.text = AttributedText(externalText);
      _superController.selection = widget.controller.selection;
      setState(() => _hasText = externalText.isNotEmpty);
    }
  }

  void _onSuperTextChanged() {
    final currentText = _superController.text.text;
    // Update external controller without triggering rebuilds elsewhere
    if (widget.controller.text != currentText) {
      widget.controller.value = TextEditingValue(
        text: currentText,
        selection: _superController.selection,
      );
    }
    if (_hasText != currentText.isNotEmpty) {
      setState(() => _hasText = currentText.isNotEmpty);
    }
  }

  void _onClear() {
    _superController.text = AttributedText('');
    widget.controller.clear();
    setState(() {
      _hasText = false;
    });
    widget.onClear?.call();
  }

  @override
  void dispose() {
    _superController.removeListener(_onSuperTextChanged);
    widget.controller.removeListener(_onExternalChanged);
    _superController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    
    // Create a completely isolated TextField with stable identity
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.search, color: Colors.grey),
            const SizedBox(width: 8),
            Expanded(
              child: SuperTextField(
                key: const ValueKey('vietnamese_super_text_field'),
                textController: _superController,
                minLines: 1,
                maxLines: 1,
                lineHeight: 20,
                textStyleBuilder: (_) => const TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  color: Colors.black87,
                ),
                padding: EdgeInsets.zero,
                hintBuilder: (_) => Text(
                  widget.hintText ?? 'Tìm kiếm...',
                  style: TextStyle(color: Colors.grey[500]),
                ),
              ),
            ),
            if (widget.showClearButton && _hasText)
              IconButton(
                icon: const Icon(Icons.clear, color: Colors.grey),
                onPressed: _onClear,
                tooltip: 'Xóa',
              ),
            IconButton(
              icon: const Icon(Icons.search, color: Colors.blue),
              onPressed: () => widget.onSubmitted?.call(_superController.text.text),
              tooltip: 'Tìm',
            ),
          ],
        ),
      ),
    );
  }
}

