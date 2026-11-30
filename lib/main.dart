
import 'package:flutter/material.dart';
import 'package:wifi_scan/wifi_scan.dart';

void main() {
  runApp(const NetScopeApp());
}

class NetScopeApp extends StatelessWidget {
  const NetScopeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF100B20),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFAC68FF),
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
  bool scanning = false;
  String status = 'Ready to scan';

  Future<void> scanNetworks() async {
    setState(() {
      scanning = true;
      status = 'Scanning nearby networks...';
    });

    try {
      final can = await WiFiScan.instance.canStartScan(
        askPermissions: true,
      );

      if (can != CanStartScan.yes) {
        setState(() {
          scanning = false;
          status = 'Permission or Wi-Fi service unavailable';
        });
        return;
      }

      await WiFiScan.instance.startScan();

      await Future.delayed(const Duration(seconds: 3));

      final results = await WiFiScan.instance.getScannedResults();

      results.sort((a, b) => b.level.compareTo(a.level));

      if (!mounted) return;

      setState(() {
        networks = results;
        scanning = false;
        status = results.isEmpty
            ? 'No networks found. Try again.'
            : 'Scan completed successfully';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        scanning = false;
        status = 'Scan failed: $e';
      });
    }
  }

  int getSignalPercent(int dbm) {
    return (((dbm + 100) * 2).clamp(0, 100)).toInt();
  }

  String getBand(int frequency) {
    if (frequency >= 5925) return '6 GHz';
    if (frequency >= 4900) return '5 GHz';
    return '2.4 GHz';
  }

  int getChannel(int frequency) {
    if (frequency >= 2412 && frequency <= 2484) {
      return frequency == 2484
          ? 14
          : ((frequency - 2407) / 5).round();
    }
    if (frequency >= 5000 && frequency < 5925) {
      return ((frequency - 5000) / 5).round();
    }
    if (frequency >= 5925) {
      return ((frequency - 5950) / 5).round();
    }
    return 0;
  }

  Color signalColor(int dbm) {
    if (dbm >= -60) return Colors.greenAccent;
    if (dbm >= -75) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B1230),
        title: const Text(
          'NET SCOPE',
          style: TextStyle(
            color: Color(0xFFC58AFF),
            fontWeight: FontWeight.bold,
            letterSpacing: 3,
          ),
        ),
        centerTitle: true,
        leading: const Icon(
          Icons.wifi_tethering,
          color: Color(0xFFC58AFF),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Icon(
              Icons.radar,
              size: 75,
              color: Color(0xFFB36AFF),
            ),
            const SizedBox(height: 12),
            const Text(
              'NETWORK SCANNER',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              status,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 18),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: scanning ? null : scanNetworks,
                icon: Icon(
                  scanning ? Icons.hourglass_top : Icons.wifi_find,
                ),
                label: Text(
                  scanning ? 'SCANNING...' : 'SCAN NETWORKS',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF883BCE),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'DETECTED NETWORKS',
                    style: TextStyle(
                      color: Color(0xFFC58AFF),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text('${networks.length} FOUND'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: networks.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.wifi_off,
                            size: 55,
                            color: Colors.white24,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No networks displayed',
                            style: TextStyle(color: Colors.white54),
                          ),
                          Text(
                            'Press SCAN NETWORKS to begin',
                            style: TextStyle(color: Colors.white38),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: networks.length,
                      itemBuilder: (context, index) {
                        final wifi = networks[index];
                        final percent = getSignalPercent(wifi.level);

                        return Card(
                          color: const Color(0xFF211735),
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                            side: const BorderSide(
                              color: Color(0xFF59347D),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.wifi,
                                      size: 30,
                                      color: signalColor(wifi.level),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        wifi.ssid.isEmpty
                                            ? 'Hidden Network'
                                            : wifi.ssid,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 17,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$percent%',
                                      style: TextStyle(
                                        color: signalColor(wifi.level),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: percent / 100,
                                    minHeight: 7,
                                    backgroundColor: Colors.white12,
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(
                                      signalColor(wifi.level),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text('BSSID: ${wifi.bssid}'),
                                Text('Signal: ${wifi.level} dBm'),
                                Text(
                                  'Frequency: ${wifi.frequency} MHz',
                                ),
                                Text(
                                  'Band: ${getBand(wifi.frequency)}',
                                ),
                                Text(
                                  'Channel: ${getChannel(wifi.frequency)}',
                                ),
                                Text(
                                  'Security: ${wifi.capabilities}',
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
