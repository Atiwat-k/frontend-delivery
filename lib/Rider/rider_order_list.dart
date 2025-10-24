import 'package:flutter/material.dart';

class RiderOrderListPage extends StatefulWidget {
  const RiderOrderListPage({Key? key}) : super(key: key);

  @override
  State<RiderOrderListPage> createState() => _RiderOrderListPageState();
}

class _RiderOrderListPageState extends State<RiderOrderListPage> {
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, String>> _orders = [
    {"order": "อินแดง", "status": "รอไรเดอร์รับสินค้า"},
    {"order": "ปาหนัน", "status": "รอไรเดอร์รับสินค้า"},
    {"order": "นายพล", "status": "รอไรเดอร์รับสินค้า"},
    {"order": "โปรแกรม", "status": "รอไรเดอร์รับสินค้า"},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.orange,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text("ไรเดอร์", style: TextStyle(fontWeight: FontWeight.bold)),
            Text("ยศ", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        centerTitle: true,
      ),

      body: Column(
        children: [
          // ช่องค้นหา
          Container(
            color: Colors.orange,
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "ค้นหานามสกริโทรศัพท์",
                prefixIcon: const Icon(Icons.search, color: Colors.orange),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
              onChanged: (value) {
                setState(() {}); // รีเฟรชตอนพิมพ์ค้นหา
              },
            ),
          ),

          // หัวตาราง
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text("ออเดอร์", style: TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  "สถานะออเดอร์",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          // รายการออเดอร์
          Expanded(
            child: ListView.builder(
              itemCount: _orders.length,
              itemBuilder: (context, index) {
                final order = _orders[index];
                if (_searchController.text.isNotEmpty &&
                    !order["order"]!.toLowerCase().contains(
                      _searchController.text.toLowerCase(),
                    )) {
                  return const SizedBox();
                }
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 5,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ListTile(
                      title: Text(
                        order["order"]!,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(order["status"]!),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                        ),
                        onPressed: () {
                          // TODO: ฟังก์ชันเมื่อกด "รับงาน"
                        },
                        child: const Text(
                          "รับงาน",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),

      // เมนูด้านล่าง
      bottomNavigationBar: BottomNavigationBar(
        selectedItemColor: Colors.orange,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: 'สั่งออเดอร์',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'ข้อมูลส่วนตัว',
          ),
        ],
      ),
    );
  }
}
