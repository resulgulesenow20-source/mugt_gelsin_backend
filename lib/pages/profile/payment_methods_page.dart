import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/payment_provider.dart';
import '../../models/payment_model.dart';
import 'add_card_page.dart';
import '../../core/constants/app_colors.dart';

class PaymentMethodsPage extends StatefulWidget {
  const PaymentMethodsPage({super.key});

  @override
  State<PaymentMethodsPage> createState() => _PaymentMethodsPageState();
}

class _PaymentMethodsPageState extends State<PaymentMethodsPage> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    await Provider.of<PaymentProvider>(context, listen: false).fetchCards();
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final paymentProvider = context.watch<PaymentProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: const Text(
          "Töleg usullary",
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w900,
            fontSize: 18,
            color: Color(0xFF1E0A45),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E0A45), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_card_rounded, color: Color(0xFF5D24C6)),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AddCardPage()),
            ),
            tooltip: "Karta goşmak",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF5D24C6)))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 120),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Header Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2B0F6B), Color(0xFF5D24C6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF5D24C6).withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.security_rounded, color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              "Töleg usullary",
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          "Mugt Gelsin arkaly sargydyňyz üçin tölegi aňsat we amatly görnüşde amala aşyryp bilersiňiz.",
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            color: Color(0xFFE9D5FF),
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  const Text(
                    "Elýeterli töleg görnüşleri",
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF1E0A45),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Card 1: 💵 Nagt töleg
                  _buildPaymentMethodCard(
                    iconBadge: "💵",
                    iconColor: const Color(0xFF16A34A),
                    iconBg: const Color(0xFFDCFCE7),
                    icon: Icons.payments_rounded,
                    title: "Nagt töleg",
                    badgeText: "Gapyda nagt",
                    badgeColor: const Color(0xFF16A34A),
                    badgeBg: const Color(0xFFDCFCE7),
                    description: "Sargydyňyz gapyňyza getirilende, tölegi nagt pul görnüşinde kuryere töläp bilersiňiz.",
                  ),

                  const SizedBox(height: 14),

                  // Card 2: 💳 Bank kartasy bilen töleg
                  _buildPaymentMethodCard(
                    iconBadge: "💳",
                    iconColor: const Color(0xFF5D24C6),
                    iconBg: const Color(0xFFEDE9FE),
                    icon: Icons.credit_card_rounded,
                    title: "Bank kartasy bilen töleg",
                    badgeText: "Terminal / Karta",
                    badgeColor: const Color(0xFF5D24C6),
                    badgeBg: const Color(0xFFEDE9FE),
                    description: "Sargydyňyz eltilende, tölegi bank kartasy arkaly kuryere töläp bilersiňiz. Şeýlelikde, ýanyňyzda nagt pul bolmasa-da, sargydyňyzyň tölegini aňsatlyk bilen amala aşyryp bilersiňiz.",
                  ),

                  const SizedBox(height: 14),

                  // Card 3: 🚪 Gapyda töleg
                  _buildPaymentMethodCard(
                    iconBadge: "🚪",
                    iconColor: const Color(0xFFD97706),
                    iconBg: const Color(0xFFFEF3C7),
                    icon: Icons.door_front_door_outlined,
                    title: "Gapyda töleg",
                    badgeText: "100% Ygtybarly",
                    badgeColor: const Color(0xFFD97706),
                    badgeBg: const Color(0xFFFEF3C7),
                    description: "Mugt Gelsin-de ähli tölegler sargyt gapyňyza eltilende amala aşyrylýar. Sargydyňyzy alanyňyzda nagt ýa-da bank kartasy bilen töleg edip bilersiňiz.",
                  ),

                  const SizedBox(height: 18),

                  // Important Notice: Üns beriň
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFDE68A),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.info_rounded, color: Color(0xFFB45309), size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.5,
                                color: Color(0xFF92400E),
                                height: 1.45,
                              ),
                              children: [
                                TextSpan(
                                  text: "Üns beriň: ",
                                  style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF78350F)),
                                ),
                                TextSpan(
                                  text: "Häzirki wagtda Mugt Gelsin-de tölegiň iki görnüşi bar: ",
                                ),
                                TextSpan(
                                  text: "nagt pul we bank kartasy bilen gapyda töleg.",
                                  style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF78350F)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Saved Cards Section (Optional Management)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Meniň bank kartlarym",
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E0A45),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AddCardPage()),
                        ),
                        icon: const Icon(Icons.add_circle_outline_rounded, size: 18, color: Color(0xFF5D24C6)),
                        label: const Text(
                          "Karta goş",
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF5D24C6),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  if (paymentProvider.cards.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.credit_card_off_rounded, size: 40, color: Colors.grey.shade400),
                          const SizedBox(height: 8),
                          const Text(
                            "Kayıtlı bank kartı ýok",
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              color: Color(0xFF6B7280),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "Tölegleri has çalt etmek üçin kart goşup bilersiňiz.",
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: Color(0xFF9CA3AF),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    ...paymentProvider.cards.map((card) => _buildCardItem(context, card, paymentProvider)),
                ],
              ),
            ),
    );
  }

  Widget _buildPaymentMethodCard({
    required String iconBadge,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String badgeText,
    required Color badgeColor,
    required Color badgeBg,
    required String description,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Icon(icon, color: iconColor, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          iconBadge,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E0A45),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.5,
              color: Color(0xFF4B5563),
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardItem(BuildContext context, PaymentCard card, PaymentProvider provider) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2B0F6B), Color(0xFF5D24C6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5D24C6).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Icon(Icons.contactless_outlined, color: Colors.white70, size: 28),
                    Text(
                      card.cardType.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  card.cardNumber,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    color: Colors.white,
                    fontSize: 20,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "KART EÝESI",
                          style: TextStyle(fontFamily: 'Inter', color: Colors.white60, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          card.cardHolder.toUpperCase(),
                          style: const TextStyle(fontFamily: 'Inter', color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "MÖHLETI",
                          style: TextStyle(fontFamily: 'Inter', color: Colors.white60, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          card.expiryDate,
                          style: const TextStyle(fontFamily: 'Inter', color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
              onSelected: (value) {
                if (value == 'delete') {
                  _showDeleteDialog(context, card, provider);
                } else if (value == 'default') {
                  provider.setDefaultCard(card.id);
                }
              },
              itemBuilder: (context) => [
                if (!card.isDefault)
                  const PopupMenuItem(value: 'default', child: Text("Esasy kart et")),
                const PopupMenuItem(value: 'delete', child: Text("Karty poz")),
              ],
            ),
          ),
          if (card.isDefault)
            Positioned(
              top: 14,
              left: 54,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  "ESASY",
                  style: TextStyle(
                    fontFamily: 'Inter',
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, PaymentCard card, PaymentProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Karty pozmak"),
        content: const Text("Bu karty töleg usullaryňyzdan pozmak isleýärsiňizmi?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("ÝATYR")),
          TextButton(
            onPressed: () {
              provider.deleteCard(card.id);
              Navigator.pop(context);
            },
            child: const Text("POZ", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

