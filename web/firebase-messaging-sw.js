importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'AIzaSyAUYAyxfaRTWgDQBezscTnXg-h7ZK8kHa0',
  authDomain: 'meowcare-app.firebaseapp.com',
  projectId: 'meowcare-app',
  storageBucket: 'meowcare-app.firebasestorage.app',
  messagingSenderId: '75711544696',
  appId: '1:75711544696:web:9247ff7631a7dc589fdc8d'
});

firebase.messaging();
