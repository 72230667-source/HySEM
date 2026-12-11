import 'dart:html' as html;

Future<void> showWebNotification(String title, String body) async {
  if (html.Notification.permission != 'granted') {
    final permission = await html.Notification.requestPermission();

    if (permission != 'granted') return;
  }

  html.Notification(title, body: body);
}
