import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/wask_routes.dart';
import '../../../core/theme/wask_theme.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';

/// Pestaña "Cuenta" (cliente y repartidor).
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, this.header});

  /// Contenido extra arriba (p. ej. estadísticas del repartidor).
  final Widget? header;

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: WaskColors.surface,
        title: const Text('¿Cerrar sesión?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cerrar sesión')),
        ],
      ),
    );
    if (confirm == true && context.mounted) await context.read<AppStateProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final user = appState.currentUser;
    final isDelivery = user?.isDelivery ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: WaskColors.electricBlue.withOpacity(0.18),
                  child: Text(
                    (user?.firstName.isNotEmpty ?? false) ? user!.firstName[0].toUpperCase() : '?',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: WaskColors.electricBlue),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.name ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(user?.email ?? '', style: const TextStyle(color: WaskColors.secondaryText)),
                      if (isDelivery)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text('Repartidor WAS-K',
                              style: TextStyle(color: WaskColors.energyOrange, fontWeight: FontWeight.w700)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (header != null) ...[const SizedBox(height: 12), header!],
          const SizedBox(height: 12),
          _Option(
            icon: Icons.person_outline_rounded,
            title: 'Datos personales',
            subtitle: user?.phone == null ? 'Agrega tu celular' : 'Celular ${user!.phone}',
            onTap: () => Navigator.pushNamed(context, WaskRoutes.profile),
          ),
          if (!isDelivery)
            _Option(
              icon: Icons.location_on_outlined,
              title: 'Direcciones de entrega',
              subtitle: '${appState.addresses.length} guardada(s)',
              onTap: () => Navigator.pushNamed(context, WaskRoutes.addresses),
            ),
          _Option(
            icon: Icons.support_agent_rounded,
            title: 'Ayuda',
            subtitle: isDelivery ? 'Soporte para repartidores' : 'Problemas con un pedido',
            onTap: () => showSnack(
              context,
              isDelivery
                  ? 'Escríbenos por WhatsApp al equipo de operaciones WAS-K.'
                  : 'Desde el detalle del pedido puedes contactar a la tienda o al repartidor.',
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: WaskColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WaskColors.border),
      ),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

/// Editar nombre y celular (PATCH /users/me).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _phone;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppStateProvider>().currentUser;
    _firstName = TextEditingController(text: user?.firstName ?? '');
    _lastName = TextEditingController(text: user?.lastName ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final error = await context.read<AppStateProvider>().updateProfile(
          firstName: _firstName.text,
          lastName: _lastName.text,
          phone: _phone.text,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    showSnack(context, error ?? 'Datos actualizados');
    if (error == null) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AppStateProvider>().currentUser?.email ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Datos personales')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _firstName,
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _lastName,
              decoration: const InputDecoration(labelText: 'Apellido'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Celular'),
              validator: (v) =>
                  (v ?? '').replaceAll(RegExp(r'\D'), '').length < 9 ? 'Ingresa un celular de 9 dígitos' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              initialValue: email,
              enabled: false,
              decoration: const InputDecoration(labelText: 'Correo (no editable)'),
            ),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Guardando…' : 'Guardar')),
          ],
        ),
      ),
    );
  }
}
