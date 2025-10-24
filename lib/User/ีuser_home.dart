import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_delivery/CreateDeliveryPage.dart';
import 'package:flutter_delivery/config_url_api/config.dart';
import 'package:flutter_delivery/home_page.dart';
import 'package:flutter_delivery/sender_details_page.dart';
import 'package:http/http.dart' as http;

// หน้า UserHomePage รับ senderId
class UserHomePage extends StatefulWidget {
  final String userId; // เปลี่ยนจาก userId เป็น senderId
  const UserHomePage({super.key, required this.userId});

  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _UserHomePageState extends State<UserHomePage> {
  int _currentIndex = 0;
  Map<String, dynamic>? userData;
  List<dynamic>? addresses;
  bool isLoadingUser = true;

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    try {
      final response = await http.get(
        Uri.parse("${Config.baseUrl}/user/${widget.userId}"),
      );
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        setState(() {
          userData = data["user"];
          addresses = data["addresses"];
          isLoadingUser = false;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["message"] ?? "Failed to load user")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoadingUser) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final List<Widget> _pages = [
      HomeUserPage(
        senderId: widget.userId,
        userData: userData,
        addresses: addresses,
      ),
      SendPage(
        senderId: widget.userId,
        userData: userData,
        addresses: addresses,
      ),
      ReceivePage(userId: widget.userId, userData: userData),
      ProfilePage(userData: userData, addresses: addresses),
    ];

    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.deepOrange,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "หน้าหลัก"),
          BottomNavigationBarItem(icon: Icon(Icons.send), label: "ส่งสินค้า"),
          BottomNavigationBarItem(
            icon: Icon(Icons.download),
            label: "รับสินค้า",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "โปรไฟล์"),
        ],
      ),
    );
  }
}

class HomeUserPage extends StatefulWidget {
  final String senderId;
  final Map<String, dynamic>? userData;
  final List<dynamic>? addresses;

  const HomeUserPage({
    super.key,
    required this.senderId,
    this.userData,
    this.addresses,
  });

  @override
  State<HomeUserPage> createState() => _HomePageState();
}

class _HomePageState extends State<HomeUserPage> {
  final TextEditingController searchController = TextEditingController();
  List<dynamic> searchResults = [];
  bool isSearching = false;

  @override
  void initState() {
    super.initState();
    fetchAllUsers(); // ดึงผู้ใช้ทั้งหมดตอนเริ่ม
  }

  // ฟังก์ชันดึงผู้ใช้ทั้งหมด
  Future<void> fetchAllUsers() async {
    setState(() => isSearching = true);
    try {
      final response = await http.get(Uri.parse("${Config.baseUrl}/users"));
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        setState(() {
          searchResults = data["users"];
        });
      } else {
        setState(() => searchResults = []);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["message"] ?? "ไม่สามารถดึงผู้ใช้ได้")),
        );
      }
    } catch (e) {
      setState(() => searchResults = []);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("เกิดข้อผิดพลาด: $e")));
    } finally {
      setState(() => isSearching = false);
    }
  }

  // ฟังก์ชันค้นหาผู้ใช้ตามเบอร์โทร
  Future<void> searchUser(String query) async {
    if (query.isEmpty) {
      fetchAllUsers(); // ถ้าไม่มี input ให้ดึง all users
      return;
    }

    setState(() => isSearching = true);

    try {
      final response = await http.get(
        Uri.parse("${Config.baseUrl}/search_user?phone=$query"),
      );
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        setState(() {
          searchResults = data["results"];
        });
      } else {
        setState(() => searchResults = []);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["message"] ?? "ค้นหาไม่พบ")),
        );
      }
    } catch (e) {
      setState(() => searchResults = []);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("เกิดข้อผิดพลาด: $e")));
    } finally {
      setState(() => isSearching = false);
    }
  }

  // ฟังก์ชันดึง address id แรกของผู้ใช้
  Future<String?> fetchFirstAddressId(String userId) async {
    try {
      final response = await http.get(
        Uri.parse("${Config.baseUrl}/user_addresses/$userId"),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 &&
          data['success'] == true &&
          data['addresses'].isNotEmpty) {
        return data['addresses'][0]['address_id'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("หน้าหลัก"),
        backgroundColor: Colors.deepOrange,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: searchController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: "ค้นหาผู้ใช้ด้วยเบอร์โทร",
                prefixIcon: const Icon(Icons.search, color: Colors.deepOrange),
                filled: true,
                fillColor: Colors.white,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Colors.deepOrange,
                    width: 2,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Colors.deepOrange,
                    width: 2,
                  ),
                ),
              ),
              onChanged: searchUser,
            ),
            const SizedBox(height: 16),
            if (isSearching) const LinearProgressIndicator(),
            Expanded(
              child: searchResults.isEmpty
                  ? const Center(child: Text("ยังไม่มีผลลัพธ์"))
                  : ListView.builder(
                      itemCount: searchResults.length,
                      itemBuilder: (context, index) {
                        final user = searchResults[index];
                        return Card(
                          child: SizedBox(
                            height: 90,
                            child: ListTile(
                              leading: CircleAvatar(
                                radius: 30,
                                backgroundImage:
                                    user['image'] != null && user['image'] != ""
                                    ? NetworkImage(user['image'])
                                    : null,
                                child:
                                    (user['image'] == null ||
                                        user['image'] == "")
                                    ? const Icon(Icons.person, size: 50)
                                    : null,
                              ),
                              title: Text(user['name'] ?? ""),
                              subtitle: Text(user['phone'] ?? ""),
                              trailing: ElevatedButton(
                                onPressed: () async {
                                  final senderAddressId =
                                      await fetchFirstAddressId(
                                        widget.senderId,
                                      );
                                  final receiverAddressId =
                                      await fetchFirstAddressId(user['id']);

                                  if (senderAddressId == null ||
                                      receiverAddressId == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          "ไม่พบที่อยู่ผู้ส่งหรือผู้รับ",
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CreateDeliveryPage(
                                        senderId: widget.senderId,
                                        receiverId: user['id'],
                                        senderAddressId: senderAddressId,
                                        receiverAddressId: receiverAddressId,
                                      ),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text("เลือก"),
                              ),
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

class SendPage extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final List<dynamic>? addresses;
  final String senderId;

  const SendPage({
    required this.senderId,
    super.key,
    this.userData,
    this.addresses,
  });

  @override
  State<SendPage> createState() => _SendPageState();
}

class _SendPageState extends State<SendPage> {
  List<dynamic> deliveries = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchDeliveries();
  }

  Future<void> fetchDeliveries() async {
    try {
      final url = Uri.parse(
        "${Config.baseUrl}/get_my_deliveries/${widget.senderId}",
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (!mounted) return;
        setState(() {
          deliveries = data['deliveries'] ?? [];
          isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() => isLoading = false);
        debugPrint("Error Status: ${response.statusCode}");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      debugPrint("Exception: $e");
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("สินค้าที่ฉันส่ง"),
        backgroundColor: Colors.deepOrange,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : deliveries.isEmpty
          ? const Center(child: Text("ยังไม่มีรายการส่งสินค้า"))
          : ListView.builder(
              itemCount: deliveries.length,
              itemBuilder: (context, index) {
                final item = deliveries[index];
                final receiver = item['receiver'] ?? {};
                final receiverName = receiver['name'] ?? 'ไม่พบชื่อ';
                final receiverPhone = receiver['phone'] ?? '-';
                final profileUrl = receiver['image'] ?? '';
                final deliveryId = item['delivery_id'] ?? '-';
                final statusInfo = getStatusData(item['current_status'] ?? 0);

                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            SenderDetailsPage(deliveryId: deliveryId),
                      ),
                    );
                  },
                  child: Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // สถานะ ขนาดเท่ากันทุกอัน อยู่หน้าสุด
                          SizedBox(
                            width: 100,
                            height: 40,
                            child: Container(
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
                                  fontSize: 12,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // รูปผู้รับ
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: Colors.grey.shade200,
                            child: profileUrl.isEmpty
                                ? const Icon(Icons.person, size: 28)
                                : ClipOval(
                                    child: Image.network(
                                      profileUrl,
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return const Icon(
                                              Icons.person,
                                              size: 28,
                                            );
                                          },
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          // ชื่อและเบอร์
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "ชื่อ: $receiverName",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text("เบอร์ผู้รับ: $receiverPhone"),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class ReceivePage extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final String userId; // user ที่เป็น receiver
  const ReceivePage({super.key, this.userData, required this.userId});

  @override
  State<ReceivePage> createState() => _ReceivePageState();
}

class _ReceivePageState extends State<ReceivePage> {
  List<dynamic> deliveries = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchReceivedDeliveries();
  }

  Future<void> fetchReceivedDeliveries() async {
    if (widget.userData == null) return;
    try {
      final url = Uri.parse(
        "${Config.baseUrl}/get_my_received/${widget.userId}",
      );
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (!mounted) return;
        setState(() {
          deliveries = data['deliveries'] ?? [];
          isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() => isLoading = false);
        debugPrint("Error Status: ${response.statusCode}");
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      debugPrint("Exception: $e");
    }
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

  Widget deliveryCard(Map<String, dynamic> delivery) {
    final sender = delivery['sender'] ?? {};
    final senderName = sender['name'] ?? 'ไม่พบชื่อ';
    final senderPhone = sender['phone'] ?? '-';
    final profileUrl = sender['image'] ?? '';
    final statusInfo = getStatusData(delivery['current_status'] ?? 0);
    final deliveryId = delivery['delivery_id'] ?? '-';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SenderDetailsPage(deliveryId: deliveryId),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Status bar
              SizedBox(
                width: 100,
                height: 40,
                child: Container(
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
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // รูปผู้ส่ง
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.grey.shade200,
                child: profileUrl.isEmpty
                    ? const Icon(Icons.person, size: 28)
                    : ClipOval(
                        child: Image.network(
                          profileUrl,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(Icons.person, size: 28);
                          },
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              // ชื่อและเบอร์
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "ชื่อ: $senderName",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text("เบอร์ผู้ส่ง: $senderPhone"),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("สินค้าที่ฉันรับ"),
        backgroundColor: Colors.deepOrange,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : deliveries.isEmpty
          ? Center(
              child: Text(
                "ยังไม่มีรายการรับสินค้า ${widget.userData?['name'] ?? ''}",
              ),
            )
          : ListView.builder(
              itemCount: deliveries.length,
              itemBuilder: (context, index) {
                return deliveryCard(deliveries[index]);
              },
            ),
    );
  }
}

// หน้า Profile
class ProfilePage extends StatelessWidget {
  final Map<String, dynamic>? userData;
  final List<dynamic>? addresses;
  const ProfilePage({super.key, this.userData, this.addresses});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("โปรไฟล์"),
        backgroundColor: Colors.deepOrange,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 50,
              backgroundImage: userData?['image'] != null
                  ? NetworkImage(userData!['image'])
                  : null,
              backgroundColor: Colors.grey[300],
              child: userData?['image'] == null
                  ? const Icon(Icons.person, size: 50, color: Colors.white)
                  : null,
            ),
            const SizedBox(height: 20),
            Text(
              "Name: ${userData?['name'] ?? ''}",
              style: const TextStyle(fontSize: 18),
            ),
            Text("Email: ${userData?['email'] ?? ''}"),
            Text("Phone: ${userData?['phone'] ?? ''}"),
            const SizedBox(height: 20),
            const Text(
              "Addresses:",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (addresses != null && addresses!.isNotEmpty)
              ...addresses!.map(
                (addr) => Card(
                  child: ListTile(
                    title: Text(addr['full_address'] ?? ''),
                    subtitle: Text(
                      "Lat: ${addr['latitude'] ?? ''}, Lng: ${addr['longitude'] ?? ''}",
                    ),
                  ),
                ),
              ),
            if (addresses == null || addresses!.isEmpty)
              const Text("No addresses found."),
            const SizedBox(height: 30),

            // ปุ่มออกจากระบบ
            ElevatedButton.icon(
              onPressed: () {
                // ออกจากระบบแล้วไปหน้า HomePage (หรือ Login)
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
}
