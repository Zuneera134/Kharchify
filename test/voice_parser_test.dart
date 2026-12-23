import 'package:flutter_test/flutter_test.dart';
import 'package:spendsmart_firebase/core/utils/voice_parser.dart';

void main() {
  test('parses amount, title and category from spoken phrases', () {
    final lunch = parseVoiceExpense('500 on lunch');
    expect(lunch, isNotNull);
    expect(lunch!.amount, 500);
    expect(lunch.title, 'Lunch');
    expect(lunch.categoryId, 'food');

    final bus = parseVoiceExpense('spent 1,250 for bus fare');
    expect(bus, isNotNull);
    expect(bus!.amount, 1250);
    expect(bus.categoryId, 'transport');

    final mall = parseVoiceExpense('1200 at the mall');
    expect(mall, isNotNull);
    expect(mall!.title, 'Mall');
    expect(mall.categoryId, 'shopping');

    final bare = parseVoiceExpense('450');
    expect(bare, isNotNull);
    expect(bare!.amount, 450);
    expect(bare.title, '');
    expect(bare.categoryId, 'other');
  });

  test('returns null without a usable amount', () {
    expect(parseVoiceExpense('lunch with friends'), isNull);
    expect(parseVoiceExpense(''), isNull);
    expect(parseVoiceExpense('   '), isNull);
    expect(parseVoiceExpense('0 on food'), isNull);
  });
}
