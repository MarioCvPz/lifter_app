import 'package:flutter/material.dart';

import '../../models/models.dart';

/// Menú del rol de un usuario en la lista del admin.
///
/// Todos son usuarios siempre, así que "Usuario" sale marcado y no se puede
/// tocar. Lo único que se activa o desactiva es "Entrenador": al pulsarlo se
/// llama a [onChanged] con el rol nuevo (`trainer` o `user`).
class RoleMenu extends StatelessWidget {
  const RoleMenu({super.key, required this.role, required this.onChanged});

  /// Rol actual: [UserRole.user] o [UserRole.trainer].
  final UserRole role;
  final ValueChanged<UserRole> onChanged;

  bool get _isTrainer => role == UserRole.trainer;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<UserRole>(
      tooltip: 'Cambiar rol',
      // Solo hay una opción activa: la contraria a la que tiene ahora.
      onSelected: onChanged,
      itemBuilder: (_) => [
        const CheckedPopupMenuItem(
          enabled: false,
          checked: true,
          child: Text('Usuario'),
        ),
        CheckedPopupMenuItem(
          value: _isTrainer ? UserRole.user : UserRole.trainer,
          checked: _isTrainer,
          child: const Text('Entrenador'),
        ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Text(role.label), const Icon(Icons.arrow_drop_down)],
      ),
    );
  }
}
