import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_delivery/config_url_api/config.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class SenderDetailsPage extends StatefulWidget {
  final String deliveryId;

  const SenderDetailsPage({super.key, required this.deliveryId});

  @override
  State<SenderDetailsPage> createState() => _SenderDetailsPageState();
}

class _SenderDetailsPageState extends State<SenderDetailsPage> {
  Map<String, dynamic>? delivery;
  List items = [];
  bool isLoading = true;
  List<Map<String, dynamic>> deliveryPhotos = [];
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
    mapController = MapController();
    fetchDeliveryData();
    fetchDeliveryPhotos();
  }

  Future<void> fetchDeliveryPhotos() async {
    try {
      final url = Uri.parse(
        "${Config.baseUrl}/delivery_photos/${widget.deliveryId}",
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            // กรองเอาเฉพาะ status != 1
            deliveryPhotos = List<Map<String, dynamic>>.from(
              data['photos']
                  .where((photo) => photo['status'] != 1)
                  .map(
                    (photo) => {
                      "photo": photo['photo'] ?? '',
                      "status": photo['status'] ?? 0,
                    },
                  ),
            );
          });
        }
      }
    } catch (e) {
      print("Error fetching delivery photos: $e");
    }
  }

  Future<void> fetchDeliveryData() async {
    try {
      final deliveryUrl = Uri.parse(
        '${Config.baseUrl}/get_delivery/${widget.deliveryId}',
      );
      final deliveryResp = await http.get(deliveryUrl);

      if (deliveryResp.statusCode == 200) {
        final deliveryData = jsonDecode(deliveryResp.body);
        if (deliveryData['success']) {
          delivery = deliveryData['delivery'];

          // ดึงตำแหน่งที่อยู่
          await fetchAddress(delivery!['pickup_address'], isPickup: true);
          await fetchAddress(delivery!['dropoff_address'], isPickup: false);

          // ดึงข้อมูลผู้ส่งและผู้รับ
          await fetchUser(delivery!['sender_id'], isSender: true);
          await fetchUser(delivery!['receiver_id'], isSender: false);

          // ถ้า current_status = 2–4 ให้ดึงข้อมูลไรเดอร์
          final status = delivery!['current_status'];
          if (status >= 2 && status <= 4) {
            final riderId = delivery!['rider_id'];
            await fetchRider(riderId);
            await fetchRiderLocation(riderId);
          }
        }
      }

      // ดึงรายการสินค้า
      final itemsUrl = Uri.parse(
        '${Config.baseUrl}/get_delivery_items/${widget.deliveryId}',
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

      // ปรับ Center Map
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

  Widget userInfoCard() {
    // เพิ่มฟังก์ชันแปลง current_status เป็นข้อความและสี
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

    final statusInfo = delivery != null
        ? getStatusData(delivery!['current_status'] ?? 0)
        : getStatusData(0);

    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.grey.shade100,
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // แสดงสถานะปัจจุบันด้านบน
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: statusInfo['color'],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusInfo['text'],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),

              // ไรเดอร์ (ถ้ามี)
              if (delivery != null &&
                  delivery!['current_status'] >= 2 &&
                  delivery!['current_status'] <= 4)
                Column(
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 70,
                        backgroundImage: riderImage.isNotEmpty
                            ? NetworkImage(riderImage)
                            : null,
                        child: riderImage.isEmpty
                            ? const Icon(
                                Icons.person,
                                size: 60,
                                color: Colors.white,
                              )
                            : null,
                        backgroundColor: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        riderName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(child: Text("เบอร์: $riderPhone")),
                    Center(child: Text("รถ: $riderCar")),
                    const Divider(height: 16, color: Colors.grey),
                  ],
                ),

              // ผู้ส่ง
              Row(
                children: [
                  const Icon(Icons.person, color: Colors.deepOrange),
                  const SizedBox(width: 8),
                  Text(
                    "ผู้ส่ง: $senderName",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.phone, color: Colors.green),
                  const SizedBox(width: 8),
                  Text(
                    "เบอร์: $senderPhone",
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
              const Divider(height: 16, color: Colors.grey),

              // ผู้รับ
              Row(
                children: [
                  const Icon(Icons.person_outline, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    "ผู้รับ: $receiverName",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.phone, color: Colors.green),
                  const SizedBox(width: 8),
                  Text(
                    "เบอร์: $receiverPhone",
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
              const Divider(height: 16, color: Colors.grey),

              // ที่อยู่
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on, color: Colors.red),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "ที่อยู่ผู้ส่ง: $pickupAddress",
                          style: const TextStyle(fontSize: 14),
                        ),
                        Text(
                          "ที่อยู่ผู้รับ: $dropoffAddress",
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget itemsList() {
    return Column(
      children: items.map((item) {
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,

              children: [
                if (item['photo_url'] != null)
                  Image.network(
                    item['photo_url'],
                    width: 320,
                    height: 200,
                    fit: BoxFit.cover,
                  )
                else
                  const Icon(Icons.inventory, size: 80, color: Colors.grey),
                const SizedBox(height: 10),
                Text(
                  "รายละเอียดสินค้า: ${item['description']}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  "จำนวน: ${item['quantity'] ?? '-'}  น้ำหนัก: ${item['weight'] ?? '-'} kg",
                  style: const TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget deliveryPhotosList() {
    // กรองเอาเฉพาะ status != 1
    final filteredPhotos =
        deliveryPhotos.where((item) => item['status'] != 1).toList()
          ..sort((a, b) => (a['status'] as int).compareTo(b['status'] as int));

    if (filteredPhotos.isEmpty) return const SizedBox();

    return Column(
      children: filteredPhotos.map((item) {
        final photoUrl = item['photo'];
        final status = item['status'];
        String statusText;
        Color statusColor;

        // แปลง status เป็นข้อความและสี
        switch (status) {
          case 2:
            statusText = "รับงานแล้ว";
            statusColor = Colors.orange;
            break;
          case 3:
            statusText = "กำลังจัดส่ง";
            statusColor = Colors.yellow;
            break;
          case 4:
            statusText = "จัดส่งสำเร็จ";
            statusColor = Colors.green;
            break;
          default:
            statusText = "ไม่ทราบสถานะ";
            statusColor = Colors.grey.shade300;
        }

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Column(
            children: [
              Image.network(
                photoUrl,
                width: 320,
                height: 200,
                fit: BoxFit.cover,
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(6),
                color: statusColor,
                child: Text(
                  statusText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("รายละเอียดการจัดส่ง"),
        backgroundColor: Colors.deepOrange,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  deliveryMap(),
                  userInfoCard(),

                  const SizedBox(height: 10),
                  Text("สินค้าทั้งหมด", style: TextStyle(fontSize: 20)),
                  itemsList(),
                  const SizedBox(height: 20),
                  deliveryPhotosList(),
                ],
              ),
            ),
    );
  }
}
