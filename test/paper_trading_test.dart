import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/paper_trading/paper_trading_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime clock;
  PaperTradingService account(String key) =>
      PaperTradingService(key, now: () => clock);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    clock = DateTime.utc(2026, 12, 29, 10);
  });

  test('Buy and sell apply fees and validate cash and share quantities', () async {
    final s = account('test_orders');
    await s.load();
    final stock = s.stock('RELIANCE');
    final price = s.price(stock);
    expect(s.cash, PaperTradingService.initialCash);
    expect(await s.trade(stock.ticker, 0, true), isNotNull);
    expect(await s.trade(stock.ticker, 10000000, true), isNotNull);
    expect(await s.trade(stock.ticker, 1, false), isNotNull);
    expect(await s.trade('UNKNOWN', 1, true), isNotNull);
    expect(s.orders, isEmpty);
    expect(await s.trade(stock.ticker, 2, true), isNull);
    expect(s.cash, closeTo(PaperTradingService.initialCash - price * 2 * 1.001, 0.0001));
    expect(s.holdings[stock.ticker]['qty'], 2);
    expect(s.pnl, closeTo(-price * 2 * 0.001, 0.0001));
    expect(await s.trade(stock.ticker, 3, false), isNotNull);
    expect(await s.trade(stock.ticker, 2, false), isNull);
    expect(s.holdings, isEmpty);
    expect(s.cash, closeTo(PaperTradingService.initialCash - price * 4 * 0.001, 0.0001));
    expect(s.orders.length, 2);
  });

  test('Reopen preserves stock state without mixing accounts or quiz progress', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('finora_xp', 95);
    final a = account('test_a');
    await a.load();
    expect(await a.trade('TCS', 2, true), isNull);
    final reopened = account('test_a');
    await reopened.load();
    expect(reopened.holdings['TCS']['qty'], 2);
    expect(reopened.orders.length, 1);
    final b = account('test_b');
    await b.load();
    expect(b.holdings, isEmpty);
    expect(b.cash, PaperTradingService.initialCash);
    expect(prefs.getString('finora_paper_v1_test_a'), isNotNull);
    await reopened.reset();
    expect(reopened.holdings, isEmpty);
    expect(reopened.orders, isEmpty);
    expect(reopened.cash, PaperTradingService.initialCash);
    expect(prefs.getInt('finora_xp'), 95);
  });

  test('Normal speed updates quotes at a simulated minute boundary', () async {
    final s = account('test_clock');
    await s.load();
    final stock = s.stock('INFY');
    final before = s.price(stock);
    clock = clock.add(const Duration(seconds: 30));
    await s.tick();
    expect(s.price(stock), before);
    clock = clock.add(const Duration(seconds: 30));
    await s.tick();
    expect(s.price(stock), isNot(before));
    final simulated = s.data['simMs'];
    final quote = s.price(stock);
    await s.toggleRunning();
    clock = clock.add(const Duration(minutes: 10));
    await s.tick();
    expect(s.data['simMs'], simulated);
    expect(s.price(stock), quote);
    await s.toggleRunning();
    await s.setSpeed(60);
    clock = clock.add(const Duration(seconds: 1));
    await s.tick();
    expect(s.data['simMs'], (simulated as int) + 60000);
  });
}
