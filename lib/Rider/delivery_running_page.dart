// delivery_running_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_delivery/Rider/rider_home.dart';
import 'package:flutter_delivery/config_url_api/config.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class DeliveryRunningPage extends StatefulWidget {
  final Map<String, dynamic> delivery;

  const DeliveryRunningPage({super.key, required this.delivery});

  @override
  State<DeliveryRunningPage> createState() => _DeliveryRunningPageState();
}

class _DeliveryRunningPageState extends State<DeliveryRunningPage> {
  Map<String, dynamic>? delivery;
  List items = [];
  bool isLoading = true;
  File? selectedImage;
  bool uploading = false;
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
  String pickupAddress = '';
  String dropoffAddress = '';

  late MapController mapController;

  @override
  void initState() {
    super.initState();
    mapController = MapController();
    delivery = widget.delivery;
    fetchDeliveryData();
  }

  Map<String, dynamic> getStatusData(int status) {
    switch (status) {
      case 1:
        return {
          "text": "รอไรเดอร์รับงาน",
          "color": const Color.fromARGB(255, 185, 185, 185),
        };
      case 2:
        return {
          "text": "ไรเดอร์รับงาน",
          "color": const Color.fromARGB(255, 223, 121, 37),
        };
      case 3:
        return {
          "text": "กำลังจัดส่ง",
          "color": const Color.fromARGB(255, 240, 234, 48),
        };
      case 4:
        return {
          "text": "จัดส่งสำเร็จ",
          "color": const Color.fromARGB(255, 0, 255, 8),
        };
      default:
        return {"text": "ไม่ทราบสถานะ", "color": Colors.grey.shade200};
    }
  }

  Future<void> pickAndUploadImage() async {
    if (delivery == null) return;

    final currentStatus = delivery!['current_status'] ?? 1;

    String confirmMessage = "";
    if (currentStatus == 2) {
      confirmMessage = "คุณต้องการยืนยันกำลังจัดส่งหรือไม่?";
    } else if (currentStatus == 3) {
      confirmMessage = "คุณต้องการยืนยันจัดส่งเสร็จสิ้นหรือไม่?";
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("ไม่สามารถถ่ายรูปได้ในสถานะนี้")),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("ยืนยัน"),
        content: Text(confirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("ยกเลิก"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("ยืนยัน"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera);
    if (pickedFile == null) return;

    setState(() => selectedImage = File(pickedFile.path));
    setState(() => uploading = true);

    try {
      final url = Uri.parse(
        '${Config.baseUrl}/delivery_photo/${delivery!['delivery_id']}',
      );

      var request = http.MultipartRequest('POST', url);
      request.files.add(
        await http.MultipartFile.fromPath('photo', selectedImage!.path),
      );
      request.fields['status'] = currentStatus.toString();

      var response = await request.send();
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("อัปโหลดรูปสำเร็จ")));

        // โหลดข้อมูลล่าสุดจาก server
        await fetchDeliveryData();

        // รีบิวด์หน้าด้วยข้อมูลใหม่
        setState(() {});
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("เกิดข้อผิดพลาด: ${response.statusCode}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("เกิดข้อผิดพลาด: $e")));
    } finally {
      setState(() => uploading = false);
    }
  }

  Future<void> fetchDeliveryData() async {
    try {
      // 1️⃣ ดึงข้อมูล delivery ล่าสุดจาก server
      final deliveryResp = await http.get(
        Uri.parse(
          "${Config.baseUrl}/delivery/${delivery!['delivery_id']}",
        ),
      );
      if (deliveryResp.statusCode == 200) {
        final data = jsonDecode(deliveryResp.body);
        if (data['success'] == true && data['delivery'] != null) {
          setState(() {
            delivery = data['delivery'];
          });
        }
      }

      // ดึงตำแหน่งที่อยู่
      await fetchAddress(delivery!['pickup_address'], isPickup: true);
      await fetchAddress(delivery!['dropoff_address'], isPickup: false);

      // ดึงข้อมูลผู้ส่งและผู้รับ
      await fetchUser(delivery!['sender_id'], isSender: true);
      await fetchUser(delivery!['receiver_id'], isSender: false);

      // ดึงข้อมูลไรเดอร์
      final riderId = delivery!['rider_id'];
      await fetchRider(riderId);
      await fetchRiderLocation(riderId);

      // ดึงรายการสินค้า
      final itemsUrl = Uri.parse(
        '${Config.baseUrl}/get_delivery_items/${delivery!['delivery_id']}',
      );
      final itemsResp = await http.get(itemsUrl);
      if (itemsResp.statusCode == 200) {
        final itemsData = jsonDecode(itemsResp.body);
        if (itemsData['success']) {
          items = itemsData['items'] ?? [];
        }
      }
    } catch (e) {
      print('Error: $e');
    } finally {
      setState(() => isLoading = false);
      _moveMapCenter();
    }
  }

  void _moveMapCenter() {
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
      final response = await http.get(
        Uri.parse("${Config.baseUrl}/user/$userId"),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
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
      final response = await http.get(
        Uri.parse("${Config.baseUrl}/rider/$riderId"),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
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
      final response = await http.get(
        Uri.parse("${Config.baseUrl}/address_location/$addressId"),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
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
      }
    } catch (e) {
      print("Error fetching address: $e");
    }
  }

  Future<void> fetchRiderLocation(String riderId) async {
    try {
      final response = await http.get(
        Uri.parse("${Config.baseUrl}/rider_location/$riderId"),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final lat = double.tryParse(data['latitude'] ?? '');
        final lon = double.tryParse(data['longitude'] ?? '');
        if (lat != null && lon != null) {
          setState(() {
            riderLocation = LatLng(lat, lon);
          });
        }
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

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // ❌ กันการกดย้อนกลับ
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false, // ❌ ซ่อนปุ่มย้อนกลับบน AppBar
          title: const Text("งานกำลังจัดส่ง"),
          backgroundColor: Colors.deepOrange,
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    deliveryMap(),
                    const SizedBox(height: 12),

                    // แสดงสถานะปัจจุบัน
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "สถานะปัจจุบัน:",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange.shade700,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: getStatusData(
                                  delivery!['current_status'] ?? 1,
                                )['color'],
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                getStatusData(
                                  delivery!['current_status'] ?? 1,
                                )['text'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // ปุ่มกลับหน้าหลักเมื่อสถานะ = 4
                    if (delivery!['current_status'] == 4)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => RiderHomePage(
                                    riderId:
                                        delivery!['rider_id'], // ✅ ส่งค่า rider_id จริงจาก delivery
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              "กลับไปหน้าหลัก",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    // ข้อมูลผู้ส่ง/ผู้รับ
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: uploading
                                    ? null
                                    : pickAndUploadImage,
                                icon: const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                ),
                                label: Text(
                                  uploading
                                      ? "กำลังอัปโหลด..."
                                      : "ถ่าย/อัปโหลดรูปงานส่ง",
                                  style: const TextStyle(
                                    color: Colors
                                        .white, // กำหนดสีตัวหนังสือเป็นขาว
                                  ),
                                ),

                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepOrange,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            if (selectedImage != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Center(
                                  child: Image.file(
                                    selectedImage!,
                                    height: 200,
                                  ),
                                ),
                              ),
                            SizedBox(height: 10),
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

                    const SizedBox(height: 12),

                    // ที่อยู่
                    SizedBox(
                      width: double.infinity, // กว้างเต็มหน้าจอ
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
                      width: double.infinity, // กว้างเต็มหน้าจอ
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
                  ],
                ),
              ),
      ),
    );
  }
}
