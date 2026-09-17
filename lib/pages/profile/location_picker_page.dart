import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../utils/geocoding_helper.dart';
import '../../providers/language_provider.dart';

class LocationPickerPage extends StatefulWidget {
  final LatLng? initialLocation;

  const LocationPickerPage({super.key, this.initialLocation});

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  LatLng _currentPosition = const LatLng(37.96, 58.32); // Default to Ashgabat
  String _currentAddress = "Salgy ýüklenýär...";
  String _currentCity = "";
  String _currentDistrict = "";
  String _currentStreet = "";
  bool _isLoading = false;
  bool _isLocating = false;
  bool _isMoving = false;
  int _mapStyleIndex = 0; // 0: Modern Vector (Voyager), 1: Light Positron, 2: Satellite

  late AnimationController _pinAnimController;
  late Animation<double> _pinJumpAnimation;

  final List<Map<String, dynamic>> _quickCities = [
    {"name": "Aşgabat", "lat": 37.96, "lng": 58.32},
    {"name": "Balkanabat", "lat": 39.51, "lng": 54.36},
    {"name": "Türkmenbaşy", "lat": 40.02, "lng": 52.96},
    {"name": "Mary", "lat": 37.60, "lng": 61.83},
    {"name": "Türkmenabat", "lat": 39.07, "lng": 63.58},
    {"name": "Daşoguz", "lat": 41.83, "lng": 59.96},
    {"name": "Änew", "lat": 37.89, "lng": 58.53},
  ];

  final List<String> _tileUrls = [
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',  // OSM Standard – ücretsiz, API anahtarsız
    'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png', // OSM Humanitarian – açık ve ferah
    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}', // Uydu görüntüsü
  ];


  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null) {
      _currentPosition = widget.initialLocation!;
    }

    _pinAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _pinJumpAnimation = Tween<double>(begin: 0.0, end: -14.0).animate(
      CurvedAnimation(parent: _pinAnimController, curve: Curves.easeOutCubic),
    );

    SchedulerBinding.instance.addPostFrameCallback((_) {
      _determinePosition(silent: true);
    });
  }

  @override
  void dispose() {
    _pinAnimController.dispose();
    super.dispose();
  }

  Future<void> _determinePosition({bool silent = false}) async {
    final langProvider = Provider.of<LanguageProvider>(context, listen: false);
    final isRu = langProvider.selectedLang == 'RU';
    bool serviceEnabled;
    LocationPermission permission;

    setState(() => _isLocating = true);

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _isLocating = false);
      if (!silent) {
        _showErrorSnackBar(
          isRu ? 'Службы геолокации отключены. Включите геолокацию.' : 'Ýerleşiş hyzmatlary öçük. Ýerleşişi açyň.',
          isRu ? 'НАСТРОЙКИ' : 'SAZLAMALAR',
          () {
            Geolocator.openLocationSettings();
          },
        );
      }
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _isLocating = false);
        if (!silent) {
          _showErrorSnackBar(
            isRu ? 'В разрешении на определение местоположения отказано.' : 'Ýerleşiş rugsady berilmedi.',
            isRu ? 'РАЗРЕШИТЬ' : 'RUGSAT BER',
            () {
              Geolocator.requestPermission();
            },
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => _isLocating = false);
      if (!silent) {
        _showErrorSnackBar(
          isRu ? 'В доступе к геолокации отказано навсегда.' : 'Ýerleşiş rugsady hemişelik ýapyk.',
          isRu ? 'НАСТРОЙКИ' : 'SAZLAMALAR',
          () {
            Geolocator.openAppSettings();
          },
        );
      }
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (!mounted) return;

      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _mapController.move(_currentPosition, 16);
      });

      await _getAddressFromLatLng(_currentPosition);
    } catch (e) {
      debugPrint("Konum alma hatası: $e");
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _showErrorSnackBar(String message, String? actionLabel, VoidCallback? onAction) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 4),
        action: actionLabel != null ? SnackBarAction(label: actionLabel, textColor: Colors.white, onPressed: onAction!) : null,
      ),
    );
  }

  Future<void> _getAddressFromLatLng(LatLng position) async {
    setState(() => _isLoading = true);
    final result = await GeocodingHelper.getAddressFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (result != null && mounted) {
      setState(() {
        _currentAddress = result['fullAddress'] ?? 'Balkanabat şäheri';
        _currentCity = result['city'] ?? 'Balkanabat';
        _currentDistrict = result['district'] ?? '';
        _currentStreet = result['street'] ?? '';
        _isLoading = false;
      });
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_currentPosition, (currentZoom + 1).clamp(3.0, 18.0));
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_currentPosition, (currentZoom - 1).clamp(3.0, 18.0));
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isRu = langProvider.selectedLang == 'RU';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on_rounded, color: Color(0xFF5D24C6), size: 18),
              const SizedBox(width: 6),
              Text(
                isRu ? "Выберите адрес" : "Salgy saýlaň",
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E0A45),
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1E0A45), size: 18),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: SizedBox.expand(
        child: Stack(
          children: [
            // High-Resolution Modern Map Tile Layer
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentPosition,
                initialZoom: 15.5,
                onPositionChanged: (position, hasGesture) {
                  if (hasGesture) {
                    if (!_isMoving) {
                      setState(() => _isMoving = true);
                      _pinAnimController.forward();
                    }
                    _currentPosition = position.center;
                  }
                },
                onMapEvent: (event) {
                  if (event is MapEventMoveEnd) {
                    setState(() => _isMoving = false);
                    _pinAnimController.reverse();
                    _getAddressFromLatLng(_currentPosition);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: _tileUrls[_mapStyleIndex],
                  userAgentPackageName: 'com.mugut.gelsin.app',
                  tileDisplay: const TileDisplay.fadeIn(),
                  maxZoom: 19,
                ),
              ],
            ),

            // Top Quick City / Region Selector Chips
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 0,
              right: 0,
              child: SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _quickCities.length,
                  itemBuilder: (context, index) {
                    final city = _quickCities[index];
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        elevation: 3,
                        shadowColor: Colors.black26,
                        backgroundColor: Colors.white.withValues(alpha: 0.95),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFEDE9FE), width: 1),
                        ),
                        avatar: const Icon(Icons.location_city_rounded, size: 16, color: Color(0xFF5D24C6)),
                        label: Text(
                          city['name'],
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: Color(0xFF1E0A45),
                          ),
                        ),
                        onPressed: () {
                          final LatLng newPos = LatLng(city['lat'], city['lng']);
                          setState(() {
                            _currentPosition = newPos;
                            _mapController.move(newPos, 15.5);
                          });
                          _getAddressFromLatLng(newPos);
                        },
                      ),
                    );
                  },
                ),
              ),
            ),

            // Top Search Bar
            Positioned(
              top: MediaQuery.of(context).padding.top + 106,
              left: 16,
              right: 16,
              child: Autocomplete<Map<String, dynamic>>(
                optionsBuilder: (TextEditingValue textEditingValue) async {
                  if (textEditingValue.text.isEmpty || textEditingValue.text.length < 3) {
                    return const Iterable<Map<String, dynamic>>.empty();
                  }
                  final results = await GeocodingHelper.searchAddress(textEditingValue.text);
                  return results;
                },
                displayStringForOption: (option) => option['displayName'] ?? '',
                onSelected: (option) {
                  FocusScope.of(context).unfocus();
                  final lat = option['lat'] as double;
                  final lon = option['lon'] as double;
                  setState(() {
                    _currentPosition = LatLng(lat, lon);
                    _mapController.move(_currentPosition, 16);
                  });
                  _getAddressFromLatLng(_currentPosition);
                },
                fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      onEditingComplete: onEditingComplete,
                      style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        hintText: isRu ? "Поиск улицы, квартала или места..." : "Köçe, kwartal ýa-da ýer gözläň...",
                        hintStyle: const TextStyle(fontFamily: 'Inter', color: Color(0xFF9CA3AF), fontSize: 13),
                        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF5D24C6), size: 22),
                        suffixIcon: controller.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                                onPressed: () {
                                  controller.clear();
                                  FocusScope.of(context).unfocus();
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                  );
                },
                optionsViewBuilder: (context, onSelected, options) {
                  return Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      elevation: 8,
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.white,
                      child: Container(
                        width: MediaQuery.of(context).size.width - 32,
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: ListView.separated(
                          padding: const EdgeInsets.all(8),
                          shrinkWrap: true,
                          itemCount: options.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, color: Color(0xFFF3F4F6)),
                          itemBuilder: (context, index) {
                            final option = options.elementAt(index);
                            return ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEDE9FE),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.location_on_rounded, color: Color(0xFF5D24C6), size: 18),
                              ),
                              title: Text(
                                option['displayName'] ?? '',
                                style: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () => onSelected(option),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Animated 3D Floating Pin in Center
            IgnorePointer(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 38),
                  child: AnimatedBuilder(
                    animation: _pinJumpAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _pinJumpAnimation.value),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Speech Bubble
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF2B0F6B), Color(0xFF5D24C6)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF5D24C6).withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(
                                _isLoading ? (isRu ? "Загрузка..." : "Ýüklenýär...") : (isRu ? "📍 Это ваш адрес?" : "📍 Salgyňyz şu ýermi?"),
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),

                            // 3D Teardrop Pin
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  size: 54,
                                  color: Color(0xFF5D24C6),
                                ),
                                Positioned(
                                  top: 14,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Ground Shadow / Pulsing Circle
                            Container(
                              width: _isMoving ? 14 : 20,
                              height: 6,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: _isMoving ? 0.15 : 0.25),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Right Control Buttons (Map Layer Toggle, Zoom In, Zoom Out, GPS Locate)
            Positioned(
              right: 16,
              bottom: MediaQuery.of(context).padding.bottom + 310,
              child: Column(
                children: [
                  // Map Style Layer Toggle (Vector / Satellite)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(
                        _mapStyleIndex == 2 ? Icons.map_rounded : Icons.satellite_alt_rounded,
                        color: const Color(0xFF5D24C6),
                        size: 22,
                      ),
                      tooltip: isRu ? "Вид карты" : "Karta görnüşi",
                      onPressed: () {
                        setState(() {
                          _mapStyleIndex = (_mapStyleIndex + 1) % _tileUrls.length;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Zoom In Button
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.add_rounded, color: Color(0xFF1E0A45), size: 22),
                      onPressed: _zoomIn,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Zoom Out Button
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.remove_rounded, color: Color(0xFF1E0A45), size: 22),
                      onPressed: _zoomOut,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // GPS My Location Button
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF5D24C6).withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: _isLocating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D24C6)),
                            )
                          : const Icon(Icons.my_location_rounded, color: Color(0xFF5D24C6), size: 22),
                      onPressed: () => _determinePosition(silent: false),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Address Info & Confirmation Card
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0xFFF3F4F6), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 25,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Address Info Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEDE9FE),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.home_work_rounded, color: Color(0xFF5D24C6), size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    _currentCity.isNotEmpty ? _currentCity : "Balkanabat",
                                    style: const TextStyle(
                                      fontFamily: 'Inter',
                                      color: Color(0xFF5D24C6),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (_currentDistrict.isNotEmpty) ...[
                                    const Text(" • ", style: TextStyle(color: Colors.grey)),
                                    Text(
                                      _currentDistrict,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        color: Color(0xFF6B7280),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _currentAddress,
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  color: Color(0xFF1E0A45),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "${_currentPosition.latitude.toStringAsFixed(4)}° N, ${_currentPosition.longitude.toStringAsFixed(4)}° E",
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  color: Color(0xFF9CA3AF),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Bina/Kat/Daire hatırlatması
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F3FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFDDD6FE), width: 1),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, color: Color(0xFF5D24C6), size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isRu
                                  ? "Укажите номер дома, этаж и квартиру на следующем экране"
                                  : "Bina belgisini, gatyny we öý belgisini indiki ekranda giriziň",
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF5D24C6),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Confirm Location Button
                    GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () {
                              Navigator.pop(context, {
                                'address': _currentAddress,
                                'city': _currentCity.isNotEmpty ? _currentCity : 'Balkanabat',
                                'district': _currentDistrict,
                                'street': _currentStreet,
                                'lat': _currentPosition.latitude,
                                'lng': _currentPosition.longitude,
                              });
                            },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF2B0F6B), Color(0xFF5D24C6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF5D24C6).withValues(alpha: 0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              isRu ? "ПОДТВЕРДИТЬ АДРЕС" : "ÝERLEŞIŞI TASSYKLA",
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

