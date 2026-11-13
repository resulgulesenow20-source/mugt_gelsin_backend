import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/address_provider.dart';
import '../../providers/region_provider.dart';
import '../../models/address_model.dart';
import 'add_address_page.dart';
import 'location_picker_page.dart';
import 'live_support_page.dart';
import '../../providers/language_provider.dart';

class MyAddressesPage extends StatefulWidget {
  const MyAddressesPage({super.key});

  @override
  State<MyAddressesPage> createState() => _MyAddressesPageState();
}

class _MyAddressesPageState extends State<MyAddressesPage> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
  }

  Future<void> _loadAddresses() async {
    if (!mounted) return;
    await Provider.of<AddressProvider>(context, listen: false).fetchAddresses();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final addressProvider = context.watch<AddressProvider>();
    final langProvider = context.watch<LanguageProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF531ABF),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        child: _isLoading 
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFD500)))
            : Column(
                children: [
                  // Top Purple Brand Bar (Buzlu Hissi Veren Orijinal Gelsin Mor Gradyanı)
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF531ABF),
                          Color(0xFF3B1488),
                          Color(0xFF240954),
                        ],
                        stops: [0.0, 0.55, 1.0],
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                        child: SizedBox(
                          height: 38,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: 0,
                                child: InkWell(
                                  onTap: () => Navigator.pop(context),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                                  ),
                                ),
                              ),
                              Center(
                                child: Text(
                                  "gelsin",
                                  style: GoogleFonts.nunito(
                                    color: const Color(0xFFFFD500),
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                child: InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (context) => const LiveSupportPage()),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.headset_mic_rounded, color: Colors.white, size: 20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Main content
                  Expanded(
                    child: Container(
                      color: const Color(0xFFF3EDFA),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            // 3D Map Banner
                            SizedBox(
                              height: 220,
                              width: double.infinity,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: Image.asset(
                                      'assets/images/delivery_map_banner.png',
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            const Color(0xFF531ABF).withValues(alpha: 0.6),
                                            const Color(0xFF531ABF).withValues(alpha: 0.2),
                                            Colors.transparent,
                                          ],
                                          stops: const [0.0, 0.4, 0.7],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 30,
                                    left: 20,
                                    right: 20,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          langProvider.translate('where_to_deliver'),
                                          style: const TextStyle(
                                            fontFamily: 'Nunito',
                                            color: Colors.white,
                                            fontSize: 28,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          langProvider.translate('where_today'),
                                          style: TextStyle(
                                            fontFamily: 'Nunito',
                                            color: Colors.white.withValues(alpha: 0.9),
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    bottom: -1,
                                    left: 0,
                                    right: 0,
                                    height: 24,
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFF3EDFA),
                                        borderRadius: BorderRadius.vertical(
                                          top: Radius.circular(24),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 10),
                            
                            // ➕ Add new address button
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20.0),
                              child: InkWell(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => const LocationPickerPage(openFormOnSelect: true)),
                                  );
                                  if (context.mounted) {
                                    addressProvider.fetchAddresses();
                                  }
                                },
                                borderRadius: BorderRadius.circular(30),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFDF0D5),
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(color: const Color(0xFFFFD500), width: 1.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFFFD500).withValues(alpha: 0.25),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.add_rounded, color: Color(0xFF2E1A47), size: 22),
                                      const SizedBox(width: 8),
                                      Text(
                                        langProvider.translate('add_new_address').replaceAll(RegExp(r'^\+\s*'), ''),
                                        style: const TextStyle(
                                          fontFamily: 'Nunito',
                                          color: Color(0xFF2E1A47),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            
                            // Addresses list
                            if (addressProvider.addresses.isEmpty)
                              _buildEmptyState(langProvider)
                            else
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                                child: Column(
                                  children: addressProvider.addresses.map((address) {
                                    return _buildAddressCard(address, addressProvider, langProvider);
                                  }).toList(),
                                ),
                              ),
                                
                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildEmptyState(LanguageProvider lang) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          children: [
            const Icon(Icons.location_on, size: 64, color: Color(0xFF2E1A47)),
            const SizedBox(height: 16),
            Text(
              lang.get('no_address'),
              style: const TextStyle(fontFamily: 'Nunito', fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2E1A47)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressCard(Address address, AddressProvider provider, LanguageProvider lang) {
    final isSelected = address.isDefault;

    // Determine icon and color based on type
    IconData iconData = Icons.place;
    if (address.type == 'home') iconData = Icons.home_rounded;
    if (address.type == 'work') iconData = Icons.business_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isSelected ? const Color(0xFFFFD500) : Colors.transparent,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2E1A47).withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            HapticFeedback.lightImpact();
            await provider.setDefaultAddress(address.id);
            if (mounted) {
              final regProv = context.read<RegionProvider>();
              await regProv.setGuestRegion(address.city, district: address.district);
              if (mounted) Navigator.pop(context, address);
            }
          },
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 3D-like Icon Container
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EDFA),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    iconData,
                    color: const Color(0xFF4A2F7C),
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                
                // Address Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              address.title,
                              style: const TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w900,
                                fontSize: 17,
                                color: Color(0xFF2E1A47),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD500),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                lang.translate('primary_address'),
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  color: Color(0xFF2E1A47), 
                                  fontSize: 10, 
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${address.district}, ${address.city}",
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: Color(0xFF6B528B), // Slightly lighter purple
                          fontSize: 13, 
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "${address.street} No:${address.buildingNo}, K:${address.floor} D:${address.doorNo}",
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.grey.shade600, 
                          fontSize: 12, 
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(width: 8),

                // Right side: Edit Button, Trash Delete Button & Selection Checkmark
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ✏️ Edit Address Button
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddAddressPage(existingAddress: address),
                            ),
                          );
                          if (context.mounted) {
                            provider.fetchAddresses();
                          }
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE9FE),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFDDD6FE),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            color: Color(0xFF5D3EBC),
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Trash Delete Button
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _showDeleteAddressDialog(context, address, provider, lang),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFFFCDD2),
                              width: 1,
                            ),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFE53935),
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    // Selection Radio / Check
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected ? const Color(0xFFFFD500) : Colors.transparent,
                        border: Border.all(
                          color: isSelected ? const Color(0xFFFFD500) : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      child: isSelected 
                          ? const Icon(Icons.check, color: Color(0xFF2E1A47), size: 16)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteAddressDialog(
    BuildContext context,
    Address address,
    AddressProvider provider,
    LanguageProvider lang,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        backgroundColor: Colors.white,
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEBEB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFE53935),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                lang.get('delete_address'),
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Color(0xFF2E1A47),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              address.title,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF2E1A47),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "${address.district}, ${address.city} • ${address.street}",
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              lang.get('delete_confirm'),
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 14,
                color: Color(0xFF555555),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              lang.get('cancel'),
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF8E8E93),
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              await provider.deleteAddress(address.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, color: Color(0xFFFFD500), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "${address.title} - ${lang.get('delete')}",
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: const Color(0xFF2E1A47),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53935),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.white),
            label: Text(
              lang.get('delete'),
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
