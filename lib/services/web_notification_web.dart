import 'dart:html' as html;

Future<void> showWebNotification(String title, String body) async {
  if (html.Notification.permission != 'granted') {
    print('HySEM: Notification permission is not granted.');
    return;
  }

  try {
    final registration = await html.window.navigator.serviceWorker?.ready;

    if (registration == null || registration.active == null) {
      print('HySEM: No active service worker found.');
      return;
    }

    registration.active!.postMessage({
      'type': 'SHOW_NOTIFICATION',
      'title': title,
      'body': body,
    });

    print('HySEM: Foreground notification sent to service worker.');
  } catch (error) {
    print('HySEM: Could not display notification: $error');
  }
}
