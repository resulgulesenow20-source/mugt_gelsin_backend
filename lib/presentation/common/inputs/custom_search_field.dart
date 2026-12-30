import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomSearchField extends StatelessWidget {
  final Function(String) onChanged;
  final String hintText;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final VoidCallback? onClear;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool alwaysShowClear;

  const CustomSearchField({
    super.key,
    required this.onChanged,
    this.hintText = "Gözleg...",
    this.controller,
    this.focusNode,
    this.onClear,
    this.onSubmitted,
    this.onTap,
    this.alwaysShowClear = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onTap: onTap,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        style: GoogleFonts.nunito(
          color: const Color(0xFF130A2A),
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: GoogleFonts.nunito(
            color: const Color(0xFF64748B),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF531ABF), size: 16),
          suffixIconConstraints: const BoxConstraints(minWidth: 30, minHeight: 32),
          suffixIcon: controller == null
              ? null
              : ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller!,
                  builder: (context, value, _) {
                    if (!alwaysShowClear && value.text.isEmpty) return const SizedBox.shrink();
                    return IconButton(
                      icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B), size: 15),
                      onPressed: onClear,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      splashRadius: 14,
                    );
                  },
                ),
          filled: false,
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.only(right: 8),
        ),
      ),
    );
  }
}
