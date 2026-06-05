import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class ServiceCatalogPage extends StatefulWidget {
  final String? categoryID;
  const ServiceCatalogPage({super.key, this.categoryID});

  @override
  State<ServiceCatalogPage> createState() => _ServiceCatalogPageState();
}

class _ServiceCatalogPageState extends State<ServiceCatalogPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = "";
  String _selectedCategoryID = "All";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      appBar: AppBar(
        title: Text("Maoubulous Services",
          style: GoogleFonts.raleway(fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 255, 255, 255))),
        backgroundColor: const Color.fromARGB(255, 73, 41, 29),
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: TextField(
            controller: _searchController,
              onChanged: (value) => setState(() => _searchText = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search services...",
                hintStyle: GoogleFonts.raleway(fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Color.fromARGB(255, 107, 70, 57)),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(
                    color:  Color.fromARGB(255, 73, 41, 29),
                    width: 1.0,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 20, top: 10, bottom: 5),
            child: Text("Categories",
              style: GoogleFonts.raleway(fontWeight: FontWeight.bold, fontSize: 16)),
          ),

          SizedBox(
            height: 60,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('categories').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox();
                var categoryDocs = snapshot.data!.docs;
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  itemCount: categoryDocs.length + 1,
                  itemBuilder: (context, index) {
                    String label;
                    String id;

                    if (index == 0) {
                      label = "All";
                      id = "All";
                    } else {
                      var doc = categoryDocs[index - 1];
                      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
                      // FIX "UNKNOWN": Check field 'name' atau 'categoryName'
                      label = data['name'] ?? data['categoryName'] ?? "Unnamed";
                      id = doc.id;
                    }
                    bool isSelected = _selectedCategoryID == id;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: isSelected,
                        onSelected: (val) => setState(() => _selectedCategoryID = id),
                        selectedColor: const Color.fromARGB(255, 84, 40, 24),
                        labelStyle: GoogleFonts.raleway(
                          color: isSelected ? Colors.white : Colors.black,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
                        ),
                        backgroundColor: Colors.grey[50],
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('services').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("No services available."));
                }
                var filteredDocs = snapshot.data!.docs.where((doc) {
                  Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
                  String sName = (data['name'] ?? data['serviceName'] ?? "").toString().toLowerCase();
                  String sCatID = (data['categoryID'] ?? "").toString();
                  bool matchesSearch = sName.contains(_searchText);
                  bool matchesCategory = (_selectedCategoryID == "All" || sCatID == _selectedCategoryID);
                  return matchesSearch && matchesCategory;
                }).toList();
                if (filteredDocs.isEmpty) {
                  return const Center(child: Text("No services found."));
                }
                return ListView.builder(
                  itemCount: filteredDocs.length,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  itemBuilder: (context, index) => _buildServiceCard(filteredDocs[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(DocumentSnapshot doc) {
  Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
  String name = data['name'] ?? data['serviceName'] ?? "Unnamed Service";
  String price = data['price']?.toString() ?? "0.00";
  String description = data['description'] ?? "No description available for this service.";

  return Container(
    margin: const EdgeInsets.only(bottom: 15),
    decoration: BoxDecoration(
      color: const Color.fromARGB(255, 107, 70, 57),
      borderRadius: BorderRadius.circular(20),
    ),
    child: ListTile(
      contentPadding: const EdgeInsets.all(12),
      leading: Container(
        width: 60, height: 60,
        decoration: BoxDecoration(color: const Color(0xFFFFF0F5), borderRadius: BorderRadius.circular(15)),
        child: const Icon(Icons.pets, color: Color.fromARGB(255, 184, 133, 118)),
      ),
      title: Text(name, style: GoogleFonts.raleway(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
      subtitle: Text("RM $price", style: const TextStyle(color: Color.fromARGB(255, 255, 236, 198), fontWeight: FontWeight.bold)),
      trailing: const Icon(Icons.info_outline, color: Colors.white70),    
      onTap: () {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent, 
    isScrollControlled: true,
    builder: (context) => Container(
      padding: const EdgeInsets.all(25),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bar kecil kat atas modal
          Center(
            child: Container(
              width: 50, height: 5,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F5),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.pets, color: Color(0xFF6B4639), size: 30),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: GoogleFonts.raleway(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF3D0808))),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 40),

          Text("PRICE", style: GoogleFonts.raleway(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey)),
          const SizedBox(height: 5),
          Text("RM $price", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color.fromARGB(255, 106, 85, 42))),

          const SizedBox(height: 25),

          Text("DESCRIPTION", style: GoogleFonts.raleway(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2, color: Colors.grey)),
          const SizedBox(height: 8),
          Text(
            description,
            style: GoogleFonts.raleway(fontSize: 15, color: Colors.black87, height: 1.5),
          ),

          const SizedBox(height: 40),

          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B4639),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 0,
              ),
              child: const Text("Got it, Thanks!", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 10), // Padding bawah
        ],
      ),
    ),
  );
},
  ));
}
}