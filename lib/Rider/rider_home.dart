import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_delivery/Rider/delivery_detail_page.dart';
import 'package:flutter_delivery/config_url_api/config.dart';
import 'package:http/http.dart' as http;

import '../home_page.dart';

class RiderHomePage extends StatefulWidget {
  final String riderId;

  const RiderHomePage({super.key, required this.riderId});

  @override
  State<RiderHomePage> createState() => _RiderHomePageState();
}

class _RiderHomePageState extends State<RiderHomePage> {
  int _currentIndex = 0; // สำหรับเก็บหน้าปัจจุบัน
  bool isLoading = true;
  String name = '';
  String phone = '';
  String car = '123';
  String imageUrl = '';

  List<Map<String, dynamic>> deliveries = [];

  @override
  void initState() {
    super.initState();
    fetchRiderInfo();
    fetchRiderDeliveries();
  }

  Future<void> fetchRiderInfo() async {
    try {
      final url = Uri.parse(
        '${Config.baseUrl}/rider/${widget.riderId}',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final rider = data['rider'];
          setState(() {
            name = rider['name'] ?? '';
            phone = rider['phone'] ?? '';
            car = rider['car'] ?? '123';
            imageUrl = rider['image'] ?? '';
          });
        }
      }
    } catch (e) {
      debugPrint('Exception: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchRiderDeliveries() async {
    setState(() => isLoading = true);
    try {
      final url = Uri.parse('${Config.baseUrl}/deliveries_pending');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            deliveries = List<Map<String, dynamic>>.from(data['deliveries']);
          });
        }
      } else {
        debugPrint('Error status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Exception: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  String getStatusText(int status) {
    switch (status) {
      case 1:
        return "รอรับงาน";
      case 2:
        return "รับงานแล้ว";
      case 3:
        return "กำลังจัดส่ง";
      case 4:
        return "จัดส่งสำเร็จ";
      default:
        return "ไม่ทราบสถานะ";
    }
  }

  Color getStatusColor(int status) {
    switch (status) {
      case 1:
        return Colors.grey;
      case 2:
        return Colors.orange;
      case 3:
        return Colors.yellow;
      case 4:
        return Colors.green;
      default:
        return Colors.grey.shade300;
    }
  }

  // หน้า Orders (เรียงแนวนอน)
  Widget ordersPage() {
    return deliveries.isEmpty
        ? const Center(
            child: Text(
              "ยังไม่มีงานจัดส่ง",
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          )
        : ListView.builder(
            itemCount: deliveries.length,
            itemBuilder: (context, index) {
              final item = deliveries[index];

              final senderName =
                  item['sender'] != null && item['sender']['name'] != null
                  ? item['sender']['name']
                  : 'ไม่ระบุผู้ส่ง';
              final receiverName =
                  item['receiver'] != null && item['receiver']['name'] != null
                  ? item['receiver']['name']
                  : 'ไม่ระบุผู้รับ';
              final statusText = getStatusText(item['current_status'] ?? 1);
              final statusColor = getStatusColor(item['current_status'] ?? 1);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      // สถานะ
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusText,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // ข้อมูลผู้ส่ง-ผู้รับ
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "ผู้ส่ง: $senderName",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              "ผู้รับ: $receiverName",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                        ),
                      ),

                      // ปุ่มกดรับงาน
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DeliveryDetailPage(
                                delivery: item,
                                riderId: widget.riderId,
                              ),
                            ),
                          );
                        },
                        child: const Text("กดรับงาน"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            255,
                            45,
                            254,
                            62,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
  }

  Widget profilePage() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Container(
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.deepOrange.shade200,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: imageUrl.isNotEmpty
                      ? NetworkImage(imageUrl)
                      : null,
                  child: imageUrl.isEmpty
                      ? const Icon(Icons.person, size: 60)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              name.isNotEmpty ? name : 'ไม่ระบุชื่อ',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'ไรเดอร์',
              style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 24),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 4,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.phone, color: Colors.deepOrange),
                    title: const Text(
                      "เบอร์โทร",
                      style: TextStyle(fontSize: 16),
                    ),
                    subtitle: Text(
                      phone.isNotEmpty ? phone : '-',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(
                      Icons.directions_car,
                      color: Colors.deepOrange,
                    ),
                    title: const Text(
                      "ทะเบียนรถ",
                      style: TextStyle(fontSize: 16),
                    ),
                    subtitle: Text(
                      car.isNotEmpty ? car : '-',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                // ออกจากระบบแล้วไปหน้า HomePage
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => HomePage(),
                  ), // แทนด้วยหน้า HomePage ของคุณ
                );
              },
              icon: const Icon(Icons.logout),
              label: const Text("ออกจากระบบ"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> pages = [ordersPage(), profilePage()];

    return WillPopScope(
      onWillPop: () async {
        // ป้องกันไม่ให้ย้อนกลับ
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('หน้าหลักไรเดอร์'),
          backgroundColor: Colors.deepOrange,
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : pages[_currentIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          selectedItemColor: Colors.deepOrange,
          unselectedItemColor: Colors.grey.shade600,
          onTap: (index) {
            setState(() => _currentIndex = index);
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.delivery_dining),
              label: 'ส่งออเดอร์',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'โปรไฟล์'),
          ],
        ),
      ),
    );
  }
}
