import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import '../services/user_session.dart';
import 'admin_shell.dart';
import 'main_shell.dart';

/// Which app the signed-in person sees.
Widget homeForSession() {
  if (UserSession.isSuperAdmin) return const SuperAdminShell();
  if (UserSession.isCinemaAdmin) return const AdminShell();
  return const MainShell();
}