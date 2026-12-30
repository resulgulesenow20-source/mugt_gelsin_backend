import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/presentation/common/inputs/custom_search_field.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:provider/provider.dart';

class HomeSearchBar extends StatelessWidget {
  static final Stream<DocumentSnapshot> _translationsStream =
      FirebaseFirestore.instance.collection('settings').doc('translations').snapshots();

  final Function(String) onSearchChanged;
  final VoidCallback onRefresh;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final VoidCallback? onClear;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool alwaysShowClear;

  const HomeSearchBar({
    super.key,
    required this.onSearchChanged,
    required this.onRefresh,
    this.controller,
    this.focusNode,
    this.onClear,
    this.onSubmitted,
    this.onTap,
    this.alwaysShowClear = false,
  });

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    return StreamBuilder<DocumentSnapshot>(
      stream: _translationsStream,
      builder: (context, snapshot) {
        String hint = langProvider.translate('search_hint');
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          final currentLang = langProvider.selectedLang;
          if (data[currentLang] != null &&
              data[currentLang]['search_hint'] != null &&
              data[currentLang]['search_hint'].toString().trim().isNotEmpty) {
            hint = data[currentLang]['search_hint'].toString();
          }
        }
        return CustomSearchField(
          controller: controller,
          focusNode: focusNode,
          onChanged: onSearchChanged,
          onClear: onClear,
          onSubmitted: onSubmitted,
          onTap: onTap,
          alwaysShowClear: alwaysShowClear,
          hintText: hint,
        );
      },
    );
  }
}
