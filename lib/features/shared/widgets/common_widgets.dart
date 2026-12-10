import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../models/app_models.dart';

/// Logo de marca dibujado (no depende de assets).
class WaskLogo extends StatelessWidget {
  const WaskLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: const LinearGradient(
          colors: [WaskColors.electricBlue, Color(0xFF6C3BFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: WaskColors.electricBlue.withOpacity(0.35), blurRadius: 24, offset: const Offset(0, 8)),
        ],
      ),
      child: Icon(Icons.local_bar_rounded, color: Colors.white, size: size * 0.52),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(message!, style: const TextStyle(color: WaskColors.secondaryText)),
          ],
        ],
      ),
    );
  }
}

/// Estado vacío / error con acción opcional. Dentro de un scroll para que
/// funcione el pull-to-refresh.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: (isError ? WaskColors.danger : WaskColors.electricBlue).withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 36, color: isError ? WaskColors.danger : WaskColors.electricBlue),
                  ),
                  const SizedBox(height: 16),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(subtitle!,
                        textAlign: TextAlign.center, style: const TextStyle(color: WaskColors.secondaryText)),
                  ],
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 18),
                    ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, required this.child, this.trailing, this.padding = 16});

  final String? title;
  final Widget child;
  final Widget? trailing;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: WaskColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WaskColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(title!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class AmountRow extends StatelessWidget {
  const AmountRow({super.key, required this.label, required this.value, this.bold = false, this.valueText});

  final String label;
  final double value;
  final bool bold;
  final String? valueText;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 17 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style.copyWith(color: bold ? null : WaskColors.secondaryText))),
          Text(valueText ?? money(value),
              style: style.copyWith(color: bold ? WaskColors.energyOrange : WaskColors.primaryText)),
        ],
      ),
    );
  }
}

/// Imagen de red con placeholder de marca.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, this.url, this.radius = 12, this.iconSize = 32});

  final String? url;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: WaskColors.surfaceHigh,
      alignment: Alignment.center,
      child: Icon(Icons.local_bar_rounded, size: iconSize, color: WaskColors.electricBlue.withOpacity(0.7)),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null
          ? placeholder
          : Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
              loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
            ),
    );
  }
}

/// Etiqueta de estado del pedido (vista cliente o repartidor).
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.order, this.forDelivery = false});

  final Order order;
  final bool forDelivery;

  @override
  Widget build(BuildContext context) {
    final (label, color) = orderStatusStyle(order, forDelivery: forDelivery);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

(String, Color) orderStatusStyle(Order order, {bool forDelivery = false}) {
  switch (order.status) {
    case OrderStatus.pending:
      return ('Esperando a la tienda', WaskColors.warning);
    case OrderStatus.approved:
      return (forDelivery ? 'En preparación' : 'Preparando tu pedido', WaskColors.electricBlue);
    case OrderStatus.processing:
      return (forDelivery ? 'Listo para recoger' : 'Listo en tienda', WaskColors.electricBlue);
    case OrderStatus.shipped:
      return ('En camino', const Color(0xFFA06BFF));
    case OrderStatus.delivered:
      return ('Entregado', WaskColors.success);
    case OrderStatus.cancelled:
      return ('Cancelado', WaskColors.danger);
    default:
      return (order.status, WaskColors.secondaryText);
  }
}

/// Botones de contacto: llamar y WhatsApp.
class ContactButtons extends StatelessWidget {
  const ContactButtons({super.key, required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    final normalized = normalizePhone(phone);
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => openExternal(context, Uri.parse('tel:$normalized')),
            icon: const Icon(Icons.call_rounded, size: 18),
            label: const Text('Llamar'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => openExternal(
              context,
              Uri.parse('https://wa.me/${normalized.replaceAll('+', '')}'),
            ),
            icon: const Icon(Icons.chat_rounded, size: 18),
            label: const Text('WhatsApp'),
          ),
        ),
      ],
    );
  }
}

Future<void> openMaps(BuildContext context, String address) {
  return openExternal(
    context,
    Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('$address, Lima, Perú')}'),
  );
}

Future<void> openExternal(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) throw Exception('no handler');
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('No se pudo abrir la aplicación en este dispositivo.')));
  }
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
