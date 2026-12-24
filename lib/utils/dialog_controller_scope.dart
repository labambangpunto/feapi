import 'package:material_ui/material_ui.dart';

/// Membungkus konten dialog agar setiap [ChangeNotifier] (seperti
/// [TextEditingController]) baru di-dispose ketika dialog benar-benar selesai
/// keluar dari widget tree, bukan saat `showDialog` baru mulai ditutup
/// (ketika animasi keluar dan penutupan keyboard masih berlangsung).
class DialogControllerScope extends StatefulWidget {
  final List<ChangeNotifier> controllers;
  final Widget child;

  const DialogControllerScope({
    super.key,
    required this.controllers,
    required this.child,
  });

  @override
  State<DialogControllerScope> createState() => _DialogControllerScopeState();
}

class _DialogControllerScopeState extends State<DialogControllerScope> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
