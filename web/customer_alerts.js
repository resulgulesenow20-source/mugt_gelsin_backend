// mugtgelsin Customer Web Audio & Notification Engine
// Plays custom order_ringtone.wav / order_ringtone.m4a directly on campaign / order arrival,
// manages Service Worker notifications with custom sound & vibration,
// and maintains MediaSession background keep-alive so notifications work when the phone is locked.

(function() {
  let audioCtx = null;
  let isAudioUnlocked = false;
  let screenWakeLock = null;
  let blinkTimer = null;
  let originalTitle = document.title || 'Mugt Gelsin';
  let isBlinking = false;
  let keepAliveAudio = null;
  let isKeepAliveRunning = false;
  let customAudioEl = null;

  // 1. Register Service Worker for robust background notifications & PWA
  if ('serviceWorker' in navigator) {
    window.addEventListener('load', () => {
      navigator.serviceWorker.register('/firebase-messaging-sw.js?v=20260908_v8', { scope: '/' }).then((reg) => {
        console.log('[CustomerAlerts] Unified Service Worker registered with scope:', reg.scope);
      }).catch((err) => {
        console.warn('[CustomerAlerts] Unified SW registration failed, trying sw.js:', err);
        navigator.serviceWorker.register('/sw.js?v=20260908_v8', { scope: '/' });
      });
    });

    // Listen to messages from Service Worker (e.g. background push received)
    navigator.serviceWorker.addEventListener('message', function(event) {
      if (event.data && (event.data.type === 'PLAY_CUSTOMER_SOUND' || event.data.type === 'PLAY_ORDER_SOUND')) {
        console.log('[CustomerAlerts] Sound trigger received from ServiceWorker');
        window.playCustomerChime();
      }
    });
  }

  // 2. Preload user custom order ringtone audio element
  function initCustomAudio() {
    if (!customAudioEl) {
      customAudioEl = document.getElementById('customerAlarmAudio');
      if (!customAudioEl) {
        customAudioEl = document.createElement('audio');
        customAudioEl.id = 'customerAlarmAudio';
        customAudioEl.preload = 'auto';

        const sWav = document.createElement('source');
        sWav.src = '/order_ringtone.wav?v=20260908_v2';
        sWav.type = 'audio/wav';
        customAudioEl.appendChild(sWav);

        const sM4a = document.createElement('source');
        sM4a.src = '/order_ringtone.m4a?v=20260908_v2';
        sM4a.type = 'audio/mp4';
        customAudioEl.appendChild(sM4a);

        document.body.appendChild(customAudioEl);
      }
    }
  }

  // 3. AudioContext initialization
  function getAudioContext() {
    if (!audioCtx) {
      const AudioContextClass = window.AudioContext || window.webkitAudioContext;
      if (AudioContextClass) {
        audioCtx = new AudioContextClass();
      }
    }
    return audioCtx;
  }

  // 4. Background Keep-Alive Audio (MediaSession keeps mobile tab awake in background/lockscreen)
  function enableBackgroundKeepAlive() {
    if (isKeepAliveRunning) return;
    try {
      if (!keepAliveAudio) {
        keepAliveAudio = document.createElement('audio');
        keepAliveAudio.src = '/silence.wav?v=20260908_v2';
        keepAliveAudio.loop = true;
        keepAliveAudio.volume = 0.01;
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
              { src: '/icons/Icon-192.png', sizes: '192x192', type: 'image/png' },
              { src: '/icons/Icon-512.png', sizes: '512x512', type: 'image/png' }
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

  // 5. Auto-unlock audio on any user gesture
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

  // Attach global user interaction listeners
  const unlockEvents = ['click', 'touchstart', 'touchend', 'keydown', 'mousedown', 'pointerdown'];
  unlockEvents.forEach(evt => {
    window.addEventListener(evt, unlockAudio, { passive: true });
  });

  // Synthesizer helper fallback if audio file fails
  function strikeBell(ctx, freq, startTime, duration, masterGain) {
    const osc1 = ctx.createOscillator();
    const g1 = ctx.createGain();
    osc1.type = 'sine';
    osc1.frequency.setValueAtTime(freq, startTime);
    g1.gain.setValueAtTime(masterGain * 0.85, startTime);
    g1.gain.exponentialRampToValueAtTime(0.0001, startTime + duration);
    osc1.connect(g1);
    g1.connect(ctx.destination);
    osc1.start(startTime);
    osc1.stop(startTime + duration);

    const osc2 = ctx.createOscillator();
    const g2 = ctx.createGain();
    osc2.type = 'triangle';
    osc2.frequency.setValueAtTime(freq * 2.02, startTime);
    g2.gain.setValueAtTime(masterGain * 0.3, startTime);
    g2.gain.exponentialRampToValueAtTime(0.0001, startTime + duration * 0.7);
    osc2.connect(g2);
    g2.connect(ctx.destination);
    osc2.start(startTime);
    osc2.stop(startTime + duration);
  }

  function playSynthesizedChime() {
    try {
      const ctx = getAudioContext();
      if (!ctx) return;
      if (ctx.state === 'suspended') ctx.resume();
      const now = ctx.currentTime;
      strikeBell(ctx, 1046.50, now + 0.05, 0.7, 0.95);
      strikeBell(ctx, 1318.51, now + 0.35, 0.8, 1.0);
      strikeBell(ctx, 1567.98, now + 0.68, 1.4, 1.0);
      strikeBell(ctx, 1046.50, now + 1.55, 0.7, 0.95);
      strikeBell(ctx, 1318.51, now + 1.85, 0.8, 1.0);
      strikeBell(ctx, 1567.98, now + 2.18, 1.6, 1.0);
    } catch (e) {}
  }

  // Play user custom alert ringtone (order_ringtone.wav)
  window.playCustomerChime = function() {
    try {
      console.log('[CustomerAlerts] Playing custom order_ringtone.wav');
      initCustomAudio();

      if (customAudioEl) {
        customAudioEl.currentTime = 0;
        customAudioEl.volume = 1.0;
        const p = customAudioEl.play();
        if (p !== undefined) {
          p.catch(err => {
            console.warn('[CustomerAlerts] Custom audio play error, falling back to synth:', err);
            playSynthesizedChime();
          });
        }
      } else {
        playSynthesizedChime();
      }

      // Vibration on supported mobile devices
      if ('vibrate' in navigator) {
        try {
          navigator.vibrate([500, 200, 500, 200, 800, 300, 1000]);
        } catch (e) {}
      }
    } catch (err) {
      console.error('[CustomerAlerts] playCustomerChime error:', err);
      playSynthesizedChime();
    }
  };

  // Request browser desktop/mobile notification permission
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

      // Play sound immediately
      window.playCustomerChime();

      // Try Service Worker registration first (superior background delivery on mobile)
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
            icon: '/icons/Icon-192.png',
            badge: '/icons/Icon-192.png',
            tag: notifTag,
            renotify: true,
            requireInteraction: true,
            sound: '/order_ringtone.wav',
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
        icon: '/icons/Icon-192.png',
        badge: '/icons/Icon-192.png',
        tag: notifId,
        renotify: true,
        requireInteraction: true,
        sound: '/order_ringtone.wav',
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
      // Entering background: ensure keepalive audio is playing
      enableBackgroundKeepAlive();
    }
  });

  console.log('[CustomerAlerts] Engine initialized v2 with custom order_ringtone & silence keepalive');
})();
