import '../models/product.dart';

class ReminderMessage {
  final String title;
  final String body;

  const ReminderMessage({
    required this.title,
    required this.body,
  });
}

ReminderMessage? buildReminderMessage(Product product) {
  if (product.isComplete) {
    return null;
  }

  if (product.isZeroScan) {
    return ReminderMessage(
      title: 'Hey 🫵🏻👋🏻',
      body: 'You forgot to scan ${product.name}\nDo quick or.....',
    );
  }

  final cleanTag = product.tag.trim();
  final label = cleanTag.isNotEmpty ? '$cleanTag s ${product.name}' : product.name;

  return ReminderMessage(
    title: 'Hey 🫵🏻👋🏻',
    body:
        'Hey 🫵🏻👋🏻 you forgot to scan $label, only ${product.scanned} scan.\nCome 🫴🏻 scan it.',
  );
}
