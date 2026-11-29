import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/admin_models.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import 'admin_widgets.dart';

class AdminCategoriesTab extends StatefulWidget {
  const AdminCategoriesTab({super.key});

  @override
  State<AdminCategoriesTab> createState() => _AdminCategoriesTabState();
}

class _AdminCategoriesTabState extends State<AdminCategoriesTab> {
  List<AdminCategory>? _categories;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final cats = await context.read<AdminService>().fetchCategories();
      if (!mounted) return;
      setState(() {
        _categories = cats;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load categories.');
    }
  }

  Future<void> _openEditor([AdminCategory? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final iconCtrl = TextEditingController(text: existing?.icon ?? '');
    final orderCtrl = TextEditingController(
      text: '${existing?.sortOrder ?? ((_categories?.length ?? 0) + 1)}',
    );
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                existing == null ? 'New category' : 'Edit category',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Category name *'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: iconCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Icon / Emoji',
                        hintText: '📱 or Smartphone',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: orderCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Order'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) {
                          showAdminSnack(
                            context,
                            'Enter a category name.',
                            error: true,
                          );
                          return;
                        }
                        setSheet(() => saving = true);
                        try {
                          final order = int.tryParse(orderCtrl.text.trim());
                          final service = context.read<AdminService>();
                          if (existing == null) {
                            await service.createCategory(
                              name: name,
                              icon: iconCtrl.text.trim(),
                              sortOrder: order,
                            );
                          } else {
                            await service.updateCategory(
                              id: existing.id,
                              name: name,
                              icon: iconCtrl.text.trim(),
                              sortOrder: order,
                            );
                          }
                          if (sheetCtx.mounted) Navigator.of(sheetCtx).pop(true);
                        } on AdminServiceException catch (e) {
                          if (mounted) {
                            showAdminSnack(context, e.message, error: true);
                          }
                          setSheet(() => saving = false);
                        }
                      },
                child: Text(existing == null ? 'Add category' : 'Save changes'),
              ),
            ],
          ),
        ),
      ),
    );

    nameCtrl.dispose();
    iconCtrl.dispose();
    orderCtrl.dispose();
    if (saved == true && mounted) {
      showAdminSnack(
        context,
        existing == null ? 'Category added.' : 'Category updated.',
      );
      await _load();
    }
  }

  Future<void> _toggle(AdminCategory c) async {
    try {
      await context.read<AdminService>().updateCategory(
        id: c.id,
        name: c.name,
        icon: c.icon,
        isActive: !c.isActive,
        sortOrder: c.sortOrder,
      );
      if (!mounted) return;
      showAdminSnack(
        context,
        c.isActive ? 'Category hidden.' : 'Category shown.',
      );
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  Future<void> _delete(AdminCategory c) async {
    final msg = c.productCount > 0
        ? 'Delete "${c.name}"? ${c.productCount} product(s) will become uncategorised.'
        : 'Delete "${c.name}"?';
    final ok = await confirmAdminAction(
      context,
      title: 'Delete category?',
      message: msg,
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.read<AdminService>().deleteCategory(c.id);
      if (!mounted) return;
      showAdminSnack(context, 'Category deleted.');
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_categories == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _categories == null) {
      return AdminEmptyView(
        icon: Icons.category_outlined,
        title: 'Categories unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final list = _categories ?? const <AdminCategory>[];
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AmalColors.navy,
        foregroundColor: Colors.white,
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Add category'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: list.isEmpty
            ? ListView(
                children: const [
                  AdminEmptyView(
                    icon: Icons.category_outlined,
                    title: 'No categories yet',
                    message: 'Add your first product category to organise AMAL.',
                  ),
                ],
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                itemCount: list.length,
                itemBuilder: (context, index) {
                  final c = list[index];
                  return AdminCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      c.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  AdminBadge(
                                    label: c.isActive ? 'Visible' : 'Hidden',
                                    color: c.isActive
                                        ? AmalColors.success
                                        : AmalColors.muted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '/${c.slug} · ${c.productCount} product${c.productCount == 1 ? '' : 's'} · order ${c.sortOrder}',
                                style: const TextStyle(
                                  color: AmalColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => _openEditor(c),
                        ),
                        TextButton(
                          onPressed: () => _toggle(c),
                          child: Text(c.isActive ? 'Hide' : 'Show'),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 20,
                            color: AmalColors.danger,
                          ),
                          onPressed: () => _delete(c),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
