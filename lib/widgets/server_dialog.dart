import 'package:flutter/material.dart';

import '../core/api_client.dart';
import 'common.dart';

/// Dialog ubah URL backend (juga dipicu Ctrl+Shift+R dari mana saja).
bool _serverDialogOpen = false;

Future<void> showServerDialog(BuildContext context) async {
  if (_serverDialogOpen) return;
  _serverDialogOpen = true;
  try {
    final res = await formDialog(
      context,
      title: 'Alamat Server',
      fields: [
        FormFieldSpec(
          'url',
          'URL aplikasi (contoh: http://localhost/roxy/)',
          initial: ApiClient.instance.baseUrl,
        ),
      ],
    );
    if (res == null || !context.mounted) return;
    await ApiClient.instance.setBaseUrl(res['url'] ?? '');
    if (context.mounted) {
      showToast(context, 'Server: ${ApiClient.instance.baseUrl}');
    }
  } finally {
    _serverDialogOpen = false;
  }
}
