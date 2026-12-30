import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mugut_gelsin/core/constants/app_colors.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:mugut_gelsin/providers/language_provider.dart';

class AdminPanelPage extends StatefulWidget {
  const AdminPanelPage({super.key});

  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage> with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late TabController _tabController;
  
  String? _selectedRestaurantId;
  String? _selectedRestaurantName;
  final Map<String, TextEditingController> _replyControllers = {};
  bool _isSavingReply = false;

  // Kategoriýalar boýunça tertipleme & filtrler
  String _approvalCategoryFilter = 'all'; // 'all', 'market', 'su', 'taxi', 'restaurant'
  String _adCategoryFilter = 'all'; // 'all', 'market', 'su', 'taxi', 'restaurant'

  bool get isRu => Provider.of<LanguageProvider>(context, listen: false).isRu;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (var controller in _replyControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // Kategoriýa maglumatlary
  final List<Map<String, String>> _categories = [
    {'id': 'all', 'tk': 'Ählisi', 'ru': 'Все', 'icon': '🌐'},
    {'id': 'market', 'tk': 'Market', 'ru': 'Маркет', 'icon': '🛒'},
    {'id': 'su', 'tk': 'Suw', 'ru': 'Вода', 'icon': '💧'},
    {'id': 'taxi', 'tk': 'Taksi', 'ru': 'Такси', 'icon': '🚕'},
    {'id': 'restaurant', 'tk': 'Restoran', 'ru': 'Ресторан', 'icon': '🍔'},
  ];

  String _getServiceLabel(String serviceType, bool isRu) {
    switch (serviceType) {
      case 'market':
        return isRu ? '🛒 Маркет' : '🛒 Market';
      case 'su':
        return isRu ? '💧 Вода' : '💧 Suw';
      case 'taxi':
        return isRu ? '🚕 Такси' : '🚕 Taksi';
      case 'restaurant':
        return isRu ? '🍔 Ресторан' : '🍔 Restoran';
      default:
        return isRu ? '🌐 Общий' : '🌐 Ählisi';
    }
  }

  Color _getServiceColor(String serviceType) {
    switch (serviceType) {
      case 'market':
        return const Color(0xFF10B981);
      case 'su':
        return const Color(0xFF0284C7);
      case 'taxi':
        return const Color(0xFFF59E0B);
      case 'restaurant':
        return const Color(0xFFEF4444);
      default:
        return AppColors.primary;
    }
  }

  // Kategoriýa saýlaýjy gorizontal çip lentasy
  Widget _buildCategorySelector({
    required String selectedId,
    required Function(String) onSelected,
    required bool isRu,
  }) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: _categories.map((cat) {
            final isSelected = selectedId == cat['id'];
            final label = isRu ? cat['ru']! : cat['tk']!;
            final icon = cat['icon']!;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => onSelected(cat['id']!),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : Colors.transparent,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(icon, style: const TextStyle(fontSize: 13)),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // İşletmäniň hyzmat görnüşini anyklaýjy (Market, Suw, Taksi, Restoran)
  String _detectBusinessService(Map<String, dynamic> data) {
    final bType = (data['businessType'] ?? '').toString().toLowerCase();
    final cType = (data['cuisineType'] ?? '').toString().toLowerCase();
    final name = (data['restaurantName'] ?? data['name'] ?? '').toString().toLowerCase();

    if (bType == 'market' || bType == 'bakkal' || cType.contains('market') || name.contains('market') || name.contains('bakkal')) {
      return 'market';
    } else if (bType == 'water' || bType == 'su' || cType.contains('su') || name.contains('suw') || name.contains('su')) {
      return 'su';
    } else if (bType == 'taxi' || bType == 'taksi' || cType.contains('taxi') || name.contains('taxi') || name.contains('taksi')) {
      return 'taxi';
    }
    return 'restaurant';
  }

  // Tassyklanan ähli işletmeleri bölümine görä çekiji
  Future<List<Map<String, dynamic>>> _fetchApprovedBusinesses([String? filterService]) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('Dukkanlar')
          .where('isApproved', isEqualTo: true)
          .get();
      final list = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'name': data['restaurantName'] ?? data['name'] ?? 'İsimsiz İşletme',
          'serviceType': _detectBusinessService(data),
          'phone': (data['phone'] ?? '').toString(),
          'address': (data['address'] ?? '').toString(),
        };
      }).toList();

      if (filterService != null && filterService != 'all') {
        return list.where((b) => b['serviceType'] == filterService).toList();
      }
      return list;
    } catch (e) {
      debugPrint("İşletmeleri çekme hatası: $e");
      return [];
    }
  }

  // Köne funksiýa bilen gabat gelmek üçin
  Future<List<Map<String, dynamic>>> _fetchApprovedRestaurants() async {
    return _fetchApprovedBusinesses();
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isRu = langProvider.selectedLang == 'RU';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isRu ? "Панель администратора" : "Dolandyryş paneli",
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: -0.5),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: [
            Tab(icon: const Icon(Icons.storefront), text: isRu ? "Заявки" : "Tassyk"),
            Tab(icon: const Icon(Icons.campaign_outlined), text: isRu ? "Реклама" : "Mahabat"),
            Tab(icon: const Icon(Icons.rate_review_outlined), text: isRu ? "Отзывы" : "Synlar"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRestaurantApprovalsTab(isRu),
          _buildAdvertisementManagementTab(isRu),
          _buildReviewRepliesTab(isRu),
        ],
      ),
    );
  }

  // --- RESTORAN & IŞLETME ONAYLARI TABI ---
  Widget _buildRestaurantApprovalsTab(bool isRu) {
    return Column(
      children: [
        _buildCategorySelector(
          selectedId: _approvalCategoryFilter,
          onSelected: (id) => setState(() => _approvalCategoryFilter = id),
          isRu: isRu,
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('Dukkanlar')
                .where('isApproved', isEqualTo: false)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.storefront_outlined, size: 80, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text(
                        isRu ? "Нет ожидающих заявок." : "Garaşylýan arza ýok.",
                        style: const TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                );
              }

              var docs = snapshot.data!.docs;
              if (_approvalCategoryFilter != 'all') {
                docs = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return _detectBusinessService(data) == _approvalCategoryFilter;
                }).toList();
              }

              if (docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.filter_list_off, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        Text(
                          isRu ? "В этой категории нет ожидающих заявок." : "Bu kategoriýada garaşylýan arza ýok.",
                          style: const TextStyle(color: Colors.grey, fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final String docId = docs[index].id;
                  return _buildRestaurantCard(docId, data, isRu);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRestaurantCard(String docId, Map<String, dynamic> data, bool isRu) {
    final String restaurantName = data['restaurantName'] ?? data['name'] ?? (isRu ? 'Безымянное заведение' : 'Atlandyrylmadyk işletme');
    final String ownerName = data['ownerName'] ?? (isRu ? 'Не указан' : 'Görkezilmedik');
    final String phone = data['phone'] ?? docId;
    final String address = data['address'] ?? (isRu ? 'Адрес не указан' : 'Salgy görkezilmedik');
    final Timestamp? timestamp = data['registrationDate'] as Timestamp?;
    final String dateStr = timestamp != null 
        ? DateFormat('dd.MM.yyyy HH:mm').format(timestamp.toDate())
        : (isRu ? 'Нет даты' : 'Sene ýok');
    final String sType = _detectBusinessService(data);
    final serviceLabel = _getServiceLabel(sType, isRu);
    final serviceColor = _getServiceColor(sType);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: serviceColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              serviceLabel,
                              style: TextStyle(
                                color: serviceColor,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "${isRu ? "Заявка:" : "Arza:"} $dateStr",
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        restaurantName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isRu ? "Ожидает" : "Garaşylýar",
                    style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const Divider(height: 32),
            _buildInfoRow(Icons.person_outline, isRu ? "Владелец:" : "Eýesi:", ownerName),
            const SizedBox(height: 10),
            _buildInfoRow(Icons.phone_android_outlined, isRu ? "Телефон:" : "Telefon:", phone),
            const SizedBox(height: 10),
            _buildInfoRow(Icons.location_on_outlined, isRu ? "Адрес:" : "Salgy:", address),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _approveRestaurant(docId, restaurantName, isRu),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: Text(isRu ? "ПОДТВЕРДИТЬ" : "TASSYKLA", style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    onPressed: () => _rejectRestaurant(docId, restaurantName, isRu),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    tooltip: isRu ? "Удалить заявку" : "Arzany poz",
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // --- REKLAM/KAMPANYA YÖNETİMİ TABI ---
  Widget _buildAdvertisementManagementTab(bool isRu) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCampaignDialog(
          isRu,
          defaultServiceType: _adCategoryFilter != 'all' ? _adCategoryFilter : null,
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(
          isRu ? "Добавить рекламу" : "Täze mahabat goş",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          // 1. Kategoriýa saýlaýjy lentasy (Ählisi, Market, Suw, Taksi, Restoran)
          _buildCategorySelector(
            selectedId: _adCategoryFilter,
            onSelected: (id) => setState(() => _adCategoryFilter = id),
            isRu: isRu,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                // 2. BAGLANAN IŞLETMELER BÖLÜMI (Marketler, Suwlar, Taksiler, Restoranlar)
                _buildConnectedBusinessesSection(isRu),
                const SizedBox(height: 20),

                // 3. ULGAM SAZLAMALARY (GABYLAN GÖRNÜŞDE)
                _buildSystemConfigAccordion(isRu),
                const SizedBox(height: 20),

                // 4. KAMPANYALAR WE MAHABATLAR SANAWY
                _buildCampaignsListSection(isRu),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- BAGLANAN IŞLETMELER BÖLÜMI ---
  Widget _buildConnectedBusinessesSection(bool isRu) {
    final String currentCategoryLabel = _getServiceLabel(_adCategoryFilter, isRu);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.storefront, color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRu ? "Подключенные заведения" : "Baglanan işletmeler",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        isRu ? "Раздел: $currentCategoryLabel" : "Bölüm: $currentCategoryLabel",
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => _showAddCampaignDialog(
                  isRu,
                  defaultServiceType: _adCategoryFilter != 'all' ? _adCategoryFilter : null,
                ),
                icon: const Icon(Icons.add, size: 16),
                label: Text(isRu ? "+ Реклама" : "+ Mahabat", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore
                .collection('Dukkanlar')
                .where('isApproved', isEqualTo: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: CircularProgressIndicator(),
                ));
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Center(
                    child: Text(
                      isRu ? "Нет подключенных заведений." : "Entek baglanan işletme ýok.",
                      style: TextStyle(color: Colors.grey.shade500),
                    ),
                  ),
                );
              }

              var docs = snapshot.data!.docs;

              // Kategoriýa süzgüji
              if (_adCategoryFilter != 'all') {
                docs = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return _detectBusinessService(data) == _adCategoryFilter;
                }).toList();
              }

              if (docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20.0),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.store_mall_directory_outlined, size: 40, color: Colors.grey.shade300),
                        const SizedBox(height: 8),
                        Text(
                          isRu
                              ? "В категории $currentCategoryLabel пока нет заведений."
                              : "$currentCategoryLabel bölüminde entek işletme ýok.",
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SizedBox(
                height: 145,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final String docId = docs[index].id;
                    final String name = data['restaurantName'] ?? data['name'] ?? (isRu ? 'Безымянный' : 'Atlandyrylmadyk');
                    final String sType = _detectBusinessService(data);
                    final String phone = (data['phone'] ?? '').toString();
                    final serviceLabel = _getServiceLabel(sType, isRu);
                    final serviceColor = _getServiceColor(sType);

                    return Container(
                      width: 220,
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: serviceColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  serviceLabel,
                                  style: TextStyle(
                                    color: serviceColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                "#${index + 1}",
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            phone.isNotEmpty ? phone : (isRu ? "Тел. нет" : "Tel ýok"),
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          SizedBox(
                            width: double.infinity,
                            height: 32,
                            child: ElevatedButton(
                              onPressed: () => _showAddCampaignDialog(
                                isRu,
                                defaultShopId: docId,
                                defaultShopName: name,
                                defaultServiceType: sType,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: EdgeInsets.zero,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.add, size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    isRu ? "Реклама" : "Mahabat goş",
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // --- SISTEMA SAZLAMALARY ACCORDION ---
  Widget _buildSystemConfigAccordion(bool isRu) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blueGrey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.tune, color: Colors.blueGrey, size: 20),
        ),
        title: Text(
          isRu ? "Настройки текстов приложения" : "Ulgam teksti we gözleg sazlamasy",
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary),
        ),
        subtitle: Text(
          isRu ? "Сообщение кошелька и подсказка поиска" : "Gapjyk habary we gözleg görkezmesi",
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        children: [
          const Divider(height: 1),
          _buildWalletTextEditor(isRu),
          _buildSearchTextEditor(isRu),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // --- KAMPANYALAR SANAWY BÖLÜMI ---
  Widget _buildCampaignsListSection(bool isRu) {
    final String currentCategoryLabel = _getServiceLabel(_adCategoryFilter, isRu);

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('Kampanyalar').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Padding(
            padding: EdgeInsets.all(32.0),
            child: CircularProgressIndicator(),
          ));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.campaign_outlined, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  Text(
                    isRu ? "Пока нет рекламы или акций." : "Heniz mahabat ýa-da aksiýa ýok.",
                    style: const TextStyle(color: Colors.grey, fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          );
        }

        var docs = snapshot.data!.docs;

        // Kategoriýa süzgüji
        if (_adCategoryFilter != 'all') {
          docs = docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final String sType = data['serviceType'] ?? 'all';
            return sType == _adCategoryFilter || sType == 'all';
          }).toList();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 12),
              child: Row(
                children: [
                  Text(
                    isRu ? "Реклама и Акции" : "Mahabatlar we Aksiýalar",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "${docs.length}",
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    currentCategoryLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            if (docs.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.campaign_outlined, size: 48, color: Colors.grey.shade300),
                      const SizedBox(height: 8),
                      Text(
                        isRu
                            ? "В категории $currentCategoryLabel пока нет рекламы."
                            : "$currentCategoryLabel kategoriýasynda entek mahabat ýok.",
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final String docId = docs[index].id;
                  return _buildCampaignCard(docId, data, isRu);
                },
              ),
          ],
        );
      },
    );
  }

  Widget _buildWalletTextEditor(bool isRu) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('SystemSettings').doc('WalletConfig').snapshots(),
      builder: (context, snapshot) {
        String currentText = "";
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          currentText = data['tempMessage'] ?? "";
        }
        
        final TextEditingController _walletTextController = TextEditingController(text: currentText);
        
        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRu ? "Временное сообщение кошелька (Gazanan TMT)" : "Gapjyk wagtlaýyn habary (Gazanan TMT)",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _walletTextController,
                      decoration: InputDecoration(
                        hintText: isRu ? "Напр: Действительно до конца месяца!" : "Meselem: Aýyň ahyryna çenli güýçli!",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        isDense: true,
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      await _firestore.collection('SystemSettings').doc('WalletConfig').set({
                        'tempMessage': _walletTextController.text.trim(),
                      }, SetOptions(merge: true));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isRu ? 'Временное сообщение обновлено!' : 'Wagtlaýyn habar täzelendi!')),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                    ),
                    child: Text(isRu ? "Сохранить" : "Ýatda sakla", style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchTextEditor(bool isRu) {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('SystemSettings').doc('AppConfig').snapshots(),
      builder: (context, snapshot) {
        String currentText = "";
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          currentText = data['searchHint'] ?? "";
        }
        
        final TextEditingController _searchTextController = TextEditingController(text: currentText);
        
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRu ? "Текст строки поиска (Главная)" : "Gözleg setiriniň teksti (Baş sahypa)",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchTextController,
                      decoration: InputDecoration(
                        hintText: isRu ? "Напр: Ищите заведение или блюдо..." : "Meselem: Restoran ýa-da tagam gözläň...",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        isDense: true,
                      ),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      await _firestore.collection('SystemSettings').doc('AppConfig').set({
                        'searchHint': _searchTextController.text.trim(),
                      }, SetOptions(merge: true));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isRu ? 'Текст поиска обновлен!' : 'Gözleg teksti täzelendi!')),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                    ),
                    child: Text(isRu ? "Сохранить" : "Ýatda sakla", style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCampaignCard(String docId, Map<String, dynamic> data, bool isRu) {
    final String title = data['title'] ?? (isRu ? 'Безымянная реклама' : 'Atlandyrylmadyk mahabat');
    final String description = data['description'] ?? '';
    final String? imageUrl = data['imageUrl'] ?? data['image_url'] ?? data['Resim'];
    final bool isActive = data['isActive'] ?? true;
    final String type = data['type'] ?? 'percentage';
    final double value = (data['value'] as num?)?.toDouble() ?? 0.0;
    final String? code = data['code'];
    final String shopId = data['shop_id'] ?? data['shopId'] ?? '';
    final String savedShopName = data['shop_name'] ?? '';
    final String serviceType = data['serviceType'] ?? 'all';
    final serviceLabel = _getServiceLabel(serviceType, isRu);
    final serviceColor = _getServiceColor(serviceType);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            if (imageUrl != null && imageUrl.isNotEmpty)
              Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: imageUrl.startsWith('http')
                        ? NetworkImage(imageUrl) as ImageProvider
                        : AssetImage(imageUrl) as ImageProvider,
                    fit: BoxFit.cover,
                  ),
                ),
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                  alignment: Alignment.topLeft,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: serviceColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          serviceLabel,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          type.toUpperCase(),
                          style: const TextStyle(color: AppColors.textPrimary, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (imageUrl == null || imageUrl.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6.0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: serviceColor.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    serviceLabel,
                                    style: TextStyle(
                                      color: serviceColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            Text(
                              title,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                            ),
                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                description,
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: isActive,
                        activeColor: AppColors.primary,
                        onChanged: (newValue) => _toggleCampaignStatus(docId, newValue),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (code != null && code.isNotEmpty)
                              Text(
                                "${isRu ? "Промокод:" : "Kupon kody:"} $code",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blueGrey),
                              ),
                            Text(
                              "${isRu ? "Скидка:" : "Arzanladyş:"} ${type == 'percentage' ? '%$value' : '$value TMT'}",
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            if (shopId.isEmpty)
                              Text(
                                isRu ? "Заведение: Для всех заведений" : "Dükan: Ähli dükanlar üçin",
                                style: const TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.w600),
                              )
                            else if (savedShopName.isNotEmpty)
                              Text(
                                "${isRu ? "Заведение:" : "Dükan:"} $savedShopName",
                                style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.w600),
                              )
                            else
                              FutureBuilder<DocumentSnapshot>(
                                future: _firestore.collection('Dukkanlar').doc(shopId).get(),
                                builder: (context, shopSnapshot) {
                                  if (shopSnapshot.hasData && shopSnapshot.data!.exists) {
                                    final shopData = shopSnapshot.data!.data() as Map<String, dynamic>;
                                    return Text(
                                      "${isRu ? "Заведение:" : "Dükan:"} ${shopData['restaurantName'] ?? shopData['name'] ?? (isRu ? 'Неизвестно' : 'Nätanyş')}",
                                      style: const TextStyle(fontSize: 12, color: Colors.green, fontWeight: FontWeight.w600),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => _deleteCampaign(docId, title, isRu),
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        tooltip: isRu ? "Удалить" : "Poz",
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- KAMPANYA EKLEME DİYALOĞU ---
  void _showAddCampaignDialog(
    bool isRu, {
    String? defaultShopId,
    String? defaultShopName,
    String? defaultServiceType,
  }) async {
    final List<Map<String, dynamic>> allApprovedShops = await _fetchApprovedBusinesses();
    
    final TextEditingController titleController = TextEditingController();
    final TextEditingController descController = TextEditingController();
    final TextEditingController imageController = TextEditingController();
    final TextEditingController codeController = TextEditingController();
    final TextEditingController valueController = TextEditingController();
    final TextEditingController minAmountController = TextEditingController();

    String selectedType = 'percentage';
    String selectedService = defaultServiceType ?? (_adCategoryFilter != 'all' ? _adCategoryFilter : 'all');
    String selectedShopId = defaultShopId ?? '';

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Saýlanan kategoriýa laýyk dükanlary süzgüçle
          final filteredShops = selectedService == 'all'
              ? allApprovedShops
              : allApprovedShops.where((s) => s['serviceType'] == selectedService).toList();

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(
              isRu ? "Добавить рекламу/акцию" : "Täze mahabat/aksiýa goş",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Hyzmat görnüşi (Bölüm)
                  DropdownButtonFormField<String>(
                    value: selectedService,
                    decoration: InputDecoration(
                      labelText: isRu ? "Категория услуги" : "Hyzmat bölümi",
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: [
                      DropdownMenuItem(value: 'all', child: Text(isRu ? "🌐 Для всех разделов" : "🌐 Ähli bölümler")),
                      DropdownMenuItem(value: 'market', child: Text(isRu ? "🛒 Маркет" : "🛒 Market")),
                      DropdownMenuItem(value: 'su', child: Text(isRu ? "💧 Доставка воды" : "💧 Suw eltmek")),
                      DropdownMenuItem(value: 'taxi', child: Text(isRu ? "🚕 Такси" : "🚕 Taksi")),
                      DropdownMenuItem(value: 'restaurant', child: Text(isRu ? "🍔 Ресторан" : "🍔 Restoran")),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedService = val;
                          // Eger ozalky dükan täze kategoriýa degişli bolmasa arassala
                          if (selectedShopId.isNotEmpty &&
                              !filteredShops.any((s) => s['id'] == selectedShopId)) {
                            selectedShopId = '';
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  // Degişli dükan saýlawy
                  DropdownButtonFormField<String>(
                    value: selectedShopId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: isRu ? "Связанное заведение" : "Degişli dükan / hyzmat",
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: [
                      DropdownMenuItem<String>(
                        value: '',
                        child: Text(
                          selectedService == 'all'
                              ? (isRu ? "Для всех заведений" : "Ähli dükanlar üçin")
                              : (isRu ? "Для всех заведений раздела" : "Bu bölümiň ähli dükanlary üçin"),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ...filteredShops.map((shop) {
                        return DropdownMenuItem<String>(
                          value: shop['id'],
                          child: Text(
                            "${_getServiceLabel(shop['serviceType'], isRu).split(' ').first} ${shop['name']}",
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setDialogState(() {
                        selectedShopId = val ?? '';
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: isRu ? "Заголовок *" : "Sözbasy *",
                      hintText: isRu ? "Напр: Бургер акция" : "Meselem: Market arzanladyş",
                    ),
                  ),
                  TextField(
                    controller: descController,
                    decoration: InputDecoration(
                      labelText: isRu ? "Описание *" : "Düşündiriş *",
                      hintText: isRu ? "Напр: Скидка 20%" : "Meselem: 20% arzanladyş",
                    ),
                  ),
                  TextField(
                    controller: imageController,
                    decoration: const InputDecoration(
                      labelText: "Surat salgysy (URL)",
                      hintText: "https://images.unsplash.com/...",
                    ),
                  ),
                  TextField(
                    controller: codeController,
                    decoration: InputDecoration(
                      labelText: isRu ? "Промокод (при наличии)" : "Kupon kody (bar bolsa)",
                      hintText: "GELSIN20",
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: InputDecoration(labelText: isRu ? "Тип акции" : "Aksiýanyň görnüşi"),
                    items: [
                      DropdownMenuItem(value: 'percentage', child: Text(isRu ? "Процентная скидка (%)" : "Göterim arzanladyş (%)")),
                      DropdownMenuItem(value: 'fixed', child: Text(isRu ? "Фиксированная сумма (TMT)" : "Bellenen möçber (TMT)")),
                      DropdownMenuItem(value: 'coupon', child: Text(isRu ? "Купон" : "Kupon")),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedType = val;
                        });
                      }
                    },
                  ),
                  TextField(
                    controller: valueController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: isRu ? "Размер скидки *" : "Arzanladyş möçberi *", hintText: "20"),
                  ),
                  TextField(
                    controller: minAmountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: isRu ? "Минимальная сумма корзины (TMT)" : "Sebediň iň az möçberi (TMT)", hintText: "50"),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(isRu ? "Отмена" : "Bes et"),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (titleController.text.trim().isEmpty ||
                      descController.text.trim().isEmpty ||
                      valueController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isRu ? "Заполните обязательные (*) поля." : "Hökmany (*) meýdanlary dolduryň."), backgroundColor: Colors.red),
                    );
                    return;
                  }

                  final double? val = double.tryParse(valueController.text);
                  final double minAmt = double.tryParse(minAmountController.text) ?? 0.0;

                  if (val == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isRu ? "Сумма скидки должна быть числом." : "Arzanladyş möçberi dogry san bolmaly."), backgroundColor: Colors.red),
                    );
                    return;
                  }

                  String shopName = '';
                  if (selectedShopId.isNotEmpty) {
                    final matched = allApprovedShops.firstWhere(
                      (s) => s['id'] == selectedShopId,
                      orElse: () => {},
                    );
                    shopName = matched['name'] ?? '';
                  }

                  try {
                    await _firestore.collection('Kampanyalar').add({
                      'title': titleController.text.trim(),
                      'description': descController.text.trim(),
                      'imageUrl': imageController.text.trim(),
                      'code': codeController.text.trim().isNotEmpty ? codeController.text.trim().toUpperCase() : null,
                      'type': selectedType,
                      'value': val,
                      'minAmount': minAmt,
                      'serviceType': selectedService,
                      'shop_id': selectedShopId,
                      'shop_name': shopName,
                      'isActive': true,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isRu ? "Реклама успешно добавлена! 🚀" : "Mahabat üstünlikli goşuldy! 🚀"), backgroundColor: Colors.green),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isRu ? "Произошла ошибка: $e" : "Ýalňyşlyk ýüze çykdy: $e"), backgroundColor: Colors.red),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                child: Text(isRu ? "Добавить" : "Goş"),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- ACTIONS ---
  Future<void> _toggleCampaignStatus(String docId, bool status) async {
    try {
      await _firestore.collection('Kampanyalar').doc(docId).update({
        'isActive': status,
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deleteCampaign(String docId, String title, bool isRu) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isRu ? "Удалить рекламу" : "Mahabaty poz"),
        content: Text(isRu ? "Вы уверены, что хотите удалить рекламу '$title'?" : "'$title' mahabatyny pozmak isleýärsiňizmi?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(isRu ? "Отмена" : "Bes et")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(isRu ? "Удалить" : "Poz"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.collection('Kampanyalar').doc(docId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isRu ? "Реклама удалена." : "Mahabat pozuldy."), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _approveRestaurant(String docId, String name, bool isRu) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isRu ? "Подтверждение" : "Tassyklama"),
        content: Text(isRu ? "Вы хотите подтвердить ресторан $name?" : "$name restoranyny tassyklamak isleýärsiňizmi?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(isRu ? "Отмена" : "Bes et")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.green),
            child: Text(isRu ? "Да, подтвердить" : "Hawa, tassykla"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.collection('Dukkanlar').doc(docId).update({
          'isApproved': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isRu ? "$name подтвержден! ✨" : "$name tassyklandy! ✨"), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Hata: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _rejectRestaurant(String docId, String name, bool isRu) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isRu ? "Удалить заявку" : "Arzany poz"),
        content: Text(isRu ? "Вы уверены, что хотите удалить заявку $name?" : "$name restoran arzasyny pozmak isleýärsiňizmi?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(isRu ? "Отмена" : "Bes et")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(isRu ? "Удалить" : "Poz"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.collection('Dukkanlar').doc(docId).delete();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isRu ? "Заявка удалена." : "Arza pozuldy."), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isRu ? "Ошибка: $e" : "Ýalňyşlyk: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  // --- YORUM CEVAPLAMA TABI ---
  Widget _buildReviewRepliesTab(bool isRu) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchApprovedRestaurants(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Text(isRu ? "Нет подтвержденных ресторанов для ответа на отзывы." : "Synlaryna jogap berip boljak tassyklanan restoran tapylmady."),
          );
        }

        final restaurants = snapshot.data!;

        return Column(
          children: [
            // Restoran Seçim Kartı
            Card(
              margin: const EdgeInsets.all(16),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Icon(Icons.storefront_rounded, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Text(
                      isRu ? "Выберите ресторан:" : "Restoran saýlaň:",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButton<String>(
                        value: _selectedRestaurantId,
                        hint: Text(isRu ? "Выберите..." : "Saýlaň..."),
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: restaurants.map((res) {
                          return DropdownMenuItem<String>(
                            value: res['id'],
                            child: Text(res['name']),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedRestaurantId = val;
                            _selectedRestaurantName = restaurants.firstWhere((r) => r['id'] == val)['name'];
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Seçili Restorana Ait Yorumlar
            Expanded(
              child: _selectedRestaurantId == null
                  ? Center(
                      child: Text(isRu ? "Выберите ресторан выше, чтобы просмотреть отзывы." : "Synlary görmek üçin ýokardan restoran saýlaň."),
                    )
                  : StreamBuilder<QuerySnapshot>(
                      stream: _firestore
                          .collection('Yorumlar')
                          .snapshots(),
                      builder: (context, reviewSnapshot) {
                        if (reviewSnapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator());
                        }

                        if (!reviewSnapshot.hasData || reviewSnapshot.data!.docs.isEmpty) {
                          return Center(child: Text(isRu ? "Отзывов для этого ресторана не найдено." : "Bu restorana degişli syn tapylmady."));
                        }

                        // Restorana göre filtreleme
                        final docs = reviewSnapshot.data!.docs.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final shopId = data['shopId']?.toString() ?? data['shop_id']?.toString() ?? data['restaurantId']?.toString() ?? '';
                          return shopId == _selectedRestaurantId;
                        }).toList();

                        if (docs.isEmpty) {
                          return Center(child: Text(isRu ? "Отзывов для этого ресторана не найдено." : "Bu restorana degişli syn tapylmady."));
                        }

                        // Tarihe göre sırala
                        docs.sort((a, b) {
                          final aTime = a['createdAt'] ?? a['timestamp'];
                          final bTime = b['createdAt'] ?? b['timestamp'];
                          if (aTime is Timestamp && bTime is Timestamp) {
                            return bTime.compareTo(aTime);
                          }
                          return 0;
                        });

                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final doc = docs[index];
                            final data = doc.data() as Map<String, dynamic>;
                            final userName = data['userName'] ?? data['customerName'] ?? (isRu ? 'Аноним' : 'Anonim');
                            final comment = data['comment'] ?? '';
                            final rating = data['rating']?.toString() ?? '0.0';
                            final currentReply = data['reply']?.toString() ?? '';
                            final userId = data['userId']?.toString() ?? '';
                            
                            // Initialize controller for this review
                            if (!_replyControllers.containsKey(doc.id)) {
                              _replyControllers[doc.id] = TextEditingController(text: currentReply);
                            }

                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: Colors.grey.shade200),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Üst Bilgi Satırı
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          userName,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.shade50,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                                              const SizedBox(width: 4),
                                              Text(
                                                rating,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    // Yorum İçeriği
                                    Text(
                                      comment,
                                      style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(),
                                    const SizedBox(height: 8),

                                    // Cevap Bölümü
                                    Row(
                                      children: [
                                        const Icon(Icons.reply, size: 18, color: Colors.blueAccent),
                                        const SizedBox(width: 6),
                                        Text(
                                          currentReply.isNotEmpty ? (isRu ? "Ваш ответ:" : "Jogabyňyz:") : (isRu ? "Написать ответ:" : "Jogap ýazyň:"),
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blueAccent),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _replyControllers[doc.id],
                                      maxLines: 2,
                                      decoration: InputDecoration(
                                        hintText: isRu ? "Напишите ваш ответ здесь..." : "Jogabyňyzy şu ýere ýazyň...",
                                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                                        fillColor: Colors.grey.shade50,
                                        filled: true,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: BorderSide(color: Colors.grey.shade200),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: BorderSide(color: Colors.grey.shade200),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          borderSide: const BorderSide(color: Colors.blueAccent),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: ElevatedButton.icon(
                                        onPressed: _isSavingReply
                                            ? null
                                            : () => _saveReply(
                                                  isRu,
                                                  doc.id,
                                                  data,
                                                  comment,
                                                  userId,
                                                  _replyControllers[doc.id]!.text.trim(),
                                                ),
                                        icon: const Icon(Icons.send_rounded, size: 16),
                                        label: Text(currentReply.isNotEmpty ? (isRu ? "Обновить ответ" : "Jogaby täzele") : (isRu ? "Ответить" : "Jogap ber")),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blueAccent,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _saveReply(
    bool isRu,
    String reviewDocId,
    Map<String, dynamic> reviewData,
    String comment,
    String userId,
    String replyText,
  ) async {
    if (replyText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isRu ? "Пожалуйста, не отправляйте пустой ответ." : "Boş jogap ugratmaň."), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() {
      _isSavingReply = true;
    });

    try {
      final shopName = (reviewData['shopName'] ?? reviewData['shop_name'] ?? 'Restoran').toString().trim();
      final orderId = (reviewData['orderId'] ?? '').toString().trim();
      final now = DateTime.now();
      final nowStr = '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      final updateData = <String, dynamic>{
        'reply': replyText,
        'replyDate': nowStr,
        'repliedAt': FieldValue.serverTimestamp(),
        'repliedBy': shopName.isNotEmpty ? shopName : 'Restoran',
        'isReplied': true,
      };

      // 1. Yorumlar Koleksiyonunu Güncelle
      await _firestore.collection('Yorumlar').doc(reviewDocId).update(updateData);

      // 2. Reviews Koleksiyonundaki Eşleşen Yorumu Güncelle
      final reviewsQuery = await _firestore
          .collection('Reviews')
          .where('userId', isEqualTo: userId)
          .where('comment', isEqualTo: comment)
          .get();

      for (var doc in reviewsQuery.docs) {
        await doc.reference.update(updateData);
      }

      // 3. Sipariş (Emirler) belgesine yaz (sadece sipariş takip sayfasında gösterilsin, bildirim zil ikonuna düşmesin)
      if (orderId.isNotEmpty) {
        await _firestore.collection('Emirler').doc(orderId).set({
          'restaurantReply': replyText,
          'restaurantReplyDate': nowStr,
          'restaurantRepliedAt': FieldValue.serverTimestamp(),
          'restaurantRepliedBy': shopName.isNotEmpty ? shopName : 'Restoran',
          if (comment.trim().isNotEmpty) 'customerReviewComment': comment.trim(),
        }, SetOptions(merge: true));
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isRu ? "Ваш ответ успешно сохранен." : "Jogabyňyz üstünlikli ýatda saklandy."), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(isRu ? "Ошибка при сохранении ответа: $e" : "Jogap ýatda saklananda säwlik ýüze çykdy: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSavingReply = false;
        });
      }
    }
  }

}
