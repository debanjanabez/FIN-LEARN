import 'dart:async';
import 'package:flutter/material.dart';
import 'paper_trading_service.dart';

class PaperTradingPage extends StatefulWidget {
  final String userKey;
  const PaperTradingPage({super.key, required this.userKey});
  @override
  State<PaperTradingPage> createState()=>_PaperTradingPageState();
}

class _PaperTradingPageState extends State<PaperTradingPage> {
  late final PaperTradingService service;
  Timer? timer;
  bool loading=true;
  String query='';
  bool _busy = false;
  bool _orderOpen = false;
  String? _loadError;

  @override void initState(){super.initState();service=PaperTradingService(widget.userKey);_load();}
  Future<void> _load() async {
    timer?.cancel();
    if (mounted) setState(() { loading = true; _loadError = null; });
    try {
      await service.load();
      if(!mounted)return;
      setState(()=>loading=false);
      timer=Timer.periodic(const Duration(seconds:2),(_) {
        if (!_busy && !_orderOpen) _run(service.tick, reportError: false);
      });
    } catch (_) {
      if (mounted) setState(() { loading = false; _loadError = 'Could not open your virtual account. Try again.'; });
    }
  }

  @override void dispose(){timer?.cancel();super.dispose();}

  Future<void> _run(Future<void> Function() action, {bool reportError = true}) async {
    if (_busy || !mounted) return;
    _busy = true;
    try {
      await action();
    } catch (_) {
      if (mounted && reportError) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save the simulation. Please try again.')));
      }
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  // Format virtual balances in Indian rupees, including lakh/crore grouping.
  String money(num n) {
    final negative = n < 0;
    final parts = n.abs().toStringAsFixed(2).split('.');
    var whole = parts[0];
    if (whole.length > 3) {
      var head = whole.substring(0, whole.length - 3);
      final chunks = <String>[whole.substring(whole.length - 3)];
      while (head.length > 2) {
        chunks.insert(0, head.substring(head.length - 2));
        head = head.substring(0, head.length - 2);
      }
      if (head.isNotEmpty) chunks.insert(0, head);
      whole = chunks.join(',');
    }
    return '${negative ? '-' : ''}₹$whole.${parts[1]}';
  }
  String get simDate => DateTime.fromMillisecondsSinceEpoch(
    (service.data['simMs'] as num).toInt(), isUtc: true).toString().substring(0,16);

  /// The quote stays fixed while the order dialog is displayed; the clock
  /// catches up after the dialog closes. All trades are virtual, never live.
  Future<void> _showTrade(PaperStock stock) async {
    if (_busy || _orderOpen) return;
    _orderOpen = true;
    String quantity = '1';
    final quote = service.price(stock);
    String? error;
    bool submitting = false;
    try {
      final result = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => StatefulBuilder(builder: (ctx, setDialogState) {
          final count = int.tryParse(quantity.trim()) ?? 0;
          final gross = count > 0 ? quote * count : 0.0;
          final owned = (service.holdings[stock.ticker]?['qty'] as num?)?.toInt() ?? 0;
          Future<void> place(bool buy) async {
            if (submitting) return;
            setDialogState(() { submitting = true; error = null; });
            try {
              final message = await service.trade(stock.ticker, count, buy);
              if (!ctx.mounted) return;
              if (message == null) {
                Navigator.pop(ctx, buy ? 'Virtual buy order executed.' : 'Virtual sell order executed.');
              } else {
                setDialogState(() { error = message; submitting = false; });
              }
            } catch (_) {
              if (ctx.mounted) setDialogState(() {
                error = 'Could not confirm that the order was saved. Close this window and check Recent orders before trying again.';
                // Prevent an accidental duplicate order after a failed save.
              });
            }
          }
          return PopScope(
            canPop: !submitting || error != null,
            child: AlertDialog(
              title: Text('Trade ${stock.ticker}'),
              content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(stock.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Simulated quote: ${money(quote)}'),
                Text('Available cash: ${money(service.cash)}'),
                Text('Shares owned: $owned'),
                const SizedBox(height: 12),
                TextFormField(initialValue: quantity, enabled: !submitting, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity (whole shares)'),
                  onChanged: (value) => setDialogState(() { quantity = value; error = null; })),
                const SizedBox(height: 10),
                if (count > 0) ...[
                  Text('Order value: ${money(gross)}'),
                  Text('Simulated fee (0.1%): ${money(gross * .001)}'),
                ],
                if (error != null) Padding(padding: const EdgeInsets.only(top: 8),
                  child: Text(error!, style: const TextStyle(color: Colors.red))),
                const SizedBox(height: 6),
                const Text('Practice order only. No real money or shares are exchanged.',
                  style: TextStyle(fontSize: 12, color: Colors.black54)),
              ])),
              actions: [
                TextButton(onPressed: submitting && error == null ? null : () => Navigator.pop(ctx), child: const Text('Close')),
                OutlinedButton(onPressed: submitting ? null : () => place(false), child: const Text('Sell')),
                FilledButton(onPressed: submitting ? null : () => place(true), child: const Text('Buy')),
              ],
            ),
          );
        }),
      );
      if (mounted && result != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
      }
    } finally {
      _orderOpen = false;
      if (mounted) setState(() {});
    }
  }
  Future<void> _confirmReset() async {
    if (_busy || _orderOpen) return;
    _orderOpen = true;
    try {
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Reset simulation?'),
        content: const Text('This clears your paper-trading balance, holdings and orders and restores ₹10,00,000. Quiz and reel progress will not change.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Reset')),
        ],
      ));
      if (ok == true && mounted) await _run(service.reset);
    } finally {
      _orderOpen = false;
      if (mounted) setState(() {});
    }
  }

  @override Widget build(BuildContext context) {
    if(loading)return const Center(child:CircularProgressIndicator());
    if (_loadError != null) return Center(child: Padding(
      padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_loadError!, textAlign: TextAlign.center), const SizedBox(height: 12),
        FilledButton(onPressed: _load, child: const Text('Retry')),
      ])));

    final filtered=paperStocks.where((s)=>'${s.name} ${s.ticker} ${s.sector}'.toLowerCase().contains(query.toLowerCase())).toList();
    final holds=service.holdings;
    return SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(18,18,18,30),children:[
      Row(children:[
        const Expanded(child:Text('Paper Trading',style:TextStyle(fontSize:27,fontWeight:FontWeight.w900,color:Color(0xFF33264F)))),
        IconButton(onPressed:_confirmReset,icon:const Icon(Icons.restart_alt),tooltip:'Reset account'),
      ]),
      const Text('Practice investing with virtual money. Prices are illustrative simulations, not live market quotes.',style:TextStyle(color:Colors.black54)),
      const SizedBox(height:14),
      _panel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('VIRTUAL ACCOUNT',style:TextStyle(fontSize:11,fontWeight:FontWeight.w800,letterSpacing:1.2,color:Color(0xFF796A99))),
        const SizedBox(height:5),Text(money(service.total),style:const TextStyle(fontSize:28,fontWeight:FontWeight.w900)),
        Text('Total portfolio value',style:TextStyle(color:Colors.grey.shade600)),
        const SizedBox(height:12),
        Wrap(spacing:18,runSpacing:10,children:[
          _metric('Available cash',money(service.cash)),
          _metric('Holdings value',money(service.invested)),
          _metric('Total P&L (net of fees)','${service.pnl>=0?'+':''}${money(service.pnl)}',color:service.pnl>=0?Colors.green:Colors.red),
        ]),
      ])),
      const SizedBox(height:12),
      _panel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Expanded(child:Text('Simulation clock',style:TextStyle(fontWeight:FontWeight.w800,fontSize:17))),Text(service.data['running']==true?'RUNNING':'PAUSED',style:TextStyle(color:service.data['running']==true?Colors.green:Colors.orange,fontWeight:FontWeight.bold,fontSize:11))]),
        const SizedBox(height:5),Text(simDate,style:const TextStyle(fontWeight:FontWeight.w700)),
        const SizedBox(height:8),
        Wrap(spacing:8,children:[
          for(final speed in [1,2,5,10,30,60,120]) ChoiceChip(label:Text('${speed}x'),selected:service.data['speed']==speed,onSelected:(_) => _run(() => service.setSpeed(speed))),
        ]),
        Row(children:[
          FilledButton.tonalIcon(onPressed:() => _run(service.toggleRunning),icon:Icon(service.data['running']==true?Icons.pause:Icons.play_arrow),label:Text(service.data['running']==true?'Pause':'Resume')),
          const SizedBox(width:8),const Expanded(child:Text('Illustrative clock. Running mode catches up when reopened; market replay is capped.',style:TextStyle(fontSize:11,color:Colors.black54))),
        ])
      ])),
      const SizedBox(height:18),
      const Text('Market explorer',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),
      const SizedBox(height:8),
      TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Search company, ticker or sector'),onChanged:(v)=>setState(()=>query=v)),
      const SizedBox(height:8),
      if (filtered.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No matching companies.')),
      ...filtered.map((s)=>_panel(child:ListTile(
        contentPadding:EdgeInsets.zero,
        title:Text(s.name,style:const TextStyle(fontWeight:FontWeight.w800)),
        subtitle:Text('${s.ticker} · ${s.sector}'),
        trailing:Column(mainAxisAlignment:MainAxisAlignment.center,
          crossAxisAlignment:CrossAxisAlignment.end,children:[
            Text(money(service.price(s)),style:const TextStyle(fontWeight:FontWeight.w800)),
            const Text('Trade',style:TextStyle(color:Color(0xFF6546C8),fontSize:12,fontWeight:FontWeight.w700)),
          ]),
        onTap:()=>_showTrade(s),
      ))),
      const SizedBox(height:18),
      const Text('My holdings',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),
      const Text('Holding gains/losses are shown before transaction fees.',style:TextStyle(fontSize:12,color:Colors.black54)),
      if(holds.isEmpty)const Padding(padding:EdgeInsets.all(16),child:Text('You do not own any shares yet. Tap a stock above to place a practice order.')),
      ...holds.entries.map((e){final s=service.stock(e.key);final q=(e.value['qty'] as num).toInt();final avg=(e.value['avg'] as num).toDouble();final value=q*service.price(s);return _panel(child:ListTile(title:Text(s.name,style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('$q shares · avg ${money(avg)}'),trailing:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.end,children:[Text(money(value),style:const TextStyle(fontWeight:FontWeight.w800)),Text('${value-q*avg>=0?'+':''}${money(value-q*avg)}',style:TextStyle(color:value-q*avg>=0?Colors.green:Colors.red,fontSize:12))])));}),
      const SizedBox(height:18),
      const Text('Recent orders',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),
      if(service.orders.isEmpty)const Padding(padding:EdgeInsets.all(16),child:Text('No orders placed yet.')),
      ...service.orders.take(12).map((o)=>ListTile(dense:true,title:Text('${o['side']} ${o['qty']} ${o['ticker']}'),subtitle:Text('Execution ${money(o['price'] as num)} · fee ${money(o['fee'] as num)}'),trailing:const Icon(Icons.check_circle,color:Colors.green,size:18))),
    ]));
  }

  Widget _metric(String label,String value,{Color? color})=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontSize:11,color:Colors.black54)),Text(value,style:TextStyle(fontWeight:FontWeight.w800,color:color))]);
  Widget _panel({required Widget child})=>Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xFFECE7F4))),child:child);
}
