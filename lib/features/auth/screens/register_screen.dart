import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/wask_theme.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/wask_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.initialAsDelivery = false});

  /// Abre el formulario en modo "Quiero repartir" (desde "Soy repartidor").
  final bool initialAsDelivery;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late bool _asDelivery = widget.initialAsDelivery;
  bool _isAdult = false;
  bool _obscure = true;

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isAdult) {
      showSnack(context, 'Debes confirmar que eres mayor de 18 años.');
      return;
    }
    FocusScope.of(context).unfocus();
    final error = await context.read<AppStateProvider>().register(
          asDelivery: _asDelivery,
          firstName: _firstName.text,
          lastName: _lastName.text,
          email: _email.text,
          password: _password.text,
          phone: _phone.text,
        );
    if (!mounted) return;
    if (error != null) {
      showSnack(context, error);
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: WaskColors.surface,
        icon: Icon(
          _asDelivery ? Icons.hourglass_top_rounded : Icons.check_circle_rounded,
          color: _asDelivery ? WaskColors.warning : WaskColors.success,
          size: 40,
        ),
        title: Text(_asDelivery ? 'Solicitud enviada' : '¡Cuenta creada!'),
        content: Text(
          _asDelivery
              ? 'El equipo de WAS-K revisará tus datos y activará tu cuenta de repartidor. Te contactaremos al ${_phone.text.trim()}.'
              : 'Ya puedes iniciar sesión con tu correo y contraseña.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido')),
        ],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AppStateProvider>().isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, icon: Icon(Icons.shopping_bag_rounded), label: Text('Quiero pedir')),
                    ButtonSegment(value: true, icon: Icon(Icons.delivery_dining_rounded), label: Text('Quiero repartir')),
                  ],
                  selected: {_asDelivery},
                  onSelectionChanged: (s) => setState(() => _asDelivery = s.first),
                ),
                const SizedBox(height: 12),
                Text(
                  _asDelivery
                      ? 'Reparte pedidos de licorerías aliadas y cobra por cada entrega. Necesitas DNI, ser mayor de 18 años, '
                          'moto o bici y un celular con datos. Tu cuenta se activa cuando WAS-K aprueba tu solicitud.'
                      : 'Pide en licorerías de Jesús María, Lince y Pueblo Libre.',
                  style: const TextStyle(color: WaskColors.secondaryText),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _firstName,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Nombre'),
                        validator: _required,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _lastName,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Apellido'),
                        validator: _required,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Correo electrónico', prefixIcon: Icon(Icons.email_outlined)),
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value) ? null : 'Correo inválido';
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Celular',
                    prefixIcon: const Icon(Icons.phone_iphone_rounded),
                    helperText: _asDelivery
                        ? 'Lo usarán la tienda y el cliente para coordinar.'
                        : 'El repartidor te llamará aquí si necesita ubicarte.',
                  ),
                  validator: (v) {
                    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    return digits.length < 9 ? 'Ingresa un celular de 9 dígitos' : null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    helperText: 'Mínimo 10 caracteres',
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 10) ? 'Mínimo 10 caracteres' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirm,
                  obscureText: _obscure,
                  decoration: const InputDecoration(labelText: 'Confirmar contraseña', prefixIcon: Icon(Icons.lock_reset_rounded)),
                  validator: (v) => v != _password.text ? 'Las contraseñas no coinciden' : null,
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  value: _isAdult,
                  onChanged: (v) => setState(() => _isAdult = v ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Confirmo que soy mayor de 18 años'),
                ),
                const SizedBox(height: 12),
                WaskButton(
                  label: isLoading ? 'Creando cuenta…' : (_asDelivery ? 'Enviar solicitud' : 'Crear cuenta'),
                  expanded: true,
                  onPressed: isLoading ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
