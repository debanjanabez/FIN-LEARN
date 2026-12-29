import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

class PaperStock {
  final String ticker, name, sector;
  final double basePrice, volatility;
  const PaperStock(this.ticker, this.name, this.sector, this.basePrice, this.volatility);
}

const paperStocks = <PaperStock>[
  PaperStock('RELIANCE','Reliance Industries','Energy',1450,0.012),
  PaperStock('TCS','Tata Consultancy Services','IT',3850,0.009),
  PaperStock('INFY','Infosys','IT',1780,0.013),
  PaperStock('HDFCBANK','HDFC Bank','Banking',1680,0.010),
  PaperStock('ICICIBANK','ICICI Bank','Banking',1320,0.012),
  PaperStock('ITC','ITC Limited','FMCG',465,0.008),
  PaperStock('SUNPHARMA','Sun Pharma','Healthcare',1820,0.011),
  PaperStock('TATAMOTORS','Tata Motors','Automobile',890,0.018),
  PaperStock('LT','Larsen & Toubro','Infrastructure',3650,0.014),
  PaperStock('BHARTIARTL','Bharti Airtel','Telecom',1680,0.013),
];

class PaperTradingService {
  PaperTradingService(this.userKey, {DateTime Function()? now})
      : _now = now ?? DateTime.now;
  final String userKey;
  final DateTime Function() _now;
  // Preserve original account keys; serialize writes from successive page visits.
  static final Map<String, Future<void>> _pendingWrites = {};
  String get _key => 'finora_paper_v1_$userKey';
  static const initialCash = 1000000.0;
  Map<String,dynamic> data = {};

  Future<void> load() async {
    final pending = _pendingWrites[_key];
    if (pending != null) await pending.catchError((Object _) {});
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) {
      data = {
        'cash': initialCash, 'speed': 1, 'running': true,
        'simMs': DateTime.utc(2025,1,2,9,15).millisecondsSinceEpoch,
        'lastRealMs': _now().millisecondsSinceEpoch,
        'holdings': <String,dynamic>{}, 'orders': <dynamic>[],
        'snapshots': <dynamic>[], 'watchlist': <String>[],
      };
      await save();
    } else {
      data = Map<String,dynamic>.from(jsonDecode(raw));
      _advanceMarket();
      await save();
    }
  }

  Future<void> save() {
    final snapshot = jsonEncode(data);
    final previous = _pendingWrites[_key] ?? Future<void>.value();
    final next = previous.catchError((Object _) {}).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(_key, snapshot);
      if (!saved) throw StateError('Could not save the virtual portfolio.');
    });
    _pendingWrites[_key] = next;
    return next;
  }

  /// Advance the simulated clock and generate quotes on crossed minute boundaries.
  /// Replay at most the latest 1,440 simulated minutes after a long absence.
  void _advanceMarket() {
    final now = _now().millisecondsSinceEpoch;
    final last = (data['lastRealMs'] as num?)?.toInt() ?? now;
    final before = (data['simMs'] as num).toInt();
    if (data['running'] == true && now > last) {
      data['simMs'] = before + (now - last) * (data['speed'] as num).toInt();
    }
    data['lastRealMs'] = now;
    final after = (data['simMs'] as num).toInt();
    final beforeBucket = before ~/ 60000;
    final afterBucket = after ~/ 60000;
    if (afterBucket <= beforeBucket) return;

    final first = max(beforeBucket + 1, afterBucket - 1439);
    final quotes = Map<String, dynamic>.from(data['quotes'] as Map? ?? {});
    for (var bucket = first; bucket <= afterBucket; bucket++) {
      final day = DateTime.fromMillisecondsSinceEpoch(bucket * 60000, isUtc: true);
      if (day.weekday > DateTime.friday) continue;
      for (final s in paperStocks) {
        final old = (quotes[s.ticker] as num?)?.toDouble() ?? s.basePrice;
        final stableSeed = s.ticker.codeUnits.fold<int>(0, (v, c) => (v * 31 + c) & 0x7fffffff);
        final rnd = Random(stableSeed ^ bucket);
        final market = (rnd.nextDouble() - .48) * .004;
        final sector = (rnd.nextDouble() - .5) * .003;
        final company = (rnd.nextDouble() - .5) * s.volatility;
        quotes[s.ticker] = max(1.0, old * (1 + market + sector + company));
      }
    }
    data['quotes'] = quotes;
    final snapshots = List<dynamic>.from(data['snapshots'] as List? ?? []);
    snapshots.add({'t': after, 'v': total});
    if (snapshots.length > 3000) snapshots.removeRange(0, snapshots.length - 3000);
    data['snapshots'] = snapshots;
  }

  Future<void> tick() async {
    _advanceMarket();
    await save();
  }

  Future<void> setSpeed(int speed) async {
    if (![1, 2, 5, 10, 30, 60, 120].contains(speed)) return;
    _advanceMarket();
    data['speed'] = speed;
    await save();
  }

  Future<void> toggleRunning() async {
    _advanceMarket();
    data['running'] = data['running'] != true;
    await save();
  }

  PaperStock stock(String ticker)=>paperStocks.firstWhere((s)=>s.ticker==ticker);
  double price(PaperStock s) {
    final quotes=data['quotes'];
    return quotes is Map && quotes[s.ticker] is num ? (quotes[s.ticker] as num).toDouble() : s.basePrice;
  }
  double get cash=>(data['cash'] as num).toDouble();
  Map<String,dynamic> get holdings=>Map<String,dynamic>.from(data['holdings'] as Map? ?? {});
  List<dynamic> get orders=>List<dynamic>.from(data['orders'] as List? ?? []);
  double get invested=>holdings.entries.fold<double>(0,(v,e)=>v+(e.value['qty'] as num)*price(stock(e.key)));
  double get total=>cash+invested;
  double get pnl=>total-initialCash;
  double get realisedPnL => (data['lastRealised'] as num?)?.toDouble() ?? 0;

  Future<String?> trade(String ticker,int qty,bool buy) async {
    if(qty<=0) return 'Enter a quantity greater than zero.';
    if (!paperStocks.any((s) => s.ticker == ticker)) return 'Unknown stock.';
    final s=stock(ticker); final p=price(s);
    final h=holdings; final old=Map<String,dynamic>.from(h[ticker] ?? {'qty':0,'avg':0});
    final owned=(old['qty'] as num).toInt();
    final gross=p*qty; final fee=gross*.001;
    if(buy && cash<gross+fee) return 'Not enough virtual cash for this order.';
    if(!buy && owned<qty) return 'You do not own enough shares.';
    if(buy) {
      final newQty=owned+qty;
      old['avg']=(((old['avg'] as num).toDouble()*owned)+gross)/newQty;
      old['qty']=newQty; h[ticker]=old; data['cash']=cash-gross-fee;
    } else {
      final realised=(p-(old['avg'] as num).toDouble())*qty-fee;
      old['qty']=owned-qty;
      if(old['qty']==0) h.remove(ticker); else h[ticker]=old;
      data['cash']=cash+gross-fee;
      data['lastRealised']=((data['lastRealised'] as num?)?.toDouble() ?? 0)+realised;
    }
    data['holdings']=h;
    final list=orders;
    list.insert(0,{'id':_now().microsecondsSinceEpoch.toString(),'ticker':ticker,
      'side':buy?'BUY':'SELL','qty':qty,'price':p,'fee':fee,'time':data['simMs']});
    data['orders']=list.take(300).toList();
    await save(); return null;
  }

  Future<void> reset() async {
    data={'cash':initialCash,'speed':1,'running':true,
      'simMs':DateTime.utc(2025,1,2,9,15).millisecondsSinceEpoch,
      'lastRealMs':_now().millisecondsSinceEpoch,'holdings':<String,dynamic>{},
      'orders':<dynamic>[],'snapshots':<dynamic>[],'watchlist':<String>[]};
    await save();
  }
}
