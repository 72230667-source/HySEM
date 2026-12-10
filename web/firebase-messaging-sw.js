importScripts(
  "https://www.gstatic.com/firebasejs/13.0.0/firebase-app-compat.js",
);

importScripts(
  "https://www.gstatic.com/firebasejs/13.0.0/firebase-messaging-compat.js",
);

firebase.initializeApp({
  apiKey: "AIzaSyB0vOfMpDuL9Tq0YTXCRHQNu_3NHCQQ0I",
  authDomain: "hysem-ce01a.firebaseapp.com",
  projectId: "hysem-ce01a",
  storageBucket: "hysem-ce01a.firebasestorage.app",
  messagingSenderId: "574847529715",
  appId: "1:574847529715:web:156f590c46f035b5703d86",
  measurementId: "G-34W53GVPVW",
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log("[HySEM] Background message received:", payload);

  const title = payload.notification?.title || "HySEM";
  const options = {
    body: payload.notification?.body || "You have a new energy alert.",
    icon: "/icons/Icon-192.png",
    data: payload.data || {},
  };

  return self.registration.showNotification(title, options);
});
