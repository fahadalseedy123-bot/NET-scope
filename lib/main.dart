
import 'package:flutter/material.dart';
import 'package:wifi_scan/wifi_scan.dart';

void main() {
  runApp(const NetScopeApp());
}

const Color purple = Color(0xFF211832);
const Color darkPurple = Color(0xFF171222);
const Color accent = Color(0xFF9B7BCE);
const Color offWhite = Color(0xFFF4F0F8);
const Color cardColor = Color(0xFF302443);

class NetScopeApp extends StatelessWidget {
  const NetScopeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NET Scope',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: darkPurple,
        colorScheme: const ColorScheme.dark(
          primary: accent,
          surface: cardColor,
        ),
        fontFamily: 'Roboto',
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<WiFiAccessPoint> networks = [];
  bool loading = false;
  String status = 'Ready to scan';

  Future<void> scanWifi() async {
    setState(() {
      loading = true;
      status = 'Scanning nearby networks...';
    });

    try {
      final can = await WiFiScan.instance.canStartScan(
        askPermissions: true,
      );

      if (can != CanStartScan.yes) {
        if (!mounted) return;
        setState(() {
          status = 'Permission or location service required';
          loading = false;
        });
        return;
      }

      await WiFiScan.instance.startScan();

      await Future.delayed(const Duration(seconds: 3));

      final result = await WiFiScan.instance.canGetScannedResults(
        askPermissions: true,
      );

      if (result == CanGetScannedResults.yes) {
        final data = await WiFiScan.instance.getScannedResults();

        data.sort((a, b) => b.level.compareTo(a.level));

        if (!mounted) return;
        setState(() {
          networks = data;
          status = '${data.length} networks found';
          loading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          status = 'Unable to read scan results';
          loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        status = 'Scan failed. Please try again.';
        loading = false;
      });
    }
  }

  String getBand(int frequency) {
    if (frequency >= 5925) return '6 GHz';
    if (frequency >= 4900) return '5 GHz';
    return '2.4 GHz';
  }

  int getChannel(int frequency) {
    if (frequency >= 2412 && frequency <= 2472) {
      return ((frequency - 2407) / 5).round();
    }
    if (frequency == 2484) return 14;
    if (frequency >= 5000) {
      return ((frequency - 5000) / 5).round();
    }
    if (frequency >= 5955) {
      return ((frequency - 5950) / 5).round();
    }
    return 0;
  }

  Color signalColor(int level) {
    if (level >= -55) return const Color(0xFF70D6A0);
    if (level >= -70) return const Color(0xFFE8C477);
    return const Color(0xFFE98282);
  }

  String signalText(int level) {
    if (level >= -55) return 'Excellent';
    if (level >= -67) return 'Good';
    if (level >= -75) return 'Fair';
    return 'Weak';
  }

  void showDetails(WiFiAccessPoint ap) {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'NETWORK DETAILS',
                style: TextStyle(
                  color: accent,
                  fontSize: 12,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                ap.ssid.isEmpty ? 'Hidden Network' : ap.ssid,
                style: const TextStyle(
                  color: offWhite,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              detailRow('Signal Strength', '${ap.level} dBm'),
              detailRow('Frequency', '${ap.frequency} MHz'),
              detailRow('Band', getBand(ap.frequency)),
              detailRow('Channel', '${getChannel(ap.frequency)}'),
              detailRow('BSSID / MAC', ap.bssid),
              detailRow('Security', ap.capabilities),
              detailRow('Wi-Fi Standard', ap.standard.name),
              if (ap.channelWidth != null)
                detailRow('Channel Width', ap.channelWidth!.name),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('CLOSE'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: Colors.white60),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: offWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget statCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: accent, size: 22),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                color: offWhite,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget networkCard(WiFiAccessPoint ap) {
    final color = signalColor(ap.level);
    final percent = ((ap.level + 100) * 2).clamp(0, 100) / 100;

    return GestureDetector(
      onTap: () => showDetails(ap),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: purple,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.wifi,
                    color: accent,
                    size: 27,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ap.ssid.isEmpty ? 'Hidden Network' : ap.ssid,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: offWhite,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${getBand(ap.frequency)}  •  CH ${getChannel(ap.frequency)}',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${ap.level} dBm',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      signalText(ap.level),
                      style: TextStyle(color: color, fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 15),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: percent,
                minHeight: 5,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.speed,
                  size: 14,
                  color: Colors.white38,
                ),
                const SizedBox(width: 5),
                Text(
                  '${ap.frequency} MHz',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                const Text(
                  'VIEW DETAILS',
                  style: TextStyle(
                    color: accent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 10,
                  color: accent,
                ),
              ],
            ),
          ],
        ),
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
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.wifi_tethering,
                      color: accent,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'NET Scope',
                          style: TextStyle(
                            color: offWhite,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Wi-Fi Network Analyzer',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: loading ? null : scanWifi,
                    icon: const Icon(
                      Icons.refresh,
                      color: accent,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(22),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF493267),
                          Color(0xFF2A203C),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NETWORK ANALYSIS',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Discover nearby\nWi-Fi networks.',
                          style: TextStyle(
                            color: offWhite,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: loading ? null : scanWifi,
                            icon: loading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: purple,
                                    ),
                                  )
                                : const Icon(Icons.radar),
                            label: Text(
                              loading ? 'SCANNING...' : 'START SCANNING',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: offWhite,
                              foregroundColor: purple,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      statCard(
                        'Networks Found',
                        '${networks.length}',
                        Icons.wifi,
                      ),
                      const SizedBox(width: 12),
                      statCard(
                        '5 GHz Networks',
                        '${networks.where((n) => n.frequency >= 4900 && n.frequency < 5925).length}',
                        Icons.network_wifi,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Nearby Networks',
                          style: TextStyle(
                            color: offWhite,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '${networks.length} FOUND',
                        style: const TextStyle(
                          color: accent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    status,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 15),
                  if (networks.isEmpty && !loading)
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.wifi_find,
                            color: accent,
                            size: 48,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No Networks Yet',
                            style: TextStyle(
                              color: offWhite,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Tap Start Scanning to discover nearby networks.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ...networks.map(networkCard),
                  const SizedBox(height: 20),
                  const Center(
                    child: Text(
                      'NET SCOPE  •  NETWORK ANALYSIS',
                      style: TextStyle(
                        color: Colors.white30,
                        fontSize: 10,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
