import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/article.dart';

/// A toast waiting to be shown by `ToastHost`.
class ToastMessage {
  ToastMessage(
    this.text, {
    this.isError = false,
    this.actionLabel,
    this.onAction,
  }) : id = _nextId++;
  static int _nextId = 0;
  final int id;
  final String text;
  final bool isError;

  /// Optional button in the toast, e.g. "Urungkan" after a removal.
  final String? actionLabel;
  final VoidCallback? onAction;
}

/// Latest toast. `ToastHost` listens to it and shows a glass capsule.
final ValueNotifier<ToastMessage?> toastNotifier = ValueNotifier(null);

/// Shows a short message from anywhere in the app. Nothing is visible when
/// no `ToastHost` is mounted (tests, startup).
void showAppMessage(
  String message, {
  bool isError = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  toastNotifier.value = ToastMessage(
    message,
    isError: isError,
    actionLabel: actionLabel,
    onAction: onAction,
  );
}

/// Opens the ORIGINAL article on the publisher's site.
Future<void> openOriginal(Article article) async {
  final uri = Uri.tryParse(article.url);
  if (uri == null || !(uri.isScheme('http') || uri.isScheme('https'))) {
    showAppMessage('Tautan artikel tidak valid.', isError: true);
    return;
  }
  try {
    final ok = await launchUrl(
      uri,
      mode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
    );
    if (!ok) showAppMessage('Tidak bisa membuka tautan.', isError: true);
  } catch (e) {
    debugPrint('openOriginal failed: $e');
    showAppMessage('Tidak bisa membuka tautan.', isError: true);
  }
}

Future<void> shareArticle(Article article) async {
  final publisher = article.publisherName;
  try {
    await Share.share(
      '${article.title}\n${article.url}',
      subject: publisher == null
          ? article.title
          : '${article.title} - $publisher',
    );
  } catch (e) {
    debugPrint('shareArticle failed: $e');
    showAppMessage('Tidak bisa membagikan artikel.', isError: true);
  }
}
