// import 'package:flutter/material.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';

// class RiderDetailPage extends StatefulWidget {
//   const RiderDetailPage({Key? key}) : super(key: key);

//   @override
//   State<RiderDetailPage> createState() => _RiderDetailPageState();
// }

// class _RiderDetailPageState extends State<RiderDetailPage> {
//   GoogleMapController? mapController;

//   final LatLng _center = const LatLng(
//     13.7563,
//     100.5018, // พิกัดกรุงเทพฯ
//   );

//   int _selectedIndex = 0;

//   void _onMapCreated(GoogleMapController controller) {
//     mapController = controller;
//   }

//   void _onNavTapped(int index) {
//     setState(() {
//       _selectedIndex = index;
//     });
//     // สามารถเพิ่ม Navigator.push ไปหน้าอื่นได้ เช่น:
//     // if (index == 0) Navigator.push(...);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         title: const Text('ข้อมูลไรเดอร์'),
//         backgroundColor: Colors.orange,
//         centerTitle: true,
//       ),
//       body: Column(
//         children: [
//           // แผนที่ Google Map
//           SizedBox(
//             height: 250,
//             child: GoogleMap(
//               onMapCreated: _onMapCreated,
//               initialCameraPosition: CameraPosition(
//                 target: _center,
//                 zoom: 15.0,
//               ),
//               myLocationEnabled: true,
//               myLocationButtonEnabled: true,
//             ),
//           ),

//           const SizedBox(height: 20),

//           const CircleAvatar(
//             radius: 45,
//             backgroundColor: Colors.white,
//             backgroundImage: AssetImage('assets/images/rider_icon.png'),
//           ),

//           const SizedBox(height: 20),

//           // ข้อมูลรายละเอียด
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20.0),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: const [
//                 Text('ชื่อไรเดอร์ : นายxxxxx  xxxxx', style: TextStyle(fontSize: 16)),
//                 SizedBox(height: 5),
//                 Text('เบอร์ : 08xxxxxxxx', style: TextStyle(fontSize: 16)),
//                 SizedBox(height: 5),
//                 Text('สถานะออเดอร์ : กำลังถูกจัดส่ง', style: TextStyle(fontSize: 16)),
//                 SizedBox(height: 5),
//                 Text('ชื่อลูกค้า : สมชาย', style: TextStyle(fontSize: 16)),
//                 SizedBox(height: 5),
//                 Text('ชื่อผู้สั่ง : สมหญิง', style: TextStyle(fontSize: 16)),
//               ],
//             ),
//           ),
//         ],
//       ),

//       // Bottom Navigation Bar
//       bottomNavigationBar: BottomNavigationBar(
//         currentIndex: _selectedIndex,
//         onTap: _onNavTapped,
//         selectedItemColor: Colors.orange,
//         items: const [
//           BottomNavigationBarItem(
//             icon: Icon(Icons.shopping_bag),
//             label: 'สั่งสินค้า',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.delivery_dining),
//             label: 'รับสินค้า',
//           ),
//           BottomNavigationBarItem(
//             icon: Icon(Icons.person),
//             label: 'ข้อมูลส่วนตัว',
//           ),
//         ],
//       ),
//     );
//   }
// }
