import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(const CryptoSignalApp());

class CryptoSignalApp extends StatelessWidget {
  const CryptoSignalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Crypto Rules Scanner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0E14),
        cardColor: const Color(0xFF151A23),
      ),
      home: const SignalDashboardScreen(),
    );
  }
}

class SignalDashboardScreen extends StatefulWidget {
  const SignalDashboardScreen({super.key});

  @override
  State<SignalDashboardScreen> createState() => _SignalDashboardScreenState();
}

class _SignalDashboardScreenState extends State<SignalDashboardScreen> {
  final String dataUrl =
      'https://githubusercontent.com';

  String selectedExchange = 'Delta Exchange India';
  String selectedTimeframe = '4h';
  Map<String, dynamic>? liveData;
  bool isLoading = true;
  String? errorMsg;

  @override
  void initState() {
    super.initState();
    fetchLiveSignals();
  }

  Future<void> fetchLiveSignals() async {
    setState(() {
      isLoading = true;
      errorMsg = null;
    });
    try {
      final response = await http.get(Uri.parse(dataUrl));
      if (response.statusCode == 200) {
        setState(() {
          liveData = json.decode(response.body);
          isLoading = false;
        });
      } else {
        setState(() {
          errorMsg = 'डेटा लोड झाला नाही (Code: ${response.statusCode})';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMsg = 'इंटरनेट कनेक्शन तपासा.';
        isLoading = false;
      });
    }
  }

  Color _badgeColor(String sig) {
    if (sig == 'BUY') return Colors.greenAccent.shade400;
    if (sig == 'SELL') return Colors.redAccent.shade200;
    return Colors.amberAccent.shade200;
  }

  @override
  Widget build(BuildContext context) {
    final List<dynamic> list =
        (liveData != null && liveData![selectedTimeframe] != null)
            ? liveData![selectedTimeframe]
            : [];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF151A23),
        title: const Text('Crypto Rules Scanner', style: TextStyle(fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.cyanAccent),
            onPressed: fetchLiveSignals,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF151A23),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedExchange,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF151A23),
                        items: ['Delta Exchange India', 'CoinSwitch PRO', 'Binance']
                            .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13))))
                            .toList(),
                        onChanged: (v) => setState(() => selectedExchange = v!),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: '1h', label: Text('1H')),
                      ButtonSegment(value: '4h', label: Text('4H')),
                    ],
                    selected: {selectedTimeframe},
                    onSelectionChanged: (s) => setState(() => selectedTimeframe = s.first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : errorMsg != null
                      ? Center(child: Text(errorMsg!, style: const TextStyle(color: Colors.redAccent)))
                      : ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (context, i) {
                            final item = list[i];
                            final color = _badgeColor(item['signal']);
                            final List<dynamic> targets = item['targets'] ?? [];

                            return InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TradingViewChartScreen(
                                      symbol: item['symbol'],
                                      timeframe: selectedTimeframe,
                                      high: item['high'],
                                      low: item['low'],
                                      pattern: item['pattern'] ?? '',
                                    ),
                                  ),
                                );
                              },
                              child: Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(color: Colors.white10),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(item['symbol'],
                                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                                              Text('Entry: \$${item['price']}  •  RSI: ${item['rsi']}',
                                                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
                                            ],
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: color.withOpacity(0.15),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: color),
                                            ),
                                            child: Text(item['signal'],
                                                style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('High: \$${item['high']}',
                                              style: const TextStyle(color: Colors.greenAccent, fontSize: 12)),
                                          Text('Low: \$${item['low']}',
                                              style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                                          const Text('चार्ट पाहण्यासाठी टॅप करा →',
                                              style: TextStyle(color: Colors.cyanAccent, fontSize: 11)),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text('Pattern: ${item['pattern'] ?? ''}',
                                          style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
                                      Text('कारण: ${item['reason'] ?? ''}',
                                          style: const TextStyle(color: Colors.white60, fontSize: 12)),
                                      const Divider(height: 16, color: Colors.white12),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text('ATR SL: \$${item['stopLoss']}',
