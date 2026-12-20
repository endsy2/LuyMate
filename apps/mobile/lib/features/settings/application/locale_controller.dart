import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

const _localeKey = 'locale';

/// Khmer by default. The choice is kept on the device and synced to the profile (PATCH /users/me) when online.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    unawaited(_restore());
    return const Locale('km');
  }

  Future<void> _restore() async {
    final saved = await ref.read(secureStorageProvider).read(key: _localeKey);
    if (saved == 'km' || saved == 'en') state = Locale(saved!);
  }

  Future<void> select(Locale locale) async {
    state = locale;
    await ref.read(secureStorageProvider).write(key: _localeKey, value: locale.languageCode);
    try {
      await ref.read(dioProvider).patch<void>('/api/v1/users/me', data: {'locale': locale.languageCode});
    } catch (_) {
      // Offline or signed out: the local choice still applies; the server copy is updated next time.
    }
  }
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(LocaleController.new);
