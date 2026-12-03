// Import and configure the Firebase SDK
// These scripts are made available when the app is served or deployed on Firebase Hosting
// If you're using a different hosting service, you might need to point to the actual URLs
importScripts("https://www.gstatic.com/firebasejs/11.0.1/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/11.0.1/firebase-messaging-compat.js");

firebase.initializeApp({
    apiKey: "AIzaSy...", // These will be used by the SDK, 
    // but for FCM specifically, the project ID is often enough or it gets it from the context
    // Better to have the full config here if possible, but minimal works for simple receive
    projectId: "agromap-b7edb",
    messagingSenderId: "100412543902",
    appId: "1:100412543902:web:7284dfbceedf1408ecbc8f"
});

const messaging = firebase.messaging();

// Optional: Handle background messages
messaging.onBackgroundMessage((payload) => {
    console.log("Received background message: ", payload);
    const notificationTitle = payload.notification.title;
    const notificationOptions = {
        body: payload.notification.body,
        icon: "/icons/Icon-192.png"
    };

    return self.registration.showNotification(
        notificationTitle,
        notificationOptions
    );
});
