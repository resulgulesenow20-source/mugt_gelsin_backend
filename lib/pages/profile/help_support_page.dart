import 'package:flutter/material.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';

import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';
import 'package:mugut_gelsin/pages/profile/live_support_page.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final langProvider = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: Text(langProvider.translate('help_center_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildContactSection(context, langProvider),
            const SizedBox(height: 20),
            _buildFAQSection(langProvider),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildContactSection(BuildContext context, LanguageProvider langProvider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            langProvider.translate('contact_us'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 16),
          _buildContactItem(
            icon: Icons.support_agent_outlined,
            title: langProvider.translate('direct_support'),
            subtitle: langProvider.translate('live_support_sub'),
            color: AppColors.textPrimary,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LiveSupportPage()),
              );
            },
          ),
          const Divider(),
          _buildContactItem(
            icon: Icons.chat_bubble_outline,
            title: langProvider.translate('whatsapp_line'),
            subtitle: langProvider.translate('whatsapp_desc'),
            color: Colors.green,
            onTap: () {
              // WhatsApp yönlendirmesi eklenebilir
            },
          ),
          const Divider(),
          _buildContactItem(
            icon: Icons.phone_in_talk_outlined,
            title: langProvider.translate('call_support'),
            subtitle: langProvider.translate('call_support_hours'),
            color: Colors.blue,
            onTap: () {
              // Arama yönlendirmesi eklenebilir
            },
          ),
          const Divider(),
          _buildContactItem(
            icon: Icons.mail_outline,
            title: langProvider.translate('send_email'),
            subtitle: "destek@mugutgelsin.com",
            color: AppColors.textPrimary,
            onTap: () {
              // Mail yönlendirmesi eklenebilir
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
    );
  }

  Widget _buildFAQSection(LanguageProvider langProvider) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              langProvider.translate('faq_title'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ),
          _buildFAQItem(langProvider.translate('faq_q1'), langProvider.translate('faq_a1')),
          const Divider(height: 1),
          _buildFAQItem(langProvider.translate('faq_q2'), langProvider.translate('faq_a2')),
          const Divider(height: 1),
          _buildFAQItem(langProvider.translate('faq_q3'), langProvider.translate('faq_a3')),
          const Divider(height: 1),
          _buildFAQItem(langProvider.translate('faq_q4'), langProvider.translate('faq_a4')),
        ],
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return ExpansionTile(
      title: Text(question, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
            answer,
            style: TextStyle(color: Colors.grey[700], height: 1.5),
          ),
        ),
      ],
    );
  }
}

