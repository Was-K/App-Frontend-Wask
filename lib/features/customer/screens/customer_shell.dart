import 'package:flutter/material.dart';

import '../../account/screens/account_screen.dart';
import '../../home/screens/home_screen.dart';
import '../../orders/screens/orders_screen.dart';
import '../../search/screens/search_screen.dart';
import '../../shop/widgets/product_widgets.dart';

/// App del cliente: Inicio, Buscar, Pedidos y Cuenta.
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;
  final _ordersKey = GlobalKey<OrdersScreenState>();

  void _select(int index) {
    setState(() => _index = index);
    if (index == 2) _ordersKey.currentState?.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onOpenSearch: () => _select(1)),
          const SearchScreen(),
          OrdersScreen(key: _ordersKey),
          const AccountScreen(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_index < 2) const CartBar(),
          NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _select,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Inicio'),
              NavigationDestination(icon: Icon(Icons.search_rounded), label: 'Buscar'),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'Pedidos',
              ),
              NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Cuenta'),
            ],
          ),
        ],
      ),
    );
  }
}
