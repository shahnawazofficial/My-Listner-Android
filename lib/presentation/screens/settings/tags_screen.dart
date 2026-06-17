import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/core/theme/app_theme.dart';
import 'package:my_listener/core/theme/custom_theme_provider.dart';
import 'package:my_listener/domain/entities/tag_entity.dart';
import 'package:my_listener/presentation/providers/tag_provider.dart';

class TagsScreen extends ConsumerStatefulWidget {
  const TagsScreen({super.key});

  @override
  ConsumerState<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends ConsumerState<TagsScreen> {
  final _tagNameController = TextEditingController();
  String _selectedColor = '#6366F1'; // Default Indigo color

  final List<String> _presetColors = [
    '#6366F1', // Indigo
    '#EC4899', // Pink
    '#3B82F6', // Blue
    '#10B981', // Green
    '#F59E0B', // Amber
    '#EF4444', // Red
    '#8B5CF6', // Purple
    '#06B6D4', // Cyan
  ];

  @override
  void dispose() {
    _tagNameController.dispose();
    super.dispose();
  }

  void _showCreateTagDialog() {
    _tagNameController.clear();
    setState(() => _selectedColor = _presetColors.first);

    showDialog<void>(
      context: context,
      builder: (ctx) {
        final customTheme = ref.read(customThemeProvider);

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0C1327),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text(
                'Create New Tag',
                style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _tagNameController,
                    autofocus: true,
                    style: const TextStyle(fontFamily: 'Nunito', color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Tag name',
                      hintStyle: const TextStyle(color: Colors.white30),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: Colors.white.withAlpha(20)),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: customTheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Select Color',
                    style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w600, color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    width: double.maxFinite,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _presetColors.length,
                      itemBuilder: (context, i) {
                        final colorHex = _presetColors[i];
                        final isSelected = _selectedColor == colorHex;
                        final color = Color(int.parse(colorHex.replaceAll('#', '0xFF')));

                        return GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setDialogState(() => _selectedColor = colorHex);
                            setState(() => _selectedColor = colorHex);
                          },
                          child: Container(
                            width: 32,
                            height: 32,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? Colors.white : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: isSelected
                                ? const Icon(Icons.check, color: Colors.white, size: 16)
                                : null,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
                  onPressed: () => Navigator.pop(context),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = _tagNameController.text.trim();
                    if (name.isEmpty) return;
                    HapticFeedback.mediumImpact();
                    await ref.read(tagManagerProvider.notifier).createTag(
                          name: name,
                          colorHex: _selectedColor,
                        );
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: customTheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text('Create', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _deleteTag(TagEntity tag) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0C1327),
        title: const Text('Delete Tag', style: TextStyle(color: Colors.white, fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to delete "${tag.name}"?', style: const TextStyle(color: Colors.white70, fontFamily: 'Nunito')),
        actions: [
          TextButton(
            child: const Text('Cancel', style: TextStyle(fontFamily: 'Nunito')),
            onPressed: () => Navigator.pop(ctx, false),
          ),
          TextButton(
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent, fontFamily: 'Nunito', fontWeight: FontWeight.w700)),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (confirm == true) {
      HapticFeedback.mediumImpact();
      await ref.read(tagManagerProvider.notifier).deleteTag(tag.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tagsAsync = ref.watch(allTagsProvider);
    final customTheme = ref.watch(customThemeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Tags',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateTagDialog,
        backgroundColor: customTheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: tagsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading tags: $err')),
        data: (tags) {
          if (tags.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.style_outlined, size: 64, color: customTheme.textSecondary.withAlpha(80)),
                  const SizedBox(height: 16),
                  Text(
                    'No tags created yet',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: customTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tap the button below to add your first tag.',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      color: customTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: tags.length,
            itemBuilder: (context, index) {
              final tag = tags[index];
              final color = Color(int.parse(tag.colorHex.replaceAll('#', '0xFF')));

              return Card(
                color: customTheme.cardBg,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: customTheme.cardBorder),
                ),
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  title: Text(
                    tag.name,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w700,
                      color: customTheme.textPrimary,
                    ),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: Colors.redAccent.withAlpha(200)),
                    onPressed: () => _deleteTag(tag),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
