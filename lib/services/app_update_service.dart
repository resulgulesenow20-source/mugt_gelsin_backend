import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

class AppUpdateService {
  static final AppUpdateService _instance = AppUpdateService._internal();
  factory AppUpdateService() => _instance;
  AppUpdateService._internal();

  bool _isChecking = false;

  /// Google Play'den yeni bir sürüm olup olmadığını kontrol eder.
  /// Yeni sürüm varsa, kullanıcının telefonunda doğrudan güncelleme akışını başlatır.
  Future<void> checkForUpdates() async {
    // Sadece Android üzerinde ve web olmayan ortamda çalışır
    if (kIsWeb || !Platform.isAndroid) return;
    if (_isChecking) return;

    _isChecking = true;
    try {
      final AppUpdateInfo updateInfo = await InAppUpdate.checkForUpdate();
      
      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        debugPrint('📲 Google Play: Yeni güncelleme bulundu! Mevcut sürüm: ${updateInfo.availableVersionCode}');
        
        // 1. Tercih: Doğrudan / Anında Güncelleme (Immediate Update)
        if (updateInfo.immediateUpdateAllowed) {
          debugPrint('📲 Google Play: Doğrudan güncelleme başlatılıyor...');
          await InAppUpdate.performImmediateUpdate();
        } 
        // 2. Tercih: Esnek Arka Plan Güncellemesi (Flexible Update)
        else if (updateInfo.flexibleUpdateAllowed) {
          debugPrint('📲 Google Play: Esnek güncelleme başlatılıyor...');
          await InAppUpdate.startFlexibleUpdate();
          await InAppUpdate.completeFlexibleUpdate();
        }
      } else if (updateInfo.updateAvailability == UpdateAvailability.developerTriggeredUpdateInProgress) {
        // Eğer yarım kalmış bir anında güncelleme varsa devam ettir
        debugPrint('📲 Google Play: Devam eden güncelleme sürdürülüyor...');
        await InAppUpdate.performImmediateUpdate();
      } else {
        debugPrint('📲 Google Play: Uygulama güncel.');
      }
    } catch (e) {
      // Geliştirici modunda / emülatörde veya sideload APK'larda Google Play olmadığı için hata normaldir
      debugPrint('ℹ️ Google Play In-App Update kontrolü: $e');
    } finally {
      _isChecking = false;
    }
  }
}
