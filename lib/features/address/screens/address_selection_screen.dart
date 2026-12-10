import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/wask_theme.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';

class AddressSelectionScreen extends StatefulWidget {
  const AddressSelectionScreen({super.key, this.pickForCheckout = false});

  /// true: al elegir una dirección vuelve al checkout.
  final bool pickForCheckout;

  @override
  State<AddressSelectionScreen> createState() => _AddressSelectionScreenState();
}

class _AddressSelectionScreenState extends State<AddressSelectionScreen> {
  Future<void> _openForm() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WaskColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _AddressForm(),
    );
    if (saved == true && widget.pickForCheckout && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final addresses = appState.addresses;
    final selectedId = appState.selectedAddress?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis direcciones')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Nueva dirección'),
      ),
      body: addresses.isEmpty
          ? MessageView(
              icon: Icons.location_off_outlined,
              title: 'Aún no tienes direcciones',
              subtitle: 'Repartimos en ${AppConfig.coverageDistricts.join(', ')}.',
              actionLabel: 'Agregar dirección',
              onAction: _openForm,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                for (final address in addresses)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: WaskColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: address.id == selectedId ? WaskColors.electricBlue : WaskColors.border,
                        width: address.id == selectedId ? 1.5 : 1,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      leading: Icon(
                        address.label == 'Trabajo' ? Icons.work_outline_rounded : Icons.home_outlined,
                        color: address.id == selectedId ? WaskColors.electricBlue : WaskColors.secondaryText,
                      ),
                      title: Text(address.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(address.formatted),
                      trailing: IconButton(
                        tooltip: 'Eliminar',
                        onPressed: () => appState.removeAddress(address.id),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                      onTap: () async {
                        await appState.selectAddress(address.id);
                        if (context.mounted && widget.pickForCheckout) Navigator.pop(context);
                      },
                    ),
                  ),
              ],
            ),
    );
  }
}

class _AddressForm extends StatefulWidget {
  const _AddressForm();

  @override
  State<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<_AddressForm> {
  final _formKey = GlobalKey<FormState>();
  final _street = TextEditingController();
  final _reference = TextEditingController();
  String _label = 'Casa';
  String _district = AppConfig.coverageDistricts.first;

  @override
  void dispose() {
    _street.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await context.read<AppStateProvider>().addAddress(
          label: _label,
          street: _street.text,
          district: _district,
          reference: _reference.text,
        );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Nueva dirección', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Casa', label: Text('Casa')),
                ButtonSegment(value: 'Trabajo', label: Text('Trabajo')),
                ButtonSegment(value: 'Otro', label: Text('Otro')),
              ],
              selected: {_label},
              onSelectionChanged: (s) => setState(() => _label = s.first),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _street,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Dirección', hintText: 'Av. Brasil 1234, Dpto 402'),
              validator: (v) => (v == null || v.trim().length < 5) ? 'Ingresa calle y número' : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _district,
              decoration: const InputDecoration(labelText: 'Distrito'),
              items: [
                for (final d in AppConfig.coverageDistricts) DropdownMenuItem(value: d, child: Text(d)),
              ],
              onChanged: (v) => setState(() => _district = v ?? _district),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _reference,
              decoration: const InputDecoration(labelText: 'Referencia (opcional)', hintText: 'Frente al parque'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: _save, child: const Text('Guardar dirección')),
          ],
        ),
      ),
    );
  }
}
