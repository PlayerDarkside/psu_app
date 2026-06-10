import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/forum_topic.dart';
import '../../models/user.dart';
import '../../services/api_service.dart';

class CreateThreadScreen extends StatefulWidget {
  final User user;

  const CreateThreadScreen({super.key, required this.user});

  @override
  State<CreateThreadScreen> createState() => _CreateThreadScreenState();
}

class _CreateThreadScreenState extends State<CreateThreadScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final Set<String> _selectedTopics = <String>{};
  final List<_PickedForumImage> _pickedImages = [];
  bool _hasTopicError = false;
  bool _isCreating = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _createThread() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty ||
        (content.isEmpty && _pickedImages.isEmpty) ||
        _selectedTopics.isEmpty) {
      setState(() {
        _hasTopicError = _selectedTopics.isEmpty;
      });
      return;
    }

    setState(() {
      _isCreating = true;
      _hasTopicError = false;
    });

    try {
      final imageUrls = await _uploadPickedImages();
      final post = await ApiService.createForumPost(
        title: title,
        content: content,
        topics: ForumTopics.categories.where(_selectedTopics.contains).toList(),
        authorName: widget.user.name,
        authorId: widget.user.id,
        imageUrls: imageUrls,
      );

      if (!mounted) return;

      if (post != null) {
        Navigator.pop(context, post.moderationStatus);
        return;
      }
    } catch (_) {
      // The snackbar below gives the same recovery path for upload and create.
    }

    if (!mounted) return;
    setState(() {
      _isCreating = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Не удалось создать тему. Проверьте соединение и попробуйте ещё раз.',
        ),
      ),
    );
  }

  Future<List<String>> _uploadPickedImages() async {
    final imageUrls = <String>[];
    for (final image in _pickedImages) {
      imageUrls.add(
        await ApiService.uploadForumImage(
          fileName: image.file.name,
          bytes: image.bytes,
        ),
      );
    }
    return imageUrls;
  }

  Future<void> _pickImagesFromGallery() async {
    final files = await _imagePicker.pickMultiImage(imageQuality: 85);
    if (!mounted || files.isEmpty) return;
    final picked = <_PickedForumImage>[];
    for (final file in files) {
      picked.add(
        _PickedForumImage(file: file, bytes: await file.readAsBytes()),
      );
    }
    setState(() {
      _pickedImages.addAll(picked);
    });
  }

  Future<void> _pickImageFromCamera() async {
    final file = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (!mounted || file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _pickedImages.add(_PickedForumImage(file: file, bytes: bytes));
    });
  }

  void _showImageSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Выбрать из галереи'),
              onTap: () {
                Navigator.pop(context);
                unawaited(_pickImagesFromGallery());
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Сделать фото'),
              onTap: () {
                Navigator.pop(context);
                unawaited(_pickImageFromCamera());
              },
            ),
          ],
        ),
      ),
    );
  }

  void _removePickedImage(int index) {
    setState(() {
      _pickedImages.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Новая тема')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            TextField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Заголовок'),
            ),
            const SizedBox(height: 16),
            InputDecorator(
              decoration: InputDecoration(
                labelText: 'Темы',
                errorText: _hasTopicError ? 'Выберите хотя бы одну тему' : null,
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ForumTopics.categories.map((topic) {
                  final isSelected = _selectedTopics.contains(topic);

                  return FilterChip(
                    label: Text(topic),
                    selected: isSelected,
                    onSelected: _isCreating
                        ? null
                        : (selected) {
                            setState(() {
                              _hasTopicError = false;
                              if (selected) {
                                _selectedTopics.add(topic);
                              } else {
                                _selectedTopics.remove(topic);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _contentController,
              minLines: 8,
              maxLines: 14,
              decoration: const InputDecoration(
                labelText: 'Сообщение',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: _isCreating ? null : _showImageSourceSheet,
              icon: const Icon(Icons.add_photo_alternate_rounded),
              label: const Text('Прикрепить изображения'),
            ),
            if (_pickedImages.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _pickedImages.length; i++)
                    _ImagePreviewTile(
                      image: Image.memory(
                        _pickedImages[i].bytes,
                        fit: BoxFit.cover,
                      ),
                      onRemove: () => _removePickedImage(i),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _isCreating ? null : _createThread,
            child: _isCreating
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Создать тему'),
          ),
        ),
      ),
    );
  }
}

class _PickedForumImage {
  final XFile file;
  final Uint8List bytes;

  const _PickedForumImage({required this.file, required this.bytes});
}

class _ImagePreviewTile extends StatelessWidget {
  final Image image;
  final VoidCallback onRemove;

  const _ImagePreviewTile({required this.image, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 104,
            height: 104,
            color: colorScheme.surfaceContainerHighest,
            child: image,
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: Material(
            color: colorScheme.surface.withValues(alpha: 0.86),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 18),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
