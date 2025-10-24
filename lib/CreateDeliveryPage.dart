import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_delivery/config_url_api/config.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CreateDeliveryPage extends StatefulWidget {
  final String senderId;
  final String receiverId;
  final String senderAddressId;
  final String receiverAddressId;

  const CreateDeliveryPage({
    super.key,
    required this.senderId,
    required this.receiverId,
    required this.senderAddressId,
    required this.receiverAddressId,
  });

  @override
  State<CreateDeliveryPage> createState() => _CreateDeliveryPageState();
}

class DeliveryItem {
  TextEditingController descController = TextEditingController();
  TextEditingController quantityController = TextEditingController();
  TextEditingController weightController = TextEditingController();
  XFile? image;

  Map<String, dynamic> toMap() {
    return {
      "description": descController.text,
      "quantity": int.tryParse(quantityController.text) ?? 1,
      "weight": double.tryParse(weightController.text) ?? 0.0,
      "photo_url": null,
    };
  }
}

class _CreateDeliveryPageState extends State<CreateDeliveryPage> {
  List<DeliveryItem> items = [DeliveryItem()];
  bool isLoading = false;
  final ImagePicker picker = ImagePicker();
  late MapController mapController;
  String senderName = "";
  String receiverName = "";
  String receivernumber = "";
  String sendernumber = "";
  LatLng? senderLocation;
  LatLng? receiverLocation;
  String senderAddress = "กำลังโหลดตำแหน่งผู้ส่ง...";
  String receiverAddress = "กำลังโหลดตำแหน่งผู้รับ...";
  @override
  void initState() {
    super.initState();
    mapController = MapController();

    fetchUser(widget.senderId).then((user) {
      if (user != null) setState(() => senderName = user['name'] ?? '');
    });
    fetchUser(widget.receiverId).then((user) {
      if (user != null) setState(() => receiverName = user['name'] ?? '');
    });
    fetchUser(widget.receiverId).then((user) {
      if (user != null) setState(() => sendernumber = user['phone'] ?? '');
    });
    fetchUser(widget.receiverId).then((user) {
      if (user != null) setState(() => receivernumber = user['phone'] ?? '');
    });

    _fetchAddressLocation(widget.senderAddressId, isSender: true);
    _fetchAddressLocation(widget.receiverAddressId, isSender: false);
  }

  Future<Map<String, dynamic>?> fetchUser(String userId) async {
    try {
      final response = await http.get(
        Uri.parse("${Config.baseUrl}/user/$userId"),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        return data['user']; // ส่งกลับข้อมูลผู้ใช้
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<void> _fetchAddressLocation(
    String addressId, {
    required bool isSender,
  }) async {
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
              if (isSender) {
                senderLocation = LatLng(lat, lon);
                senderAddress = fullAddr;
              } else {
                receiverLocation = LatLng(lat, lon);
                receiverAddress = fullAddr;
              }

              // ปรับ center map แบบ manual
              if (senderLocation != null && receiverLocation != null) {
                final centerLat =
                    (senderLocation!.latitude + receiverLocation!.latitude) / 2;
                final centerLon =
                    (senderLocation!.longitude + receiverLocation!.longitude) /
                    2;
                mapController.move(LatLng(centerLat, centerLon), 13);
              } else if (senderLocation != null) {
                mapController.move(senderLocation!, 15);
              } else if (receiverLocation != null) {
                mapController.move(receiverLocation!, 15);
              }
            });
          }
        } else {
          print("Error fetching address: ${data['message']}");
        }
      }
    } catch (e) {
      print("Exception fetching address: $e");
    }
  }

  Future<void> pickImage(int index) async {
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() => items[index].image = pickedFile);
    }
  }

  void addItem() => setState(() => items.add(DeliveryItem()));
  void removeItem(int index) {
    if (items.length > 1) setState(() => items.removeAt(index));
  }

  Future<void> createDelivery() async {
    for (var item in items) {
      if (item.descController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("กรุณากรอกคำอธิบายสินค้า")),
        );
        return;
      }
    }

    setState(() => isLoading = true);

    try {
      var uri = Uri.parse("${Config.baseUrl}/create_delivery");
      var request = http.MultipartRequest('POST', uri);

      request.fields['sender_id'] = widget.senderId;
      request.fields['receiver_id'] = widget.receiverId;
      request.fields['pickup_address'] = widget.senderAddressId;
      request.fields['dropoff_address'] = widget.receiverAddressId;
      request.fields['items'] = jsonEncode(
        items.map((e) => e.toMap()).toList(),
      );

      for (int i = 0; i < items.length; i++) {
        if (items[i].image != null) {
          request.files.add(
            await http.MultipartFile.fromPath(
              'photos',
              items[i].image!.path,
              filename: 'item_$i.png',
            ),
          );
        }
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      final res = jsonDecode(response.body);

      if (response.statusCode == 200 && res["success"] == true) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("สร้างออเดอร์เรียบร้อย")));
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res["message"] ?? "เกิดข้อผิดพลาด")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("เกิดข้อผิดพลาด: $e")));
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    for (var item in items) {
      item.descController.dispose();
      item.quantityController.dispose();
      item.weightController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("สร้างออเดอร์ Delivery"),
        backgroundColor: Colors.deepOrange,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Map
            Container(
              height: 250,
              padding: const EdgeInsets.all(8),
              child: FlutterMap(
                mapController: mapController,
                options: MapOptions(
                  initialCenter:
                      senderLocation ?? LatLng(16.246826, 103.251993),
                  initialZoom: 15,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://a.tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example',
                  ),
                  MarkerLayer(
                    markers: [
                      if (senderLocation != null)
                        Marker(
                          point: senderLocation!,
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.red,
                            size: 40,
                          ),
                        ),
                      if (receiverLocation != null)
                        Marker(
                          point: receiverLocation!,
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.blue,
                            size: 40,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                color: Colors.grey.shade100,
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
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
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.phone, color: Colors.green),
                          const SizedBox(width: 8),
                          Text(
                            "เบอร์: $sendernumber",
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
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.phone, color: Colors.green),
                          const SizedBox(width: 8),
                          Text(
                            "เบอร์: $receivernumber",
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
                                  "ที่อยู่ผู้ส่ง: $senderAddress",
                                  style: const TextStyle(fontSize: 14),
                                ),
                                Text(
                                  "ที่อยู่ผู้รับ: $receiverAddress",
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
            ),

            // ฟอร์มสินค้า
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ...items.asMap().entries.map((entry) {
                    int index = entry.key;
                    DeliveryItem item = entry.value;
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            Text(
                              "สินค้า $index",
                              style: const TextStyle(fontSize: 16),
                            ),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.center, // อยู่กลาง Row
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 12,
                                ), // เว้นช่องว่างระหว่างข้อความกับรูป
                                GestureDetector(
                                  onTap: () => pickImage(index),
                                  child: Container(
                                    width: 300,
                                    height: 200,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.grey.shade300,
                                      ),
                                      color: Colors.grey.shade100,
                                    ),
                                    clipBehavior: Clip.hardEdge,
                                    child: item.image != null
                                        ? Image.file(
                                            File(item.image!.path),
                                            fit: BoxFit.cover,
                                          )
                                        : const Center(
                                            child: Icon(
                                              Icons.image,
                                              size: 40,
                                              color: Colors.grey,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            TextField(
                              controller: item.descController,
                              decoration: InputDecoration(
                                labelText: "คำอธิบายสินค้า",
                                filled: true,
                                fillColor: const Color.fromARGB(
                                  255,
                                  210,
                                  210,
                                  210,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 16,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    12,
                                  ), // มุมมน
                                  borderSide: BorderSide.none, // ขอบโปร่งใส
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: item.quantityController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: "จำนวน (Quantity)",
                                filled: true,
                                fillColor: const Color.fromARGB(
                                  255,
                                  210,
                                  210,
                                  210,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 16,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: item.weightController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: "น้ำหนัก (kg)",
                                filled: true,
                                fillColor: const Color.fromARGB(
                                  255,
                                  210,
                                  210,
                                  210,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 16,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),
                            // ปุ่มลบ (ถ้ามีมากกว่า 1)
                            if (items.length > 1)
                              IconButton(
                                onPressed: () => removeItem(index),
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                  size: 28,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: addItem,
                    child: const Text("เพิ่มสินค้า"),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : createDelivery,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepOrange,
                      ),
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("สร้างออเดอร์"),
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
