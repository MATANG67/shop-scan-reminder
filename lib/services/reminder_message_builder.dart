import '../models/product.dart';

class ReminderMessage {
  final String title;
  final String body;

  const ReminderMessage({
    required this.title,
    required this.body,
  });
}

ReminderMessage? buildReminderMessage(Product product, {int? seed}) {
  if (product.isComplete) {
    return null;
  }

  final cleanTag = product.tag.trim();
  final displayName =
      cleanTag.isNotEmpty ? '$cleanTag • ${product.name}' : product.name;
  final remaining = product.remaining;

  final idx = ((seed ?? (DateTime.now().minute + product.id.hashCode)).abs());

  if (product.isZeroScan) {
    final templates = <ReminderMessage>[
      ReminderMessage(
        title: 'Quick Stock Check ✨',
        body:
            '${product.name} ($remaining pcs) is waiting to be scanned. Tap to verify now!',
      ),
      ReminderMessage(
        title: 'Ready for Scan 📦',
        body:
            'Keep your inventory crisp — $displayName has 0/${product.quantity} scanned.',
      ),
      ReminderMessage(
        title: 'Moneyzment Reminder 🔔',
        body:
            '${product.name} needs ${product.quantity} quick scans to stay synced with Storage.',
      ),
      ReminderMessage(
        title: 'Shelf Check Time 📸',
        body:
            'Open the camera to verify $displayName (${product.quantity} pcs pending).',
      ),
    ];
    return templates[idx % templates.length];
  }

  final templates = <ReminderMessage>[
    ReminderMessage(
      title: 'Almost Done! ⚡',
      body:
          '$displayName is at ${product.scanned}/${product.quantity}. Just $remaining more to go!',
    ),
    ReminderMessage(
      title: 'Finish Your Scan ✨',
      body:
          '${product.scanned} scanned, $remaining left for $displayName. Tap to wrap it up!',
    ),
    ReminderMessage(
      title: 'Stock Sync Pending 📦',
      body:
          '$displayName needs $remaining more scan${remaining == 1 ? '' : 's'} to complete.',
    ),
    ReminderMessage(
      title: 'Moneyzment Update 🔔',
      body:
          'Great progress on $displayName (${product.scanned}/${product.quantity}) — scan the remaining $remaining!',
    ),
  ];
  return templates[idx % templates.length];
}
