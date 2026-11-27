import 'dart:io';
import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:image_picker/image_picker.dart';
import '../services/app_settings.dart';
import '../services/avatar_service.dart';
import '../services/user_session.dart';
import '../theme.dart';

/// The user's photo, or their initials on a colored circle.
class AvatarCircle extends StatelessWidget {
  final double size;
  final String? initials;
  final Color? color;
  const AvatarCircle({super.key, required this.size, this.initials, this.color});

  String get _autoInitials {
    final s = UserSession.name
        .trim()
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return s.isEmpty ? '?' : s;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) {
        final path = AppSettings.instance.avatarPath;
        final hasPhoto = path.isNotEmpty && File(path).existsSync();
        return Container(
          width: size,
          height: size,
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color ?? Color(AppSettings.instance.avatarColor),
            border: Border.all(
                color: cs.onSurface.withValues(alpha: 0.12),
                width: size > 100 ? 3 : 2),
          ),
          child: hasPhoto
              ? Image.file(File(path),
                  key: ValueKey(path),
                  width: size,
                  height: size,
                  fit: BoxFit.cover)
              : Text(initials ?? _autoInitials,
                  style: AppTheme.serif(size * 0.36, Colors.white)),
        );
      },
    );
  }
}

void showAvatarPicker(BuildContext context) {
  final cs = Theme.of(context).colorScheme;

  Future<void> run(BuildContext sheet, Future<void> Function() job) async {
    Navigator.pop(sheet);
    try {
      await job();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not open the photo picker')));
      }
    }
  }

  showModalBottomSheet(
    context: context,
    backgroundColor: cs.surface,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text('Profile photo', style: AppTheme.serif(22, cs.onSurface)),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            onTap: () =>
                run(sheet, () => AvatarService.pick(ImageSource.gallery)),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take a photo'),
            onTap: () =>
                run(sheet, () => AvatarService.pick(ImageSource.camera)),
          ),
          if (AppSettings.instance.avatarPath.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove photo'),
              onTap: () => run(sheet, AvatarService.remove),
            ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}