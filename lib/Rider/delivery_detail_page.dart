// delivery_detail_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_delivery/Rider/delivery_running_page.dart';
import 'package:flutter_delivery/config_url_api/config.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class DeliveryDetailPage extends StatefulWidget {
  final Map<String, dynamic> delivery;
  final String riderId;
  const DeliveryDetailPage({
    super.key,
    required this.delivery,
    required this.riderId,
  });

  @override
  State<DeliveryDetailPage> createState() => _DeliveryDetailPageState();
}

class _DeliveryDetailPageState extends State<DeliveryDetailPage> {
  Map<String, dynamic>? delivery;
  List items = [];
  bool isLoading = true;

  LatLng? pickupLocation;
  LatLng? dropoffLocation;
  LatLng? riderLocation;

  String senderName = '';
  String receiverName = '';
  String senderPhone = '';
  String receiverPhone = '';
  String riderName = '';
  String riderPhone = '';
  String riderCar = '';
  String riderImage = '';
  String pickupAddress = 'กำลังโหลด...';
  String dropoffAddress = 'กำลังโหลด...';

  late MapController mapController;

  @override
  void initState() {
    super.initState();
    delivery = widget.delivery;
    mapController = MapController();
    fetchDeliveryData();
  }

  Future<void> fetchDeliveryData() async {
    try {
      final deliveryId = delivery!['delivery_id'];

      // ดึงตำแหน่ง pickup & dropoff
      await fetchAddress(delivery!['pickup_address'], isPickup: true);
      await fetchAddress(delivery!['dropoff_address'], isPickup: false);

      // ดึงข้อมูลผู้ส่ง-ผู้รับ
      await fetchUser(delivery!['sender_id'], isSender: true);
      await fetchUser(delivery!['receiver_id'], isSender: false);

      // ถ้า current_status >= 2 ให้ดึงไรเดอร์และตำแหน่ง
      final status = delivery!['current_status'];
      if (status >= 2 && status <= 4) {
        await fetchRider(delivery!['rider_id']);
        await fetchRiderLocation(delivery!['rider_id']);
      }

      // ดึงรายการสินค้า
      final itemsUrl = Uri.parse(
        'http://${Config.baseUrl}/get_delivery_items/$deliveryId',
      );
      final itemsResp = await http.get(itemsUrl);
      if (itemsResp.statusCode == 200) {
        final itemsData = jsonDecode(itemsResp.body);
        if (itemsData['success'] == true) {
          items = itemsData['items'] ?? [];
        }
      }
    } catch (e) {
      print("Error: $e");
    } finally {
      setState(() => isLoading = false);
      centerMap();
    }
  }

  void centerMap() {
    if (pickupLocation != null && dropoffLocation != null) {
      final centerLat =
          (pickupLocation!.latitude + dropoffLocation!.latitude) / 2;
      final centerLon =
          (pickupLocation!.longitude + dropoffLocation!.longitude) / 2;
      mapController.move(LatLng(centerLat, centerLon), 13);
    } else if (pickupLocation != null) {
      mapController.move(pickupLocation!, 15);
    } else if (dropoffLocation != null) {
      mapController.move(dropoffLocation!, 15);
    }
  }

  Future<void> fetchUser(String userId, {required bool isSender}) async {
    try {
      final resp = await http.get(Uri.parse("${Config.baseUrl}/user/$userId"));
      final data = jsonDecode(resp.body);
      if (resp.statusCode == 200 && data['success'] == true) {
        final user = data['user'];
        setState(() {
          if (isSender) {
            senderName = user['name'] ?? '';
            senderPhone = user['phone'] ?? '';
          } else {
            receiverName = user['name'] ?? '';
            receiverPhone = user['phone'] ?? '';
          }
        });
      }
    } catch (e) {
      print("Error fetching user $userId: $e");
    }
  }

  Future<void> fetchRider(String riderId) async {
    try {
      final resp = await http.get(
        Uri.parse("${Config.baseUrl}/rider/$riderId"),
      );
      final data = jsonDecode(resp.body);
      if (resp.statusCode == 200 && data['success'] == true) {
        final rider = data['rider'];
        setState(() {
          riderName = rider['name'] ?? '';
          riderPhone = rider['phone'] ?? '';
          riderCar = rider['car'] ?? '';
          riderImage = rider['image'] ?? '';
        });
      }
    } catch (e) {
      print("Error fetching rider $riderId: $e");
    }
  }

  Future<void> fetchAddress(String addressId, {required bool isPickup}) async {
    try {
      final resp = await http.get(
        Uri.parse("${Config.baseUrl}/address_location/$addressId"),
      );
      final data = jsonDecode(resp.body);
      if (resp.statusCode == 200 && data['success'] == true) {
        final lat = double.tryParse(data['latitude'] ?? '');
        final lon = double.tryParse(data['longitude'] ?? '');
        final fullAddr = data['full_address'] ?? '';
        if (lat != null && lon != null) {
          setState(() {
            if (isPickup) {
              pickupLocation = LatLng(lat, lon);
              pickupAddress = fullAddr;
            } else {
              dropoffLocation = LatLng(lat, lon);
              dropoffAddress = fullAddr;
            }
          });
        }
      }
    } catch (e) {
      print("Error fetching address: $e");
    }
  }

  Future<void> fetchRiderLocation(String riderId) async {
    try {
      final resp = await http.get(
        Uri.parse("${Config.baseUrl}/rider_location/$riderId"),
      );
      final data = jsonDecode(resp.body);
      final lat = double.tryParse(data['latitude'] ?? '');
      final lon = double.tryParse(data['longitude'] ?? '');
      if (lat != null && lon != null) {
        setState(() {
          riderLocation = LatLng(lat, lon);
        });
      }
    } catch (e) {
      print("Error fetching rider location: $e");
    }
  }

  Widget deliveryMap() {
    if (pickupLocation == null && dropoffLocation == null)
      return const SizedBox();
    return Container(
      height: 250,
      padding: const EdgeInsets.all(8),
      child: FlutterMap(
        mapController: mapController,
        options: MapOptions(
          initialCenter:
              pickupLocation ??
              dropoffLocation ??
              LatLng(16.246826, 103.251993),
          initialZoom: 13,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://a.tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example',
          ),
          MarkerLayer(
            markers: [
              if (pickupLocation != null)
                Marker(
                  point: pickupLocation!,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.location_pin,
                    color: Colors.red,
                    size: 40,
                  ),
                ),
              if (dropoffLocation != null)
                Marker(
                  point: dropoffLocation!,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.location_pin,
                    color: Colors.blue,
                    size: 40,
                  ),
                ),
              if (riderLocation != null)
                Marker(
                  point: riderLocation!,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.delivery_dining,
                    color: Colors.green,
                    size: 40,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("รายละเอียดงานจัดส่ง"),
        backgroundColor: Colors.deepOrange,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // แผนที่
                  deliveryMap(),
                  const SizedBox(height: 16),

                  // ข้อมูลผู้ส่งและผู้รับ
                  SizedBox(
                    width: double.infinity, // ให้เต็มความกว้างหน้าจอ
                    child: Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "ผู้ส่ง",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text("ชื่อ: $senderName"),
                            Text("เบอร์โทร: $senderPhone"),
                            const Divider(height: 20),
                            Text(
                              "ผู้รับ",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text("ชื่อ: $receiverName"),
                            Text("เบอร์โทร: $receiverPhone"),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ข้อมูลที่อยู่
                  SizedBox(
                    width: double.infinity,
                    child: Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "ที่อยู่",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text("รับจาก: $pickupAddress"),
                            Text("ส่งไป: $dropoffAddress"),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // รายการสินค้า
                  SizedBox(
                    width: double.infinity,
                    child: Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "รายการสินค้า",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange.shade700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...items.map(
                              (item) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Text(
                                  "- ${item['description']} x${item['quantity']}",
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ปุ่มยืนยันรับงาน
                  SizedBox(
                    width: double.infinity,
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              // กดไม่รับงาน → กลับไปหน้าเดิม
                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey.shade400,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              "ไม่รับงาน",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              try {
                                // สมมุติ rider_id ของคนปัจจุบันเก็บในตัวแปร currentRiderId
                                final currentRiderId =
                                    widget.riderId; // ปรับเป็นของจริง

                                final url = Uri.parse(
                                  '${Config.baseUrl}/update_delivery/${delivery!['delivery_id']}',
                                );

                                final response = await http.put(
                                  url,
                                  headers: {'Content-Type': 'application/json'},
                                  body: jsonEncode({
                                    'current_status': 2,
                                    'rider_id': currentRiderId,
                                  }),
                                );

                                if (response.statusCode == 200) {
                                  // อัปเดต delivery object ของ local ด้วย
                                  delivery!['current_status'] = 2;
                                  delivery!['rider_id'] = currentRiderId;

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("รับงานเรียบร้อยแล้ว"),
                                    ),
                                  );

                                  // ไปหน้า DeliveryRunningPage
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => DeliveryRunningPage(
                                        delivery: delivery!,
                                      ),
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "เกิดข้อผิดพลาด: ${response.statusCode}",
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("เกิดข้อผิดพลาด: $e")),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              "ยืนยันรับงาน",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white, // กำหนดสีตัวหนังสือเป็นขาว
                              ),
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
