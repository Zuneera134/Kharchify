// Parses a spoken expense phrase like "500 on lunch" or "spent 1200 at the
// mall" into an amount, a title and a category guess.
class VoiceExpense {
  const VoiceExpense({required this.amount, required this.title, required this.categoryId});

  final double amount;
  final String title;
  final String categoryId;
}

final _number = RegExp(r'\d+(?:[.,]\d+)?');

double? _parseAmount(String raw) {
  var text = raw;
  if (text.contains(',')) {
    final parts = text.split(',');
    text = parts.length == 2 && parts[1].length == 3 ? parts.join('') : parts.join('.');
  }
  return double.tryParse(text);
}

const _stopWords = {
  'a', 'an', 'the', 'on', 'for', 'of', 'at', 'to', 'in', 'from', 'and', 'was', 'were', 'is', 'are', 'i', 'we', 'it', 'my', 'our',
  'spent', 'pay', 'paid', 'cost', 'rs', 'pkr', 'usd', 'eur', 'dollars', 'rupees', 'rupee', 'only',
};

const _categoryHints = <String, String>{
  'food': 'food', 'lunch': 'food', 'dinner': 'food', 'breakfast': 'food', 'snack': 'food', 'tea': 'food', 'coffee': 'food',
  'restaurant': 'food', 'cafeteria': 'food', 'pizza': 'food', 'burger': 'food', 'biryani': 'food', 'grocery': 'food',
  'groceries': 'food', 'market': 'food',
  'bus': 'transport', 'uber': 'transport', 'cab': 'transport', 'taxi': 'transport', 'petrol': 'transport', 'fuel': 'transport',
  'metro': 'transport', 'train': 'transport', 'fare': 'transport', 'rickshaw': 'transport', 'parking': 'transport',
  'shop': 'shopping', 'shopping': 'shopping', 'clothes': 'shopping', 'shoes': 'shopping', 'mall': 'shopping',
  'amazon': 'shopping', 'gift': 'shopping',
  'bill': 'bills', 'electricity': 'bills', 'water': 'bills', 'gas': 'bills', 'internet': 'bills', 'phone': 'bills',
  'mobile': 'bills', 'recharge': 'bills', 'wifi': 'bills',
  'school': 'education', 'uni': 'education', 'university': 'education', 'college': 'education', 'fee': 'education',
  'fees': 'education', 'book': 'education', 'books': 'education', 'course': 'education', 'tuition': 'education',
  'stationery': 'education',
  'doctor': 'health', 'medicine': 'health', 'pharmacy': 'health', 'hospital': 'health', 'clinic': 'health',
  'dentist': 'health', 'gym': 'health',
  'movie': 'fun', 'cinema': 'fun', 'netflix': 'fun', 'game': 'fun', 'games': 'fun', 'concert': 'fun',
  'party': 'fun', 'outing': 'fun',
};

VoiceExpense? parseVoiceExpense(String text) {
  final heard = text.trim().toLowerCase();
  if (heard.isEmpty) return null;
  final match = _number.firstMatch(heard);
  if (match == null) return null;
  final amount = _parseAmount(match.group(0)!);
  if (amount == null || amount <= 0) return null;

  var categoryId = 'other';
  for (final entry in _categoryHints.entries) {
    if (RegExp('\\b${RegExp.escape(entry.key)}\\b').hasMatch(heard)) {
      categoryId = entry.value;
      break;
    }
  }

  final words = heard
      .replaceAll(_number, ' ')
      .split(RegExp(r'[^a-z]+'))
      .where((w) => w.isNotEmpty && !_stopWords.contains(w))
      .take(6)
      .toList();
  final joined = words.join(' ');
  final title = joined.isEmpty ? '' : joined[0].toUpperCase() + joined.substring(1);
  return VoiceExpense(amount: amount, title: title, categoryId: categoryId);
}
