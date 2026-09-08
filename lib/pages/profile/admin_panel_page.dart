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

  // Approved dükkanları çekerek reklam formu için dropdown oluşturmakta kullanacağız
  Future<List<Map<String, dynamic>>> _fetchApprovedRestaurants() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('Dukkanlar')
          .where('isApproved', isEqualTo: true)
          .get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'name': data['restaurantName'] ?? data['name'] ?? 'İsimsiz Restoran',
        };
      }).toList();
    } catch (e) {
      debugPrint("Restoranları çekme hatası: $e");
      return [];
    }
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
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: [
            Tab(icon: const Icon(Icons.storefront), text: isRu ? "Подтверждения" : "Dükan tassyklamalary"),
            Tab(icon: const Icon(Icons.campaign_outlined), text: isRu ? "Реклама" : "Mahabat"),
            Tab(icon: const Icon(Icons.rate_review_outlined), text: isRu ? "Ответы на отзывы" : "Syn jogaplary"),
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

  // --- RESTORAN ONAYLARI TABI ---
  Widget _buildRestaurantApprovalsTab(bool isRu) {
    return StreamBuilder<QuerySnapshot>(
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

        final docs = snapshot.data!.docs;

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
    );
  }

  Widget _buildRestaurantCard(String docId, Map<String, dynamic> data, bool isRu) {
    final String restaurantName = data['restaurantName'] ?? (isRu ? 'Безымянный ресторан' : 'Atlandyrylmadyk restoran');
    final String ownerName = data['ownerName'] ?? (isRu ? 'Не указан' : 'Görkezilmedik');
    final String phone = data['phone'] ?? docId;
    final String address = data['address'] ?? (isRu ? 'Адрес не указан' : 'Salgy görkezilmedik');
    final Timestamp? timestamp = data['registrationDate'] as Timestamp?;
    final String dateStr = timestamp != null 
        ? DateFormat('dd.MM.yyyy HH:mm').format(timestamp.toDate())
        : (isRu ? 'Нет даты' : 'Sene ýok');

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
                      Text(
                        restaurantName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${isRu ? "Заявка:" : "Arza:"} $dateStr",
                        style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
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
        onPressed: () => _showAddCampaignDialog(isRu),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(isRu ? "Добавить рекламу" : "Täze mahabat goş", style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          _buildWalletTextEditor(isRu),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('Kampanyalar').snapshots(),
              builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.campaign_outlined, size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(
                    isRu ? "Пока нет рекламы или акций." : "Heniz mahabat ýa-da aksiýa ýok.",
                    style: const TextStyle(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            );
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80), // Fab kapanmasın diye bottom padding
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final String docId = docs[index].id;
              return _buildCampaignCard(docId, data, isRu);
            },
          );
          },
        ),
          ),
        ],
      ),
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
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRu ? "Временное сообщение кошелька (Gazanan TMT)" : "Gapjyk wagtlaýyn habary (Gazanan TMT)",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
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
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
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
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    ),
                    child: Text(isRu ? "Сохранить" : "Ýatda sakla", style: const TextStyle(color: Colors.white)),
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
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRu ? "Текст строки поиска (Главная)" : "Gözleg setiriniň teksti (Baş sahypa)",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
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
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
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
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    ),
                    child: Text(isRu ? "Сохранить" : "Ýatda sakla", style: const TextStyle(color: Colors.white)),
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
                  child: Container(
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
                      Column(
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
                      IconButton(
                        onPressed: () => _deleteCampaign(docId, title, isRu),
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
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
  void _showAddCampaignDialog(bool isRu) async {
    final List<Map<String, dynamic>> approvedShops = await _fetchApprovedRestaurants();
    
    final TextEditingController titleController = TextEditingController();
    final TextEditingController descController = TextEditingController();
    final TextEditingController imageController = TextEditingController();
    final TextEditingController codeController = TextEditingController();
    final TextEditingController valueController = TextEditingController();
    final TextEditingController minAmountController = TextEditingController();

    String selectedType = 'percentage';
    String selectedShopId = ''; // Varsayılan olarak Sistem Genelinde

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(isRu ? "Добавить рекламу/акцию" : "Täze mahabat/aksiýa goş", style: const TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(labelText: isRu ? "Заголовок *" : "Sözbasy *", hintText: isRu ? "Напр: Бургер акция" : "Meselem: Burger aksiýasy"),
                ),
                TextField(
                  controller: descController,
                  decoration: InputDecoration(labelText: isRu ? "Описание *" : "Düşündiriş *", hintText: isRu ? "Напр: Скидка 20%" : "Meselem: 20% arzanladyş"),
                ),
                TextField(
                  controller: imageController,
                  decoration: InputDecoration(
                    labelText: isRu ? "Ссылка на фото (URL)" : "Surat salgysy (URL)",
                    hintText: "https://images.unsplash.com/...",
                  ),
                ),
                TextField(
                  controller: codeController,
                  decoration: InputDecoration(labelText: isRu ? "Промокод (при наличии)" : "Kupon kody (bar bolsa)", hintText: "BURGER20"),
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
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedShopId,
                  decoration: InputDecoration(labelText: isRu ? "Связанное заведение" : "Degişli dükan"),
                  items: [
                    DropdownMenuItem<String>(
                      value: '',
                      child: Text(isRu ? "Для всех заведений" : "Ähli dükanlar üçin"),
                    ),
                    ...approvedShops.map((shop) {
                      return DropdownMenuItem<String>(
                        value: shop['id'],
                        child: Text(shop['name']),
                      );
                    }),
                  ],
                  onChanged: (val) {
                    setDialogState(() {
                      selectedShopId = val ?? '';
                    });
                  },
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

                try {
                  await _firestore.collection('Kampanyalar').add({
                    'title': titleController.text.trim(),
                    'description': descController.text.trim(),
                    'imageUrl': imageController.text.trim(),
                    'code': codeController.text.trim().isNotEmpty ? codeController.text.trim().toUpperCase() : null,
                    'type': selectedType,
                    'value': val,
                    'minAmount': minAmt,
                    'shop_id': selectedShopId,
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
        ),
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

  Future<void> _saveReply(bool isRu, String reviewDocId, String comment, String userId, String replyText) async {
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
      // 1. Yorumlar Koleksiyonunu Güncelle
      await _firestore.collection('Yorumlar').doc(reviewDocId).update({
        'reply': replyText,
      });

      // 2. Reviews Koleksiyonundaki Eşleşen Yorumu Güncelle
      final reviewsQuery = await _firestore
          .collection('Reviews')
          .where('userId', isEqualTo: userId)
          .where('comment', isEqualTo: comment)
          .get();

      for (var doc in reviewsQuery.docs) {
        await doc.reference.update({
          'reply': replyText,
        });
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
