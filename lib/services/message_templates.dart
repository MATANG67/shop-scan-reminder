class NanoBananaPreset {
  final String category;
  final String label;
  final String prompt;

  const NanoBananaPreset({
    required this.category,
    required this.label,
    required this.prompt,
  });
}

class MessageTemplates {
  static String buildUdharReminderMessage({
    required String customerName,
    required String shopName,
    required String amount,
    required String recoveryDate,
    bool isOverdue = false,
    int? seed,
  }) {
    final idx = (seed ??
            (DateTime.now().minute +
                customerName.hashCode +
                amount.hashCode))
        .abs();

    if (isOverdue) {
      final templates = [
        'Hello $customerName ji ✨\nWarm regards from *$shopName*. A gentle follow-up on your pending Udhar balance of *₹$amount* (due on $recoveryDate). Whenever convenient, please settle it or share an update. Thank you! 🙏',
        'Hi $customerName 👋\nHope you are doing well! This is a polite reminder from *$shopName* regarding *₹$amount* due since $recoveryDate. Thank you for your continued support! 🌟',
        'Namaste $customerName ji 🙏\nQuick note from *$shopName*: your account balance of *₹$amount* (scheduled $recoveryDate) is still open. Please clear it at your earliest convenience. Much appreciated!',
        'Hello $customerName ✨\nFriendly reminder from *$shopName* — your Udhar of *₹$amount* (due $recoveryDate) is awaiting payment. Let us know once done. Thanks a lot! 🤝',
      ];
      return templates[idx % templates.length];
    }

    final templates = [
      'Hello $customerName ji ✨\nWarm greetings from *$shopName*! Just a polite reminder for your Udhar balance of *₹$amount* (due on $recoveryDate). Thank you for shopping with us! 🙏',
      'Hi $customerName 👋\nQuick & friendly update from *$shopName*: your balance of *₹$amount* has a recovery date of $recoveryDate. Appreciate your support! 🌟',
      'Namaste $customerName ji 🙏\nThank you for visiting *$shopName*! Your pending balance is *₹$amount* (due $recoveryDate). Wishing you a wonderful day ahead! ✨',
      'Hello $customerName 🤝\nGentle note from *$shopName*: *₹$amount* is due by $recoveryDate. Feel free to message us anytime. Thank you!',
    ];
    return templates[idx % templates.length];
  }

  static String buildOfferBroadcastMessage({
    required String shopName,
    int? seed,
  }) {
    final idx = (seed ?? (DateTime.now().minute + shopName.hashCode)).abs();
    final templates = [
      '✨ *Special Offer at $shopName!* ✨\nEnjoy flat *10% OFF* + Loyalty Cashback points on your shopping today. Drop by and grab your favorites! 🛍️',
      '🌟 *Weekend Celebration at $shopName!* 🌟\nFresh stock just arrived! Visit today for exclusive deals & instant loyalty rewards. See you soon! 🎁',
      '🎉 *Thank You Offer — $shopName* 🎉\nAs our valued customer, unlock special festive savings & bonus reward points all week! 💫',
      '🛍️ *Fresh Deals Alert from $shopName!* 🛍️\nTop quality, great prices, and cashback on every bill. Visit us today! ✨',
    ];
    return templates[idx % templates.length];
  }

  static const List<NanoBananaPreset> nanoBananaPresets = [
    NanoBananaPreset(
      category: 'Offer',
      label: '✨ 10% Festive Sale',
      prompt:
          'Modern Apple-style minimalist luxury promotional poster for a local retail shop, clean frosted glass card aesthetic, bold typography "FLAT 10% OFF", warm golden and electric blue ambient lighting, ultra crisp, studio quality',
    ),
    NanoBananaPreset(
      category: 'Offer',
      label: '🛍️ New Stock Arrival',
      prompt:
          'Sleek aesthetic product showcase banner for a shop announcing "NEW STOCK ARRIVED", soft pastel gradient background, floating glassmorphism badge, vibrant and inviting, clean minimal design',
    ),
    NanoBananaPreset(
      category: 'Campaign',
      label: '🎁 Loyalty Cashback',
      prompt:
          'Premium dark-mode liquid glass campaign card for shop loyalty rewards, glowing emerald and cyan accents, "EARN CASHBACK ON EVERY VISIT", modern SaaS aesthetic, high contrast',
    ),
    NanoBananaPreset(
      category: 'Campaign',
      label: '🎉 Weekend Mega Deal',
      prompt:
          'Vibrant minimalist weekend sale flyer with glossy 3D shopping bag icon, clean typography "WEEKEND SPECIAL", soft coral and indigo gradient, modern retail branding',
    ),
    NanoBananaPreset(
      category: 'Reminder',
      label: '🙏 Polite Payment Card',
      prompt:
          'Clean, warm, respectful digital payment reminder card with soft cream and sapphire glassmorphism aesthetic, subtle rupee icon, "FRIENDLY PAYMENT REMINDER", calm and trustworthy design',
    ),
  ];
}
