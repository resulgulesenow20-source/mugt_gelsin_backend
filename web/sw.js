// mugtgelsin Customer Service Worker for Background Notifications & PWA
const CACHE_NAME = 'mugtgelsin-customer-sw-v2';

self.addEventListener('install', (event) => {
  self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    clients.claim().then(() => {
      console.log('[CustomerSW] Activated and claimed clients');
    })
  );
});

// Handle messages from Flutter/Web page
self.addEventListener('message', (event) => {
  if (!event.data) return;

  if (event.data.type === 'SHOW_CUSTOMER_NOTIFICATION') {
    const { title, body, notifId } = event.data;
    const options = {
      body: body || 'Täze bildiriş geldi!',
      icon: '/icons/Icon-192.png',
      badge: '/icons/Icon-192.png',
      tag: notifId || ('notif-' + Date.now()),
      renotify: true,
      requireInteraction: true,
      silent: false,
      sound: '/order_ringtone.wav',
      vibrate: [500, 200, 500, 200, 800, 300, 1000],
      data: {
        url: self.location.origin
      }
    };

    event.waitUntil(
      self.registration.showNotification(title || '🔔 Mugt Gelsin Bildirimi', options)
    );
  }
});

// Handle notification click
self.addEventListener('notificationclick', (event) => {
  event.notification.close();

  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then((clientList) => {
      for (let i = 0; i < clientList.length; i++) {
        const client = clientList[i];
        if ('focus' in client) {
          return client.focus();
        }
      }
      if (clients.openWindow) {
        return clients.openWindow('/');
      }
    })
  );
});

// Handle push events (for Web Push via FCM or server push)
self.addEventListener('push', (event) => {
  let data = {};
  if (event.data) {
    try {
      data = event.data.json();
    } catch (e) {
      data = { body: event.data.text() };
    }
  }

  const title = (data.notification && data.notification.title) || data.title || '🔔 Mugt Gelsin Bildirimi';
  const body = (data.notification && data.notification.body) || data.body || 'Täze bildiriş geldi!';
  const notifTag = (data.data && data.data.notifId) || data.tag || ('push-' + Date.now());

  const options = {
    body: body,
    icon: '/icons/Icon-192.png',
    badge: '/icons/Icon-192.png',
    tag: notifTag,
    renotify: true,
    requireInteraction: true,
    silent: false,
    sound: '/order_ringtone.wav',
    vibrate: [500, 200, 500, 200, 800, 300, 1000],
    data: {
      url: self.location.origin
    }
  };

  // Wake up client tabs to play audio
  self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function(clientList) {
    clientList.forEach(function(client) {
      client.postMessage({ type: 'PLAY_CUSTOMER_SOUND' });
    });
  });

  event.waitUntil(
    self.registration.showNotification(title, options)
  );
});
