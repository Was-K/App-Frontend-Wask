# CLAUDE.md — App-Frontend-Wask (Móvil / Flutter)

> Contexto para asistentes de IA. App móvil de **clientes** (`CUSTOMER`) y **repartidores** (`DELIVERY`).
> Consume `API-Wask` (su `CLAUDE.md` es la fuente de verdad del contrato).

## Qué es

Una sola app con dos experiencias según el rol del usuario que inicia sesión:
- **Cliente**: ve licorerías abiertas y sus productos, arma un carrito (de UNA tienda), pide con pago
  contra entrega y sigue el pedido en tiempo real (historial de estados, datos del repartidor).
- **Repartidor**: ve pedidos disponibles (aceptados por la tienda y sin repartidor), los acepta,
  marca "recogido" y "entregado", llama/WhatsApp al cliente o a la tienda y abre la dirección en Maps.
- ADMIN y BUSINESS_OWNER no entran aquí (se les indica usar el portal web).

## Stack

- Flutter 3.24 (Dart ^3.5.3), Material 3, tema oscuro (`WaskTheme.darkTheme`)
- Estado: `provider` · Red: `http` · Sesión/direcciones: `shared_preferences` · `url_launcher` (tel, WhatsApp, Maps)
- Sin Firebase ni Google Maps SDK (se quitaron: no se usaban).

## Comandos

```bash
flutter pub get
flutter run                                                     # emulador Android → http://10.0.2.2:3000/api/v1
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000/api/v1   # celular físico (IP de la PC)
flutter analyze && flutter test
flutter build apk --release --dart-define=API_BASE_URL=https://<api-produccion>/api/v1
```

## Estructura

```
lib/
├── main.dart                     # providers + onGenerateRoute + RootGate (login | CustomerShell | DeliveryShell)
├── core/
│   ├── config/app_config.dart    # API_BASE_URL, delivery S/7 gratis desde S/80, distritos de cobertura
│   ├── network/                  # api_client (Bearer, refresh 1 vez, onSessionExpired), token_storage
│   ├── navigation/wask_routes.dart
│   ├── theme/wask_theme.dart
│   └── utils/format.dart         # money(), fechas, normalizePhone()
└── features/
    ├── auth/        login + registro ("Quiero pedir" / "Quiero repartir")
    ├── customer/    customer_shell (tabs Inicio · Buscar · Pedidos · Cuenta + barra de carrito)
    ├── home/        inicio: tiendas, categorías, grilla de productos
    ├── shops/       shops_service (/business/shops) + shop_screen (catálogo por categoría)
    ├── products/    products_service (solo lectura)
    ├── shop/        cart_provider (una tienda), product_detail, product_widgets (card, grid, CartBar, addToCart)
    ├── cart/ checkout/ address/ search/ account/ (incluye ProfileScreen → PATCH /users/me)
    ├── orders/      orders_service (cliente + repartidor), lista y seguimiento (polling 15 s)
    ├── delivery/    delivery_provider (polling 20 s), delivery_shell (Disponibles · Mis entregas · Cuenta), delivery_order_screen
    └── shared/      models/app_models.dart, providers/app_state_provider.dart, widgets/common_widgets.dart
```

Archivos marcados `// OBSOLETO` (tracking/, logistics/, dashboard/, suppliers/, home/data/,
shared/widgets/wask_bottom_nav.dart, auth/login_screen.dart) ya no se usan: se pueden borrar.

## Contrato (resumen)

- Envelope `{ success, data }`; enviar SOLO campos del DTO (forbidNonWhitelisted).
- Montos Decimal llegan como string → los modelos usan `_asDouble`.
- Cliente: `/business/shops`, `/products?businessId=&q=`, `/products/:id`, `POST /orders`
  {businessId, items, paymentMethod CASH|YAPE|PLIN|CARD_ON_DELIVERY, deliveryAddress, notes?},
  `GET /orders`, `GET /orders/:id`, `POST /orders/:id/cancel` (solo PENDING), `PATCH /users/me`.
- Repartidor: `GET /orders/delivery/available`, `POST /orders/:id/accept-delivery` (409 si otro lo tomó),
  `POST /orders/:id/release-delivery`, `PATCH /orders/:id/status` {SHIPPED|DELIVERED}.
- Registro: `/auth/register-customer` (activo) o `/auth/register-delivery` (PENDING hasta aprobación admin).

## Convenciones

- Toda llamada de red pasa por `ApiClient` con `parser` explícito; servicios en `features/<x>/data/`.
- Los servicios se obtienen de `AppStateProvider` (`appState.ordersService`, etc.).
- Errores para el usuario con `friendlyError(error)`; avisos con `showSnack(context, msg)`.
- Las direcciones se guardan en el dispositivo por usuario (`wask_addresses_<userId>`); la API recibe el texto.
- Android: el `AndroidManifest` principal declara INTERNET (necesario en release) y `usesCleartextTraffic`
  (para http en desarrollo; en producción usar https).
