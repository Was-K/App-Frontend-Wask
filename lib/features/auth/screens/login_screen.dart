import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/wask_routes.dart';
import '../../../core/theme/wask_theme.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';

/// Inicio: "Quiero pedir" (cliente) o "Soy repartidor". El rol real lo decide
/// la cuenta; la opción solo adapta textos y el registro.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  late bool _asDelivery = context.read<AppStateProvider>().prefersDeliveryLogin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notice = context.read<AppStateProvider>().takeSessionNotice();
      if (notice != null && mounted) showSnack(context, notice);
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _setMode(bool asDelivery) {
    setState(() => _asDelivery = asDelivery);
    context.read<AppStateProvider>().setPrefersDeliveryLogin(asDelivery);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final appState = context.read<AppStateProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final asDelivery = _asDelivery;
    final error = await appState.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (error == null) {
      // RootGate cambia de pantalla solo; avisamos si la cuenta no es del tipo elegido.
      final user = appState.currentUser;
      if (user != null && asDelivery != user.isDelivery) {
        messenger.showSnackBar(SnackBar(
          content: Text(user.isDelivery
              ? 'Ingresaste con tu cuenta de repartidor.'
              : 'Esta cuenta es de cliente. Para repartir, crea una cuenta de repartidor.'),
        ));
      }
      return;
    }
    if (mounted) showSnack(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AppStateProvider>().isLoading;
    final accent = _asDelivery ? WaskColors.energyOrange : WaskColors.electricBlue;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: WaskLogo(size: 76)),
                    const SizedBox(height: 16),
                    const Text(
                      'WAS-K',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: _ModeCard(
                            icon: Icons.shopping_bag_rounded,
                            title: 'Quiero pedir',
                            subtitle: 'Tragos a tu puerta',
                            color: WaskColors.electricBlue,
                            selected: !_asDelivery,
                            onTap: () => _setMode(false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModeCard(
                            icon: Icons.delivery_dining_rounded,
                            title: 'Soy repartidor',
                            subtitle: 'Reparte y gana',
                            color: WaskColors.energyOrange,
                            selected: _asDelivery,
                            onTap: () => _setMode(true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _asDelivery
                          ? 'Recibe pedidos de licorerías aliadas, recógelos y entrégalos. Ingresa con tu cuenta aprobada.'
                          : 'Tus tragos favoritos en menos de 30 minutos.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: WaskColors.secondaryText, fontSize: 14),
                    ),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: Icon(Icons.alternate_email_rounded),
                      ),
                      validator: (v) =>
                          (v == null || !v.contains('@')) ? 'Ingresa un correo válido' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => isLoading ? null : _submit(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                        ),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Ingresa tu contraseña' : null,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: accent.withOpacity(0.35),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: isLoading ? null : _submit,
                      icon: Icon(_asDelivery ? Icons.delivery_dining_rounded : Icons.login_rounded, size: 20),
                      label: Text(
                        isLoading ? 'Ingresando…' : (_asDelivery ? 'Ingresar como repartidor' : 'Iniciar sesión'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.pushNamed(context, WaskRoutes.register, arguments: _asDelivery),
                      child: Text(_asDelivery ? '¿Quieres repartir con WAS-K? Postula aquí' : '¿No tienes cuenta? Regístrate'),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _asDelivery
                          ? 'Tu cuenta de repartidor se activa cuando el equipo de WAS-K aprueba tu solicitud.'
                          : 'Venta exclusiva para mayores de 18 años.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withOpacity(0.14) : WaskColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? color : WaskColors.border, width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              Icon(icon, size: 32, color: selected ? color : WaskColors.secondaryText),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
