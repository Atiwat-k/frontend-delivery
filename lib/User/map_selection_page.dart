import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

class MapSelectionPage extends StatefulWidget {
  final LatLng? initialLocation;
  const MapSelectionPage({super.key, this.initialLocation});

  @override
  State<MapSelectionPage> createState() => _MapSelectionPageState();
}

class _MapSelectionPageState extends State<MapSelectionPage> {
  late LatLng selectedLocation;
  late MapController mapController;
  String selectedAddress = "กรุณาเลือกตำแหน่งบนแผนที่";
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    mapController = MapController();
    selectedLocation =
        widget.initialLocation ??
        LatLng(16.246825669508297, 103.25199289277295);
    if (widget.initialLocation != null) {
      _getAddressFromLatLng(selectedLocation);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('เลือกตำแหน่งจากแผนที่'),
        backgroundColor: Colors.deepOrange,
      ),
      body: Column(
        children: [
          // ✅ ส่วนแสดงตำแหน่งที่เลือก
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: Colors.grey[100],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "ตำแหน่งที่เลือก:",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(selectedAddress),
                const SizedBox(height: 8),
                Text(
                  "พิกัด: ${selectedLocation.latitude.toStringAsFixed(6)}, ${selectedLocation.longitude.toStringAsFixed(6)}",
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),

          // ✅ แผนที่
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: mapController,
                  options: MapOptions(
                    initialCenter: selectedLocation,
                    initialZoom: 15.0,
                    onTap: (tapPosition, point) => _handleMapTap(point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://a.tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.flutter_delivery',
                      maxNativeZoom: 19,
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: selectedLocation,
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.location_pin,
                            color: Colors.red,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                if (isLoading)
                  Container(
                    color: Colors.black.withOpacity(0.3),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),

          // ✅ ปุ่มด้านล่าง
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // ✅ ปุ่มตำแหน่งปัจจุบัน
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      // ตรวจสอบ GPS
                      bool serviceEnabled =
                          await Geolocator.isLocationServiceEnabled();
                      if (!serviceEnabled) {
                        // เด้งไปหน้า Settings ให้ผู้ใช้เปิด GPS
                        await Geolocator.openLocationSettings();
                        return;
                      }

                      // ตรวจสอบ Permission
                      LocationPermission permission =
                          await Geolocator.checkPermission();
                      if (permission == LocationPermission.denied) {
                        permission = await Geolocator.requestPermission();
                        if (permission == LocationPermission.denied) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("ไม่ได้รับสิทธิ์เข้าถึงตำแหน่ง"),
                            ),
                          );
                          return;
                        }
                      }
                      if (permission == LocationPermission.deniedForever) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "ไม่ได้รับสิทธิ์เข้าถึงตำแหน่ง (denied forever)",
                            ),
                          ),
                        );
                        return;
                      }

                      // ถ้าอนุญาตแล้ว ดึงตำแหน่งจริง
                      _goToCurrentLocation();
                    },
                    icon: const Icon(Icons.my_location),
                    label: const Text("ใช้ตำแหน่งปัจจุบัน"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // ✅ ปุ่มยกเลิก & ยืนยัน
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          "ยกเลิก",
                          style: TextStyle(color: Colors.deepOrange),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context, {
                            'location': selectedLocation,
                            'address': selectedAddress,
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepOrange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text("ยืนยันตำแหน่ง"),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ✅ เมื่อแตะบนแผนที่
  void _handleMapTap(LatLng point) {
    setState(() {
      selectedLocation = point;
      selectedAddress = "กำลังโหลดที่อยู่...";
      isLoading = true;
    });
    _getAddressFromLatLng(point);
  }

  Future<void> _getAddressFromLatLng(LatLng point) async {
    setState(() {
      isLoading = true;
      selectedAddress = "กำลังโหลดที่อยู่...";
    });

    try {
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=${point.latitude}&lon=${point.longitude}&zoom=18&addressdetails=1',
        ),
        headers: {'User-Agent': 'FlutterDeliveryApp/1.0'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['address'] != null) {
          final addr = data['address'];

          // บ้านเลขที่ + ถนน
          String houseNumber = addr['house_number'] ?? '';
          String road = addr['road'] ?? '';

          // หมู่บ้าน/ชุมชน
          String village =
              addr['village'] ??
              addr['hamlet'] ??
              addr['suburb'] ??
              addr['town'] ??
              '';

          // ตำบล
          String subdistrict =
              addr['subdistrict'] ??
              addr['quarter'] ??
              addr['neighbourhood'] ??
              '';

          // อำเภอ
          String district = addr['district'] ?? '';

          // จังหวัด → priority state, fallback region, fallback county
          String province =
              addr['state'] ?? addr['region'] ?? addr['county'] ?? '';

          // รวมทุกส่วนเป็น address สวย ๆ
          List<String> parts = [];
          if (houseNumber.isNotEmpty) parts.add(houseNumber);
          if (road.isNotEmpty) parts.add(road);
          if (village.isNotEmpty) parts.add(village);
          if (subdistrict.isNotEmpty) parts.add(subdistrict);
          if (district.isNotEmpty) parts.add(district);
          if (province.isNotEmpty) parts.add(province);

          String address = parts.join(', ');

          setState(() {
            selectedAddress = address.isNotEmpty
                ? address
                : data['display_name'] ?? "ไม่สามารถระบุที่อยู่ได้";
            isLoading = false;
          });
          return;
        }
      }

      // fallback ถ้าไม่มีข้อมูล
      setState(() {
        selectedAddress =
            "ละติจูด: ${point.latitude}, ลองจิจูด: ${point.longitude}";
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        selectedAddress =
            "ละติจูด: ${point.latitude}, ลองจิจูด: ${point.longitude}";
        isLoading = false;
      });
    }
  }

  // ✅ ใช้ GPS จริงของเครื่อง
  Future<void> _goToCurrentLocation() async {
    setState(() {
      isLoading = true;
      selectedAddress = "กำลังค้นหาตำแหน่ง...";
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          selectedAddress = "กรุณาเปิด GPS ก่อน";
          isLoading = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          selectedAddress = "ไม่ได้รับสิทธิ์เข้าถึงตำแหน่ง";
          isLoading = false;
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      selectedLocation = LatLng(pos.latitude, pos.longitude);
      mapController.move(selectedLocation, 15.0);
      await _getAddressFromLatLng(selectedLocation);
    } catch (e) {
      setState(() {
        selectedAddress = "เกิดข้อผิดพลาด: $e";
        isLoading = false;
      });
    }
  }
}
