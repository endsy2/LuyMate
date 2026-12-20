import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../l10n/app_localizations.dart';
import '../data/categories_repository.dart';

/// Bottom sheet listing categories of [kind] ("expense"/"income") in the current language.
Future<Category?> showCategoryPicker(BuildContext context, {required String kind}) => showModalBottomSheet<Category>(
  context: context,
  isScrollControlled: true,
  builder: (_) => CategoryPicker(kind: kind),
);

class CategoryPicker extends ConsumerWidget {
  const CategoryPicker({super.key, required this.kind});
  final String kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final khmer = Localizations.localeOf(context).languageCode == 'km';
    final categories = ref.watch(categoriesProvider);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
        child: categories.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Padding(padding: const EdgeInsets.all(24), child: Text(apiErrorText(l10n, e))),
          data: (all) => ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text(l10n.chooseCategory, style: Theme.of(context).textTheme.titleMedium)),
              for (final c in all.where((c) => c.kind == kind))
                ListTile(
                  key: ValueKey('category-${c.key}'),
                  title: Text(c.name(khmer: khmer)),
                  onTap: () => Navigator.pop(context, c),
                ),
              ListTile(
                leading: const Icon(Icons.add),
                title: Text(l10n.newCategory),
                onTap: () async {
                  final created = await showDialog<Category>(
                    context: context,
                    builder: (_) => _NewCategoryDialog(kind: kind),
                  );
                  if (created != null && context.mounted) Navigator.pop(context, created);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewCategoryDialog extends ConsumerStatefulWidget {
  const _NewCategoryDialog({required this.kind});
  final String kind;

  @override
  ConsumerState<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends ConsumerState<_NewCategoryDialog> {
  final _km = TextEditingController();
  final _en = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _km.dispose();
    _en.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final km = _km.text.trim();
    final en = _en.text.trim();
    if (km.isEmpty || en.isEmpty || km.length > 40 || en.length > 40) return setState(() => _error = l10n.nameRequired);
    setState(() => _saving = true);
    try {
      final c = await ref.read(categoriesRepositoryProvider).create(kind: widget.kind, nameKm: km, nameEn: en);
      ref.invalidate(categoriesProvider);
      if (mounted) Navigator.pop(context, c);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = apiErrorText(l10n, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.newCategory),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _km,
            decoration: InputDecoration(labelText: l10n.nameKhmer),
          ),
          TextField(
            controller: _en,
            decoration: InputDecoration(labelText: l10n.nameEnglish, errorText: _error),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
      ],
    );
  }
}
