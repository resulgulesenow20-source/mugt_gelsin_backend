// mugtgelsin Customer Web Audio & Notification Engine
// Integrates standard W3C Web Push (APNs for iOS Safari & FCM for Chrome/Android),
// plays standard gentle message notification sound on campaign/order arrival,
// and maintains MediaSession background keep-alive for uninterrupted lockscreen playback.

(function() {
  const VAPID_PUBLIC_KEY = 'BI-68hdxAQA-sO34r48Rmc9fBmlYvNtCWhogUPBk4dOfiWHkN0TyKzwlxMohELRygSAwutV-ca1h8PSaq6fIkEI';
  const FIRESTORE_BASE = 'https://firestore.googleapis.com/v1/projects/mugt-gelsin/databases/(default)/documents';

  let audioCtx = null;
  let isAudioUnlocked = false;
  let screenWakeLock = null;
  let keepAliveAudio = null;
  let isKeepAliveRunning = false;
  let customAudioEl = null;

  function urlBase64ToUint8Array(base64String) {
    const padding = '='.repeat((4 - base64String.length % 4) % 4);
    const base64 = (base64String + padding).replace(/\-/g, '+').replace(/_/g, '/');
    const rawData = window.atob(base64);
    const outputArray = new Uint8Array(rawData.length);
    for (let i = 0; i < rawData.length; ++i) {
      outputArray[i] = rawData.charCodeAt(i);
    }
    return outputArray;
  }

  // 1. Register Service Worker with root scope
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('sw.js?v=20260908_v10').then((reg) => {
        console.log('[CustomerAlerts] Service Worker registered:', reg.scope);
        // If permission is already granted, ensure WebPush subscription is synced to Firestore
        if ('Notification' in window && Notification.permission === 'granted') {
          registerWebPushSubscription(reg);
        }
      }).catch((err) => {
        console.warn('[CustomerAlerts] SW register failed:', err);
      });
    });

    navigator.serviceWorker.addEventListener('message', function(event) {
      if (event.data && (event.data.type === 'PLAY_CUSTOMER_SOUND' || event.data.type === 'PLAY_ORDER_SOUND')) {
        console.log('[CustomerAlerts] Play sound event received from SW');
        window.playCustomerChime();
      }
    });
  }

  // 2. Register Web Push with PushManager and save to Firestore
  async function registerWebPushSubscription(reg) {
    try {
      if (!reg && 'serviceWorker' in navigator) {
        reg = await navigator.serviceWorker.ready;
      }
      if (!reg || !('pushManager' in reg)) {
        console.warn('[CustomerAlerts] PushManager not available');
        return;
      }

      let sub = await reg.pushManager.getSubscription();
      if (!sub) {
        sub = await reg.pushManager.subscribe({
          userVisibleOnly: true,
          applicationServerKey: urlBase64ToUint8Array(VAPID_PUBLIC_KEY)
        });
      }

      if (sub) {
        const subJson = sub.toJSON();
        console.log('[CustomerAlerts] Web Push subscription acquired:', subJson);

        // Extract clean unique document ID from endpoint URL
        const endpoint = subJson.endpoint || '';
        const docId = endpoint.split('/').pop() || ('sub_' + Date.now());

        // Save directly to Firestore via REST API
        const payload = {
          fields: {
            endpoint: { stringValue: endpoint },
            keys: {
              mapValue: {
                fields: {
                  p256dh: { stringValue: (subJson.keys && subJson.keys.p256dh) || '' },
                  auth: { stringValue: (subJson.keys && subJson.keys.auth) || '' }
                }
              }
            },
            platform: { stringValue: navigator.userAgent.includes('iPhone') ? 'iOS_Safari_PWA' : 'Web_Browser' },
            userAgent: { stringValue: navigator.userAgent.substring(0, 150) },
            lastActive: { timestampValue: new Date().toISOString() }
          }
        };

        const firestoreUrl = `${FIRESTORE_BASE}/web_push_subscriptions/${encodeURIComponent(docId)}`;
        fetch(firestoreUrl, {
          method: 'PATCH',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(payload)
        }).then(r => {
          console.log('[CustomerAlerts] Subscription synced to Firestore:', r.status);
        }).catch(err => {
          console.warn('[CustomerAlerts] Firestore sync warning:', err);
        });
      }
    } catch (err) {
      console.error('[CustomerAlerts] registerWebPushSubscription error:', err);
    }
  }
  window.registerWebPushSubscription = registerWebPushSubscription;

  // 3. Preload user custom order ringtone audio element
  function initCustomAudio() {
    if (!customAudioEl) {
      customAudioEl = document.getElementById('customerAlarmAudio');
      if (!customAudioEl) {
        customAudioEl = document.createElement('audio');
        customAudioEl.id = 'customerAlarmAudio';
        customAudioEl.preload = 'auto';

        const sWav = document.createElement('source');
        sWav.src = 'order_ringtone.wav?v=20260908_v1';
        sWav.type = 'audio/wav';
        customAudioEl.appendChild(sWav);

        const sM4a = document.createElement('source');
        sM4a.src = 'order_ringtone.m4a?v=20260908_v1';
        sM4a.type = 'audio/mp4';
        customAudioEl.appendChild(sM4a);

        document.body.appendChild(customAudioEl);
      }
    }
  }

  // 4. AudioContext initialization
  function getAudioContext() {
    if (!audioCtx) {
      const AudioContextClass = window.AudioContext || window.webkitAudioContext;
      if (AudioContextClass) {
        audioCtx = new AudioContextClass();
      }
    }
    return audioCtx;
  }

  // 5. Background Keep-Alive Audio (Proven base64 WAV loop with MediaSession)
  function enableBackgroundKeepAlive() {
    if (isKeepAliveRunning) return;
    try {
      if (!keepAliveAudio) {
        keepAliveAudio = document.createElement('audio');
        keepAliveAudio.src = 'data:audio/wav;base64,UklGRigAAABXQVZFZm10IBIAAAABAAEARKwAAIhYAQACABAAAABkYXRhAgAAAAEA';
        keepAliveAudio.loop = true;
        keepAliveAudio.volume = 0.001;
        document.body.appendChild(keepAliveAudio);
      }

      keepAliveAudio.play().then(() => {
        isKeepAliveRunning = true;
        console.log('[CustomerAlerts] Background KeepAlive audio active');
        if ('mediaSession' in navigator) {
          navigator.mediaSession.metadata = new MediaMetadata({
            title: 'Mugt Gelsin',
            artist: '🔔 Bildirim Sistemi Aktif',
            album: 'Canlı Kampanya & Sipariş Takibi',
            artwork: [
              { src: 'icons/Icon-192.png', sizes: '192x192', type: 'image/png' },
              { src: 'icons/Icon-512.png', sizes: '512x512', type: 'image/png' }
            ]
          });
          navigator.mediaSession.playbackState = 'playing';
        }
      }).catch(err => {
        console.log('[CustomerAlerts] KeepAlive auto-play waiting for user gesture:', err.message);
      });
    } catch (err) {
      console.warn('[CustomerAlerts] KeepAlive error:', err);
    }
  }
  window.enableBackgroundKeepAlive = enableBackgroundKeepAlive;

  // 6. Auto-unlock audio on any user gesture
  function unlockAudio() {
    initCustomAudio();
    if (customAudioEl) {
      try {
        customAudioEl.load();
      } catch (e) {}
    }

    const ctx = getAudioContext();
    if (ctx) {
      if (ctx.state === 'suspended') {
        ctx.resume().then(() => {
          isAudioUnlocked = true;
          console.log('[CustomerAlerts] AudioContext unlocked & resumed');
        }).catch(err => {
          console.warn('[CustomerAlerts] AudioContext resume error:', err);
        });
      } else if (ctx.state === 'running') {
        isAudioUnlocked = true;
      }
    }
    requestWakeLock();
    enableBackgroundKeepAlive();
  }

  const unlockEvents = ['click', 'touchstart', 'touchend', 'keydown', 'mousedown', 'pointerdown'];
  unlockEvents.forEach(evt => {
    window.addEventListener(evt, unlockAudio, { passive: true });
  });

  // Short, pleasant, modern message notification chime (lasts ~0.25s)
  function playSynthesizedMessageDing(ctx, freq, startTime, duration, gainLevel) {
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(freq, startTime);
    g.gain.setValueAtTime(gainLevel * 0.4, startTime);
    g.gain.exponentialRampToValueAtTime(0.0001, startTime + duration);
    osc.connect(g);
    g.connect(ctx.destination);
    osc.start(startTime);
    osc.stop(startTime + duration);
  }

  function playSynthesizedChime() {
    try {
      const ctx = getAudioContext();
      if (!ctx) return;
      if (ctx.state === 'suspended') ctx.resume();
      const now = ctx.currentTime;
      // Soft gentle 2-tone message chime (A5 880Hz -> E6 1318Hz, total ~250ms)
      playSynthesizedMessageDing(ctx, 880.0, now, 0.10, 0.35);
      playSynthesizedMessageDing(ctx, 1318.5, now + 0.06, 0.18, 0.45);
    } catch (e) {}
  }

  // Distinct short gentle chime for restaurant review replies (never plays order_ringtone.wav)
  window.playReviewReplyChime = function() {
    try {
      const ctx = getAudioContext();
      if (!ctx) return;
      if (ctx.state === 'suspended') ctx.resume();
      const now = ctx.currentTime;
      const playSoftBell = (freq, start, dur, peak) => {
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(freq, start);
        g.gain.setValueAtTime(0.001, start);
        g.gain.exponentialRampToValueAtTime(peak, start + 0.015);
        g.gain.exponentialRampToValueAtTime(0.0001, start + dur);
        osc.connect(g);
        g.connect(ctx.destination);
        osc.start(start);
        osc.stop(start + dur);
      };
      // Bright airy sparkle: C6 (1046.5Hz) -> G6 (1567.98Hz), ~0.36s total
      playSoftBell(1046.50, now, 0.14, 0.24);
      playSoftBell(1567.98, now + 0.09, 0.26, 0.28);
    } catch (e) {}
  };

  // Play standard message notification sound
  window.playCustomerChime = function() {
    try {
      console.log('[CustomerAlerts] Playing standard message notification sound');
      initCustomAudio();

      if (customAudioEl) {
        customAudioEl.currentTime = 0;
        customAudioEl.volume = 0.85;
        const p = customAudioEl.play();
        if (p !== undefined) {
          p.catch(err => {
            console.warn('[CustomerAlerts] Audio element play error, using synth message ding:', err);
            playSynthesizedChime();
          });
        }
      } else {
        playSynthesizedChime();
      }

      if ('vibrate' in navigator) {
        try {
          // Standard gentle double-tap message vibration
          navigator.vibrate([100, 60, 100]);
        } catch (e) {}
      }
    } catch (err) {
      console.error('[CustomerAlerts] playCustomerChime error:', err);
      playSynthesizedChime();
    }
  };

  // Request browser desktop/mobile notification permission and register Push
  window.requestNotificationPermission = async function() {
    if (!('Notification' in window)) {
      console.warn('[CustomerAlerts] Notification API not supported');
      return 'unsupported';
    }
    try {
      enableBackgroundKeepAlive();
      initCustomAudio();
      const permission = await Notification.requestPermission();
      console.log('[CustomerAlerts] Notification permission:', permission);
      if (permission === 'granted') {
        registerWebPushSubscription();
      }
      return permission;
    } catch (err) {
      console.error('[CustomerAlerts] Notification permission error:', err);
      return 'denied';
    }
  };

  // Get current notification permission
  window.getNotificationPermission = function() {
    if (!('Notification' in window)) return 'unsupported';
    return Notification.permission;
  };

  // Show system desktop/mobile notification with custom sound
  window.showCustomerNotification = function(title, body, notifId) {
    try {
      if (!('Notification' in window)) return;
      if (Notification.permission !== 'granted') {
        console.log('[CustomerAlerts] Cannot show notification, permission is:', Notification.permission);
        return;
      }

      const notifTitle = title || '🔔 Mugt Gelsin Bildirimi';
      const notifBody = body || 'Täze bildiriş geldi! Barlamak üçin basyň.';
      const notifTag = notifId || ('notif-' + Date.now());

      window.playCustomerChime();

      if ('serviceWorker' in navigator && navigator.serviceWorker.controller) {
        navigator.serviceWorker.controller.postMessage({
          type: 'SHOW_CUSTOMER_NOTIFICATION',
          title: notifTitle,
          body: notifBody,
          notifId: notifTag
        });
      } else if ('serviceWorker' in navigator) {
        navigator.serviceWorker.ready.then((reg) => {
          reg.showNotification(notifTitle, {
            body: notifBody,
            icon: 'icons/Icon-192.png',
            badge: 'icons/Icon-192.png',
            tag: notifTag,
            renotify: true,
            requireInteraction: true,
            sound: 'order_ringtone.wav',
            vibrate: [500, 200, 500, 200, 800, 300, 1000]
          });
        }).catch(() => {
          fallbackNotification(notifTitle, notifBody, notifTag);
        });
      } else {
        fallbackNotification(notifTitle, notifBody, notifTag);
      }
    } catch (err) {
      console.error('[CustomerAlerts] showCustomerNotification error:', err);
    }
  };

  function fallbackNotification(title, body, notifId) {
    try {
      const notif = new Notification(title, {
        body: body,
        icon: 'icons/Icon-192.png',
        badge: 'icons/Icon-192.png',
        tag: notifId,
        renotify: true,
        requireInteraction: true,
        sound: 'order_ringtone.wav',
        silent: false
      });
      notif.onclick = function() {
        try { window.focus(); } catch (e) {}
        this.close();
      };
    } catch (e) {}
  }

  // Screen Wake Lock
  async function requestWakeLock() {
    if ('wakeLock' in navigator && screenWakeLock === null) {
      try {
        screenWakeLock = await navigator.wakeLock.request('screen');
        screenWakeLock.addEventListener('release', () => {
          screenWakeLock = null;
        });
        console.log('[CustomerAlerts] Screen Wake Lock acquired');
      } catch (err) {
        console.log('[CustomerAlerts] Screen Wake Lock:', err.message);
      }
    }
  }
  window.requestWakeLock = requestWakeLock;
  window.unlockAudio = unlockAudio;

  // Visibility change listener
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') {
      unlockAudio();
      requestWakeLock();
    } else {
      enableBackgroundKeepAlive();
    }
  });

  console.log('[CustomerAlerts] Engine initialized v3 with WebPush & order_ringtone');
})();
