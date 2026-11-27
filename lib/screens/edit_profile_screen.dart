import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/app_settings.dart';
import '../services/user_session.dart';
import '../theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/booking_widgets.dart';
import '../widgets/avatar_circle.dart';
import '../services/auth_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const colors = [
    0xFF8E1220, 0xFF5C1018, 0xFFB5651D, 0xFF2E7D6B,
    0xFF3A5BA0, 0xFF6A3D9A, 0xFFC2185B, 0xFF455A64,
  ];

  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
      text: UserSession.name == 'Guest' ? '' : UserSession.name);
  late final TextEditingController _phone =
      TextEditingController(text: AppSettings.instance.phone);
  late int _color = AppSettings.instance.avatarColor;
    late final TextEditingController _city =
      TextEditingController(text: AppSettings.instance.city);
        late final TextEditingController _bio =
      TextEditingController(text: AppSettings.instance.bio);

  String get _initials {
    final s = _name.text
        .trim()
        .split(' ')
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return s.isEmpty ? '?' : s;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    UserSession.name = _name.text.trim();
        AuthService.instance.updateName(UserSession.name);
    AppSettings.instance.update(() {
      AppSettings.instance.phone = _phone.text.trim();
            AppSettings.instance.bio = _bio.text.trim();
            if (_city.text.trim().isNotEmpty) {
        AppSettings.instance.city = _city.text.trim();
      }
      AppSettings.instance.avatarColor = _color;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile updated')));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: flowAppBar(context, 'Edit Profile'),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
                     Center(
              child: GestureDetector(
                onTap: () => showAvatarPicker(context),
                child: Stack(
                  children: [
                    AvatarCircle(
                        size: 112, initials: _initials, color: Color(_color)),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: cs.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.surface, width: 3),
                        ),
                        child: const Icon(Icons.camera_alt,
                            color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: () => showAvatarPicker(context),
                child: const Text('Change photo'),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final c in colors)
                    GestureDetector(
                      onTap: () => setState(() => _color = c),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: _color == c
                                  ? cs.onSurface
                                  : Colors.transparent,
                              width: 2.5),
                        ),
                        child: _color == c
                            ? const Icon(Icons.check,
                                color: Colors.white, size: 18)
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Enter your name'
                  : null,
              decoration: inputDeco(context, 'Full name', Icons.person_outline),
            ),
            const SizedBox(height: 14),
            TextFormField(
              initialValue: UserSession.email,
              enabled: false,
              decoration: inputDeco(context, 'Email', Icons.mail_outline),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
              child: Text('Your email is your account ID and cannot be changed.',
                  style: TextStyle(
                      fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              validator: (v) {
                final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                if (d.isEmpty) return null;
                return (d.length < 7 || d.length > 15)
                    ? 'Enter a valid phone number'
                    : null;
              },
              decoration: inputDeco(
                  context, 'Phone number (used at checkout)', Icons.phone_outlined),
            ),
                        const SizedBox(height: 14),
            TextFormField(
              controller: _city,
              textCapitalization: TextCapitalization.words,
              decoration: inputDeco(context, 'City', Icons.location_on_outlined),
            ),
                        const SizedBox(height: 14),
            TextFormField(
              controller: _bio,
              maxLength: 120,
              maxLines: 3,
              decoration:
                  inputDeco(context, 'Write a short bio...', Icons.edit_note),
            ),
            const SizedBox(height: 14),
            PrimaryButton(label: 'Save Changes', onTap: _save),
          ],
        ),
      ),
    );
  }
}