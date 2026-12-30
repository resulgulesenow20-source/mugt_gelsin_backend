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
                  // Top Purple Brand Bar (Kararma olmadan temiz mor)
                  Container(
                    color: const Color(0xFF531ABF),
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
                                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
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
                                    Navigator.of(context, rootNavigator: true).push(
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
                            // 3D Map Banner with smooth gradient & wavy bottom transition
                            SizedBox(
                              height: 244,
                              width: double.infinity,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: ClipPath(
                                      clipper: _AddressHeroWaveClipper(),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Image.asset(
                                            'assets/images/delivery_map_banner.png',
                                            fit: BoxFit.cover,
                                            alignment: const Alignment(0, -0.15),
                                          ),
                                          // Top purple integration gradient for crisp headline contrast
                                          DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  const Color(0xFF531ABF).withValues(alpha: 0.88),
                                                  const Color(0xFF531ABF).withValues(alpha: 0.32),
                                                  Colors.transparent,
                                                ],
                                                stops: const [0.0, 0.38, 0.68],
                                              ),
                                            ),
                                          ),
                                          // Smooth bottom fade into body background color (#F3EDFA)
                                          DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  Colors.transparent,
                                                  const Color(0xFFF3EDFA).withValues(alpha: 0.45),
                                                  const Color(0xFFF3EDFA).withValues(alpha: 0.94),
                                                ],
                                                stops: const [0.58, 0.84, 1.0],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Crisp subtle wave accent line along the bottom curve
                                  Positioned.fill(
                                    child: IgnorePointer(
                                      child: CustomPaint(
                                        painter: _AddressHeroWaveLinePainter(),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 20,
                                    left: 20,
                                    right: 20,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          langProvider.translate('where_to_deliver'),
                                          style: TextStyle(
                                            fontFamily: 'Nunito',
                                            color: Colors.white,
                                            fontSize: 27,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -0.5,
                                            shadows: [
                                              Shadow(
                                                color: const Color(0xFF2B0F6B).withValues(alpha: 0.45),
                                                blurRadius: 10,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          langProvider.translate('where_today'),
                                          style: TextStyle(
                                            fontFamily: 'Nunito',
                                            color: Colors.white.withValues(alpha: 0.95),
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            shadows: [
                                              Shadow(
                                                color: const Color(0xFF2B0F6B).withValues(alpha: 0.4),
                                                blurRadius: 8,
                                                offset: const Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 6),
                            
                            // ➕ Add new address button
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20.0),
                              child: InkWell(
                                onTap: () async {
                                  await Navigator.of(context, rootNavigator: true).push(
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
                          await Navigator.of(context, rootNavigator: true).push(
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
    IconData addrIcon = Icons.place_rounded;
    if (address.type == 'home') addrIcon = Icons.home_rounded;
    if (address.type == 'work') addrIcon = Icons.business_rounded;

    final String locationLine = [
      address.district,
      address.city,
      if (address.street.trim().isNotEmpty) address.street.trim(),
    ].where((s) => s.trim().isNotEmpty).join(', ');

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2E1A47).withValues(alpha: 0.16),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Modern Circular Delete Badge (Purple)
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFF531ABF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF531ABF).withValues(alpha: 0.30),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Title
              Text(
                lang.get('delete_address'),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  color: const Color(0xFF1E0A45),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),

              // Confirmation Message
              Text(
                lang.get('delete_confirm'),
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              // Address Summary Pill Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F6FC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFEDE9FE), width: 1.2),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(addrIcon, color: const Color(0xFF531ABF), size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            address.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              color: const Color(0xFF2E1A47),
                            ),
                          ),
                          if (locationLine.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              locationLine,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunito(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF6B528B),
                                height: 1.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Equal-width Modern Action Buttons
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFFF1F5F9),
                          foregroundColor: const Color(0xFF475569),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Text(
                          lang.get('cancel'),
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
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
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: const Color(0xFF2E1A47),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEDE9FE),
                          foregroundColor: const Color(0xFF531ABF),
                          elevation: 0,
                          side: const BorderSide(color: Color(0xFFDDD6FE), width: 1.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFF531ABF)),
                        label: Text(
                          lang.get('delete'),
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: const Color(0xFF531ABF),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Path _buildAddressWavePath(Size size) {
  final path = Path();
  path.lineTo(0, size.height - 26);
  path.cubicTo(
    size.width * 0.25,
    size.height + 6,
    size.width * 0.55,
    size.height - 46,
    size.width,
    size.height - 16,
  );
  path.lineTo(size.width, 0);
  path.close();
  return path;
}

class _AddressHeroWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _buildAddressWavePath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _AddressHeroWaveLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wavePath = Path()
      ..moveTo(0, size.height - 26)
      ..cubicTo(
        size.width * 0.25,
        size.height + 6,
        size.width * 0.55,
        size.height - 46,
        size.width,
        size.height - 16,
      );

    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(wavePath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
