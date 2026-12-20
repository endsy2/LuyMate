import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable, ProviderOrFamily;
import 'package:material_ui/material_ui.dart';

import '../../../app/refresh.dart';
import '../../../core/db/app_database.dart';
import '../../assistant/application/assistant_controller.dart';
import '../../assistant/application/audio_playback.dart';
import '../../categories/data/categories_repository.dart';
import '../../goals/data/goals_repository.dart';
import '../../offline/offline_cache.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../application/locale_controller.dart';

/// Deletes the account on the server, then wipes everything kept on this phone: cache, outbox, tokens and every
/// in-memory view of the old account. Takes `ref.read`/`ref.invalidate` (or a ProviderContainer's).
Future<void> deleteAccountEverywhere(
  T Function<T>(ProviderListenable<T> provider) read,
  void Function(ProviderOrFamily provider) invalidate,
) async {
  final outbox = read(outboxServiceProvider);
  try {
    await outbox.suspend();
    await guardApi(() => read(dioProvider).delete<void>('/api/v1/users/me', queryParameters: {'confirm': 'DELETE'}));
  } catch (_) {
    outbox.resume();
    rethrow;
  }
  // Drop requests still in flight, so a late answer cannot refill the cache we are about to wipe.
  read(dioProvider).close(force: true);
  // The server account is gone: wipe as much as possible even if one step fails, then report it.
  (Object, StackTrace)? failure;
  for (final wipe in [read(appDatabaseProvider).clearAll, read(authServiceProvider).signOut]) {
    try {
      await wipe();
    } catch (e, s) {
      failure ??= (e, s);
    }
  }
  for (final p in <ProviderOrFamily>[
    assistantControllerProvider,
    autoplayedAudioProvider,
    outboxEntriesProvider,
    outboxServiceProvider,
    categoriesProvider,
    goalsProvider,
    dioProvider,
  ]) {
    invalidate(p);
  }
  invalidateMoneyViews(invalidate);
  if (failure != null) Error.throwWithStackTrace(failure.$1, failure.$2);
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: Text(l10n.deleteAccountBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(
            key: const ValueKey('delete-account-confirm'),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await deleteAccountEverywhere(ref.read, ref.invalidate);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.accountDeleted)));
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiErrorText(l10n, e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(localeControllerProvider);
    final controller = ref.read(localeControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        children: [
          RadioGroup<String>(
            groupValue: current.languageCode,
            onChanged: (code) => controller.select(Locale(code!)),
            child: Column(
              children: [
                ListTile(title: Text(l10n.language, style: Theme.of(context).textTheme.titleMedium)),
                RadioListTile<String>(value: 'km', title: Text(l10n.languageKhmer)),
                RadioListTile<String>(value: 'en', title: Text(l10n.languageEnglish)),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            key: const ValueKey('delete-account'),
            leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
            title: Text(l10n.deleteAccountTitle),
            onTap: () => _confirmDelete(context, ref),
          ),
        ],
      ),
    );
  }
}
