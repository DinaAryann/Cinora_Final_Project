import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'app_settings.dart';

class AvatarService {
  static final _picker = ImagePicker();

  /// Picks a photo, saves a copy inside the app, and uses it as the avatar.
  static Future<bool> pick(ImageSource source) async {
    final x = await _picker.pickImage(
      source: source,
      maxWidth: 900,
      maxHeight: 900,
      imageQuality: 85,
    );
    if (x == null) return false;
    final dir = await getApplicationDocumentsDirectory();
    final dest = File(
        '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await File(x.path).copy(dest.path);
    final old = AppSettings.instance.avatarPath;
    await AppSettings.instance
        .update(() => AppSettings.instance.avatarPath = dest.path);
    if (old.isNotEmpty) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
    return true;
  }

  static Future<void> remove() async {
    final old = AppSettings.instance.avatarPath;
    await AppSettings.instance
        .update(() => AppSettings.instance.avatarPath = '');
    if (old.isNotEmpty) {
      try {
        await File(old).delete();
      } catch (_) {}
    }
  }
}