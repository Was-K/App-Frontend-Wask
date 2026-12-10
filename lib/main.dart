import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/navigation/wask_routes.dart';
import 'core/theme/wask_theme.dart';
import 'features/address/screens/address_selection_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_screen.dart';
import 'features/account/screens/account_screen.dart';
import 'features/cart/screens/cart_screen.dart';
import 'features/checkout/screens/checkout_screen.dart';
import 'features/customer/screens/customer_shell.dart';
import 'features/delivery/screens/delivery_order_screen.dart';
import 'features/delivery/screens/delivery_shell.dart';
import 'features/orders/screens/order_detail_screen.dart';
import 'features/shared/models/app_models.dart';
import 'features/shared/providers/app_state_provider.dart';
import 'features/shop/providers/cart_provider.dart';
import 'features/shop/screens/product_detail_screen.dart';
import 'features/shops/screens/shop_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final appState = await AppStateProvider.create();
  runApp(WaskApp(appState: appState));
}

class WaskApp extends StatelessWidget {
  const WaskApp({super.key, required this.appState});

  final AppStateProvider appState;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppStateProvider>.value(value: appState),
        ChangeNotifierProvider<CartProvider>(create: (_) => CartProvider()),
      ],
      child: MaterialApp(
        title: 'WAS-K',
        navigatorKey: navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: WaskTheme.darkTheme,
        initialRoute: WaskRoutes.root,
        onGenerateRoute: _onGenerateRoute,
      ),
    );
  }

  static Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    Widget? page;
    switch (settings.name) {
      case WaskRoutes.root:
        page = const RootGate();
      case WaskRoutes.register:
        page = RegisterScreen(initialAsDelivery: args == true);
      case WaskRoutes.addresses:
        page = AddressSelectionScreen(pickForCheckout: args == true);
      case WaskRoutes.shop:
        if (args is Shop) page = ShopScreen(shop: args);
      case WaskRoutes.productDetail:
        if (args is Product) page = ProductDetailScreen(product: args);
      case WaskRoutes.cart:
        page = const CartScreen();
      case WaskRoutes.checkout:
        page = const CheckoutScreen();
      case WaskRoutes.orderDetail:
        if (args is String) page = OrderDetailScreen(orderId: args);
      case WaskRoutes.profile:
        page = const ProfileScreen();
      case WaskRoutes.deliveryOrder:
        if (args is String) page = DeliveryOrderScreen(orderId: args);
    }
    if (page == null) return null;
    return MaterialPageRoute<dynamic>(builder: (_) => page!, settings: settings);
  }
}

/// Pantalla raíz: según la sesión muestra login, la app del cliente o la del
/// repartidor. Si la sesión se cierra (logout o expiración) vuelve al login
/// y descarta las pantallas apiladas.
class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  String? _lastUserId;

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();
    final user = appState.currentUser;

    if (_lastUserId != user?.id) {
      final hadUser = _lastUserId != null;
      _lastUserId = user?.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
        if (hadUser) context.read<CartProvider>().clear();
      });
    }

    if (user == null) return const LoginScreen();
    if (user.isDelivery) return const DeliveryShell();
    return const CustomerShell();
  }
}
