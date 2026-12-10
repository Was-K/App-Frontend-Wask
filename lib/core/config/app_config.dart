class AppConfig {
  /// URL de la API. Emulador Android: 10.0.2.2 = localhost de la PC.
  /// Celular físico: usar la IP de la PC en la red, p. ej.
  /// `--dart-define=API_BASE_URL=http://192.168.1.20:3000/api/v1`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/api/v1',
  );

  /// Reglas del piloto. Deben coincidir con `order-rules.ts` del backend;
  /// el monto final siempre lo calcula la API.
  static const double deliveryFee = 7;
  static const double freeDeliveryThreshold = 80;

  /// Promesa comercial mostrada al cliente.
  static const int deliveryPromiseMinutes = 30;

  static const List<String> coverageDistricts = <String>[
    'Jesús María',
    'Lince',
    'Pueblo Libre',
  ];

  static double deliveryFeeFor(double subtotal) =>
      subtotal >= freeDeliveryThreshold ? 0 : deliveryFee;
}
