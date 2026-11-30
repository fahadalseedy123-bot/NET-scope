
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wifi_scan/wifi_scan.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NetScopeApp());
}

const Color bg = Color(0xFF0B0814);
const Color purple = Color(0xFF9B5CFF);
const Color card = Color(0xFF1C1530);

class NetScopeApp extends StatelessWidget {
  const NetScopeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NET SCOPE',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: purple,
          brightness: Brightness.dark,
        ),
      ),
      home: const ScannerPage(),
    );
  }
}

class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  List<WiFiAccessPoint> networks = [];
  StreamSubscription<List<WiFiAccessPoint>>? subscription;

  bool scanning = false;
  String status = 'Ready to scan';
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    subscription = WiFiScan.instance.onScannedResultsAvailable.listen(
      (results) {
        if (!mounted) return;
        setState(() {
          networks = [...results]
            ..sort((a, b) => b.level.compareTo(a.level));
        });
      },
      onError: (error) {
        if (!mounted) return;
        setState(() => errorMessage = error.toString());
      },
    );
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  Future<void> scanNetworks() async {
    if (scanning) return;

    setState(() {
      scanning = true;
      errorMessage = '';
      status = 'Checking permissions...';
    });

    try {
      final permission = await WiFiScan.instance.canStartScan(
        askPermissions: true,
      );

      if (permission != CanStartScan.yes) {
        setState(() {
          scanning = false;
          status = 'Scan unavailable';
          errorMessage =
              'Permission denied or location service is disabled. '
              'Enable Wi-Fi and Location in phone settings.';
        });
        return;
      }

      setState(() => status = 'Scanning nearby networks...');

      final started = await WiFiScan.instance.startScan();

      if (!started) {
        setState(() {
          scanning = false;
          status = 'Scan could not start';
          errorMessage =
              'Android may limit repeated scans. Wait a moment and try again.';
        });
        return;
      }

      await Future.delayed(const Duration(seconds: 5));

      final resultPermission =
          await WiFiScan.instance.canGetScannedResults(
        askPermissions: true,
      );

      if (resultPermission != CanGetScannedResults.yes) {
        setState(() {
          scanning = false;
          status = 'Cannot read scan results';
          errorMessage =
              'Allow location permission and turn on Location services.';
        });
        return;
      }

      final results =
          await WiFiScan.instance.getScannedResults();

      results.sort((a, b) => b.level.compareTo(a.level));

      if (!mounted) return;

      setState(() {
        networks = results;
        scanning = false;
        status = results.isEmpty
            ? 'No visible networks found'
            : 'Scan completed';
        errorMessage = results.isEmpty
            ? 'Make sure Wi-Fi is enabled and try again later.'
            : '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        scanning = false;
        status = 'Scan error';
        errorMessage = e.toString();
      });
    }
  }

  int signalPercent(int dbm) =>
      ((dbm + 100) * 2).clamp(0, 100);

  int getChannel(int frequency) {
    if (frequency == 2484) return 14;
    if (frequency >= 2412 && frequency <= 2472) {
      return ((frequency - 2407) / 5).round();
    }
    if (frequency >= 5000 && frequency < 5925) {
      return ((frequency - 5000) / 5).round();
    }
    if (frequency >= 5925) {
      return ((frequency - 5950) / 5).round();
    }
    return 0;
  }

  String getBand(int frequency) {
    if (frequency >= 5925) return '6 GHz';
    if (frequency >= 4900) return '5 GHz';
    if (frequency >= 2400) return '2.4 GHz';
    return 'Unknown';
  }

  Color getSignalColor(int dbm) {
    if (dbm >= -60) return Colors.greenAccent;
    if (dbm >= -75) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  Widget detail(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              title,
              style: const TextStyle(color: Colors.white54),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget networkCard(WiFiAccessPoint wifi, int index) {
    final percent = signalPercent(wifi.level);
    final signal = getSignalColor(wifi.level);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: purple.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.wifi,
                color: purple,
                size: 30,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  wifi.ssid.isEmpty ? 'Hidden Network' : wifi.ssid,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: TextStyle(
                  color: signal,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percent / 100,
              minHeight: 7,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation(signal),
            ),
          ),
          const SizedBox(height: 14),
          detail('BSSID', wifi.bssid),
          detail('Signal', '${wifi.level} dBm'),
          detail('Frequency', '${wifi.frequency} MHz'),
          detail('Band', getBand(wifi.frequency)),
          detail('Channel', '${getChannel(wifi.frequency)}'),
          detail(
            'Security',
            wifi.capabilities.isEmpty
                ? 'Unknown'
                : wifi.capabilities,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  const Icon(
                    Icons.radar,
                    color: purple,
                    size: 42,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NET SCOPE',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                        Text(
                          'WI-FI NETWORK ANALYZER',
                          style: TextStyle(
                            color: purple,
                            fontSize: 10,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.shield_outlined,
                    color: purple,
                    size: 28,
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              padding: const EdgeInsets.all(20),
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF39215C),
                    Color(0xFF1C1530),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: purple.withOpacity(0.4)),
              ),
              child: Column(
                children: [
                  const Text(
                    'NETWORK DISCOVERY',
                    style: TextStyle(
                      letterSpacing: 2,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Icon(
                    scanning ? Icons.radar : Icons.wifi_tethering,
                    size: 62,
                    color: purple,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  if (errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      errorMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.orangeAccent,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: scanning ? null : scanNetworks,
                      icon: Icon(
                        scanning ? Icons.hourglass_top : Icons.search,
                      ),
                      label: Text(
                        scanning ? 'SCANNING...' : 'START SCAN',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: purple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'NEARBY NETWORKS',
                      style: TextStyle(
                        color: purple,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  Text(
                    '${networks.length} FOUND',
                    style: const TextStyle(color: Colors.white60),
                  ),
                ],
              ),
            ),
            Expanded(
              child: networks.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi_find,
                            size: 60,
                            color: Colors.white24,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No networks scanned yet',
                            style: TextStyle(color: Colors.white54),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Press START SCAN to find Wi-Fi',
                            style: TextStyle(
                              color: Colors.white30,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: networks.length,
                      itemBuilder: (context, index) =>
                          networkCard(networks[index], index),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
