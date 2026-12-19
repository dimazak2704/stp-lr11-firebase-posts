import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/image_storage.dart';
import '../data/post.dart';
import '../data/posts_repository.dart';
import 'posts_screen.dart';

/// Створення нового запису або редагування свого.
class PostFormScreen extends StatefulWidget {
  const PostFormScreen({
    super.key,
    required this.user,
    required this.posts,
    required this.images,
    this.post,
    this.picker,
  });

  final User user;
  final PostsRepository posts;
  final ImageStorage images;
  final Post? post; // null — новий запис
  final ImagePicker? picker;

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.post?.title);
  late final _text = TextEditingController(text: widget.post?.text);
  File? _photo; // нове фото, ще не завантажене
  double? _progress; // null — завантаження не йде
  bool _saving = false;

  bool get _editing => widget.post != null;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await (widget.picker ?? ImagePicker()).pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked != null) setState(() => _photo = File(picked.path));
  }

  /// Завантажує фото у Storage і показує прогрес.
  Future<UploadedImage> _uploadPhoto(File file) async {
    final task = widget.images.upload(file, uid: widget.user.uid);
    final sub = task.snapshotEvents.listen((snapshot) {
      if (mounted) setState(() => _progress = uploadProgress(snapshot));
    });
    try {
      return await widget.images.finish(task);
    } finally {
      await sub.cancel();
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final old = widget.post;
    UploadedImage? uploaded;
    try {
      // 1. Спочатку файл у Storage, 2. потім URL у документ Firestore.
      if (_photo != null) {
        setState(() => _progress = 0);
        uploaded = await _uploadPhoto(_photo!);
      }
      final imageUrl = uploaded?.url ?? old?.imageUrl;
      final imagePath = uploaded?.path ?? old?.imagePath;
      if (old == null) {
        await widget.posts.addPost(
          ownerId: widget.user.uid,
          ownerEmail: widget.user.email ?? '',
          title: _title.text,
          text: _text.text,
          imageUrl: imageUrl,
          imagePath: imagePath,
        );
      } else {
        await widget.posts.updatePost(
          old.id,
          title: _title.text,
          text: _text.text,
          imageUrl: imageUrl,
          imagePath: imagePath,
        );
        // Старе фото більше ніде не використовується.
        if (uploaded != null && old.imagePath != null) {
          unawaited(widget.images.delete(old.imagePath!));
        }
      }
      if (mounted) Navigator.of(context).pop();
    } on FirebaseException catch (e) {
      // Документ не записався — не лишаємо «сироту» у Storage.
      if (uploaded != null) unawaited(widget.images.delete(uploaded.path));
      if (!mounted) return;
      setState(() {
        _saving = false;
        _progress = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(firebaseMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final oldUrl = widget.post?.imageUrl;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Редагування' : 'Новий запис'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('title'),
              controller: _title,
              enabled: !_saving,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Заголовок',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'Введіть заголовок' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('text'),
              controller: _text,
              enabled: !_saving,
              minLines: 3,
              maxLines: 6,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Текст',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ColoredBox(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: _photo != null
                      ? Image.file(_photo!, fit: BoxFit.cover)
                      : oldUrl != null
                          ? Image.network(oldUrl, fit: BoxFit.cover)
                          : const Center(
                              child: Icon(Icons.image_outlined, size: 48),
                            ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('pick-photo'),
              onPressed: _saving ? null : _pickPhoto,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                _photo == null && oldUrl == null
                    ? 'Додати фото'
                    : 'Змінити фото',
              ),
            ),
            if (_progress != null) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 6),
              Text(
                _progress! < 1
                    ? 'Завантаження фото: ${(_progress! * 100).round()} %'
                    : 'Фото завантажено, зберігаю запис…',
                key: const Key('upload-progress'),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(_editing ? 'Зберегти зміни' : 'Опублікувати'),
            ),
          ],
        ),
      ),
    );
  }
}
