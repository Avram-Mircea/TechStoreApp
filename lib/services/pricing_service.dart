// COSTUL DE LIVRARE ȘI CODURILE BONUS PENTRU COȘUL DE CUMPĂRĂTURI

double _round2(double value) => (value * 100).roundToDouble() / 100;

class PromoResult {
  final String code;
  final double discount;
  final bool freeDelivery;
  final String description;
  final String? error;

  const PromoResult.valid({
    required this.code,
    required this.description,
    this.discount = 0,
    this.freeDelivery = false,
  }) : error = null;

  const PromoResult.invalid(this.error)
      : code = '',
        description = '',
        discount = 0,
        freeDelivery = false;

  bool get isValid => error == null;
}

class PricingService {
  /// Livrarea este gratuită pentru comenzi de minim această valoare (lei).
  static const double freeDeliveryThreshold = 500;

  static const double lockerFee = 9.99;
  static const double courierFee = 19.99;

  static double deliveryFee(String method, double subtotal) {
    if (subtotal >= freeDeliveryThreshold) return 0;
    return method == 'Locker' ? lockerFee : courierFee;
  }

  static String feeLabel(String method, double subtotal) {
    final fee = deliveryFee(method, subtotal);
    return fee == 0 ? 'Gratuit' : '${fee.toStringAsFixed(2)} lei';
  }

  /// Coduri bonus disponibile (fiecare are o condiție de valoare minimă):
  ///  - TECH10    : 10% reducere la produse, comenzi de minim 300 lei
  ///  - WELCOME50 : 50 lei reducere, comenzi de minim 500 lei
  ///  - LIVRARE0  : livrare gratuită, comenzi de minim 150 lei
  static PromoResult applyPromo(String rawCode, double subtotal) {
    final code = rawCode.trim().toUpperCase();

    switch (code) {
      case 'TECH10':
        if (subtotal < 300) {
          return const PromoResult.invalid(
            'Codul TECH10 se aplică doar comenzilor de minim 300 lei.',
          );
        }
        return PromoResult.valid(
          code: code,
          discount: _round2(subtotal * 0.10),
          description: 'Reducere 10% la produse',
        );
      case 'WELCOME50':
        if (subtotal < 500) {
          return const PromoResult.invalid(
            'Codul WELCOME50 se aplică doar comenzilor de minim 500 lei.',
          );
        }
        return PromoResult.valid(
          code: code,
          discount: 50,
          description: 'Reducere 50 lei',
        );
      case 'LIVRARE0':
        if (subtotal < 150) {
          return const PromoResult.invalid(
            'Codul LIVRARE0 se aplică doar comenzilor de minim 150 lei.',
          );
        }
        return PromoResult.valid(
          code: code,
          freeDelivery: true,
          description: 'Livrare gratuită',
        );
      default:
        return const PromoResult.invalid('Cod bonus invalid.');
    }
  }
}
