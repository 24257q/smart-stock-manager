import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../models/category_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/category_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/responsive.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/list_item_card.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/status_badge.dart';

class CategoryListScreen extends StatefulWidget {
  const CategoryListScreen({super.key});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  final CategoryService _categoryService = CategoryService();

  bool _isLoading = true;
  String? _errorMessage;
  List<CategoryModel> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final categories = await _categoryService.getCategories();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Impossible de charger les catégories';
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmDelete(CategoryModel category) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la catégorie'),
        content: Text('Voulez-vous vraiment supprimer cette catégorie ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _categoryService.deleteCategory(category.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catégorie supprimée avec succès')),
        );
        _loadCategories();
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Une erreur est survenue lors de la suppression'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<AuthProvider>().canManageCategories;

    return Scaffold(
      appBar: AppBar(title: const Text('Catégories')),
      body: _isLoading
          ? const LoadingView(message: 'Chargement des catégories...')
          : _errorMessage != null
              ? ErrorView(message: _errorMessage!, onRetry: _loadCategories)
              : _categories.isEmpty
                  ? EmptyView(
                      message: 'Aucune catégorie disponible.',
                      buttonLabel:
                          canManage ? 'Ajouter une catégorie' : null,
                      onButtonPressed: canManage
                          ? () async {
                              final created =
                                  await context.push<bool>('/categories/new');
                              if (created == true) {
                                _loadCategories();
                              }
                            }
                          : null,
                    )
                  : RefreshIndicator(
                      onRefresh: _loadCategories,
                      child: ListView.separated(
                        padding: EdgeInsets.all(Responsive.pagePadding(context)),
                        itemCount: _categories.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final category = _categories[index];
                          return ListItemCard(
                            title: category.name,
                            subtitle: category.description,
                            leadingIcon: Icons.category_outlined,
                            leadingColor: AppColors.statPurple,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(
                                  label: category.active ? 'Actif' : 'Inactif',
                                  variant: category.active
                                      ? StatusBadgeVariant.success
                                      : StatusBadgeVariant.neutral,
                                ),
                                if (canManage) ...[
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 20),
                                    color: AppColors.danger,
                                    onPressed: () => _confirmDelete(category),
                                  ),
                                ],
                              ],
                            ),
                            onTap: canManage
                                ? () async {
                                    final updated = await context.push<bool>(
                                        '/categories/${category.id}/edit');
                                    if (updated == true) {
                                      _loadCategories();
                                    }
                                  }
                                : null,
                          );
                        },
                      ),
                    ),
      floatingActionButton: canManage
          ? FloatingActionButton(
              onPressed: () async {
                final created = await context.push<bool>('/categories/new');
                if (created == true) {
                  _loadCategories();
                }
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
