import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'edit_profilepage.dart';
import 'notification_historypage.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  
  final String? currentUid = FirebaseAuth.instance.currentUser?.uid;
  final TextEditingController nameController = TextEditingController();
  final TextEditingController medicalController = TextEditingController();

  Uint8List? _webCatImage;
  File? _mobileCatImage;
  String selectedGender = "Male";
  int selectedAge = 1;
  String? selectedBreed;

  final List<String> _catBreeds = [
    "Domestic Short Hair",
    "Persian",
    "British Shorthair",
    "Scottish Fold",
    "Siamese",
  ];

  void _editCat(DocumentSnapshot doc) {
  var data = doc.data() as Map<String, dynamic>;
  
  // 1. Isi controller dengan data lama
  nameController.text = data['catName'] ?? "";
  medicalController.text = data['medicalSensitivities'] ?? "";
  
  // 2. Update state variable
  setState(() {
    selectedAge = data['catAge'] ?? 1;
    selectedGender = data['gender'] ?? "Male";
    selectedBreed = data['breed'];
  });

  // 3. Paparkan dialog
  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text("Edit Cat Profile"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildImagePickerInDialog(setDialogState),
              TextField(controller: nameController, decoration: const InputDecoration(labelText: "Cat Name")),
              _buildAgePicker(setDialogState),
              _buildGenderRadio(setDialogState),
              _buildBreedDropdown(setDialogState),
              TextField(controller: medicalController, decoration: const InputDecoration(labelText: "Medical Sensitivities")),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
            onPressed: () async {
              // 4. Update ke Firestore
              await FirebaseFirestore.instance.collection('cats').doc(doc.id).update({
                "catName": nameController.text,
                "catAge": selectedAge,
                "breed": selectedBreed,
                "gender": selectedGender,
                "medicalSensitivities": medicalController.text,
                // Nota: Anda boleh tambah logik untuk update image di sini
              });
              if (mounted) Navigator.pop(context);
            },
            child: const Text("Update"),
          ),
        ],
      ),
    ),
  );
}

  /// FUNGSI PADAM PROFIL KUCING
  void _deleteCat(String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Cat Profile"),
        content: const Text("Are you sure you want to delete this cat profile? This action cannot be undone."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
    // 1. Lakukan operasi padam
    await FirebaseFirestore.instance.collection('cats').doc(docId).delete();

    // 2. Ini kod yang paling penting untuk tutup dialog:
    if (context.mounted) {
      Navigator.pop(context);
    }

    // 3. Tunjuk mesej selepas dialog tertutup (menggunakan mounted check)
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
    content: Text("Cat profile deleted successfully"),
    backgroundColor: Colors.green,
      ),
    );
    }
  },
  child: const Text("Delete"),
),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildUserHeader(),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle("My Cats", onAddTap: _showAddCatDialog),
                  const SizedBox(height: 10),
                  _buildCatStream(),
                  const SizedBox(height: 25),
                  _buildSectionTitle("Settings"),

                  _buildSimpleMenu(
                    Icons.notification_important,
                    "Notification", 
                    onPressed: () async {
                    Navigator.push(context,
                    MaterialPageRoute(builder: (context) =>  NotificationHistoryPage()),
                      );
                    },
                  ),
                  _buildSimpleMenu(
                    Icons.logout,
                    "Logout",
                    isLogout: true, 
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
 
  Widget _buildUserHeader() {
    if (currentUid == null || currentUid!.isEmpty) {
      return const SizedBox(
        height: 200, 
        child: Center(child: Text("Please login again")),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(currentUid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
        if (!snapshot.hasData || !snapshot.data!.exists) return const Text("User data not found");

        var userData = snapshot.data!.data() as Map<String, dynamic>;
        final currentUser = FirebaseAuth.instance.currentUser;
        String name = _resolveUsername(userData, currentUser);
        String email = _resolveEmail(userData, currentUser);
        String profileImg = userData['profile_img'] ?? "";

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 40),
          decoration: const BoxDecoration(
            color: Color.fromARGB(255, 73, 41, 29),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
          ),
          child: Column(
            children: [
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const EditProfilePage())),
                child: SizedBox(
                  width: 100, 
                  height: 100,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircleAvatar(
                        radius: 45,
                        backgroundColor: const Color(0xFFF9F6EE),
                        child: ClipOval(child: _renderImage(profileImg, isUser: true)),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 73, 41, 29), 
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFF9F6EE), width: 2),
                          ),
                          child: const Icon(
                            Icons.edit,
                            color: Color(0xFFF5E6CA), 
                            size: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(name, style: GoogleFonts.raleway(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              Text(email, style: GoogleFonts.raleway(color: Colors.white, fontSize: 14)),
            ],
          ),
        );
      },
    );
  }

  String _resolveUsername(Map<String, dynamic>? data, User? user) {
    final firestoreName =
        (data?['username'] ?? data?['name'] ?? data?['fullName'])?.toString().trim();

    if (firestoreName != null && firestoreName.isNotEmpty) return firestoreName;

    final authName = user?.displayName?.trim();
    if (authName != null && authName.isNotEmpty) return authName;

    final email = user?.email;
    if (email != null && email.contains('@')) return email.split('@').first;

    return "User";
  }

  String _resolveEmail(Map<String, dynamic>? data, User? user) {
    final firestoreEmail = (data?['email'] ??
            data?['userEmail'] ??
            data?['emailAddress'])
        ?.toString()
        .trim();

    if (firestoreEmail != null && firestoreEmail.isNotEmpty) {
      return firestoreEmail;
    }

    final authEmail = user?.email?.trim();
    if (authEmail != null && authEmail.isNotEmpty) {
      return authEmail;
    }

    return "No email available";
  }

  Widget _buildCatStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('cats').where('userID', isEqualTo: currentUid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("No cats added yet.")));

        return SizedBox(
          height: 380,
          child: PageView.builder(
            controller: PageController(viewportFraction: 0.85),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) => _buildCatProfileCard(snapshot.data!.docs[index]),
          ),
        );
      },
    );
  }

  Widget _buildCatProfileCard(DocumentSnapshot doc) {
  var data = doc.data() as Map<String, dynamic>;
  String docId = doc.id;
  String imgStr = data['catImage'] ?? "null";

  String rawGender = data['gender'] ?? "Unknown";
  String shortGender = rawGender.toLowerCase() == "female" ? "Female" : (rawGender.toLowerCase() == "male" ? "Male" : rawGender);

  return Container(
    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: const Color.fromARGB(255, 107, 70, 57),
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: const Color.fromARGB(255, 73, 41, 29), width: 3),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 5))],
    ),
    child: Column(
      children: [
        // 1. Stack untuk Gambar
        Stack(
          children: [
            Container(
              height: 150,
              width: double.infinity,
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
              child: ClipRRect(borderRadius: BorderRadius.circular(15), child: _renderImage(imgStr)),
            ),
            // Butang Delete di atas gambar
            Positioned(
              top: 20,
              right: 20,
              child: GestureDetector(
                onTap: () => _deleteCat(docId),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), shape: BoxShape.circle),
                  child: const Icon(Icons.delete_forever, color: Colors.redAccent, size: 20),
                ),
              ),
            ),
          ],
        ),

        // 2. Maklumat Kucing
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ROW UNTUK NAMA DAN BUTANG EDIT
              Row(
                children: [
                  Expanded(
                    child: Text(
                      data['catName'].toString().toUpperCase(),
                      style: GoogleFonts.raleway(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _editCat(doc),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      margin: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.3), shape: BoxShape.circle),
                      child: const Icon(Icons.edit, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
              const Divider(color: Colors.white),
              
              // Maklumat Breed, Gender, Age
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: _infoLabel("BREED", data['breed'] ?? "Unknown")),
                  Expanded(child: Center(child: _infoLabel("GENDER", shortGender))),
                  Expanded(child: Align(alignment: Alignment.centerRight, child: _infoLabel("AGE", "${data['catAge'] ?? data['selectedAge'] ?? 'Unknown'} Yrs"))),
                ],
              ),
              const SizedBox(height: 15),
              _medicalSection(data['medicalSensitivities']),
            ],
          ),
        ),
      ],
    ),
  );
}

  Widget _renderImage(String imgStr, {bool isUser = false}) {
    String defaultAsset = isUser ? 'assets/images/default_user.jpg' : 'assets/images/default_cat.jpg';
    
    if (imgStr == "null" || imgStr.isEmpty) return Image.asset(defaultAsset, fit: BoxFit.cover);
    if (imgStr.startsWith('http')) return Image.network(imgStr, fit: BoxFit.cover, errorBuilder: (c, e, s) => Image.asset(defaultAsset, fit: BoxFit.cover));
    
    try {
      return Image.memory(base64Decode(imgStr), fit: BoxFit.cover);
    } catch (e) {
      return Image.asset(defaultAsset, fit: BoxFit.cover);
    }
  }

  Widget _infoLabel(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: GoogleFonts.raleway(fontSize: 9, color: Colors.white, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(
          value, 
          style: const TextStyle(fontSize: 12, color: Color.fromARGB(255, 255, 208, 154), fontWeight: FontWeight.w500),
          maxLines: 1, 
          overflow: TextOverflow.ellipsis
        ),
      ],
    );
  }

  Widget _medicalSection(String? medical) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("MEDICAL SENSITIVITIES:", style: GoogleFonts.raleway(fontSize: 11, fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 255, 116, 106))),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          margin: const EdgeInsets.only(top: 5),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red.shade100)),
          child: Text((medical == null || medical.isEmpty) ? "None reported" : medical, style: GoogleFonts.raleway(fontSize: 11, fontStyle: FontStyle.italic), maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title, {VoidCallback? onAddTap}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: GoogleFonts.raleway(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF3B0909))),
        if (onAddTap != null) IconButton(onPressed: onAddTap, icon: const Icon(Icons.add_circle, color: Color(0xFF3B0909), size: 28)),
      ],
    );
  }

  Widget _buildSimpleMenu(IconData icon, String title, {bool isLogout = false, required VoidCallback onPressed}) { 
    return ListTile(
      onTap: onPressed,
      leading: Icon(icon, color: isLogout ? Colors.red : const Color(0xFF6B4639)),
      title: Text(title, style: TextStyle(color: isLogout ? Colors.red : Colors.black87)),
      trailing: const Icon(Icons.chevron_right, size: 18),
    );
  }

  void _showAddCatDialog() {
    nameController.clear();
    medicalController.clear();
    _webCatImage = null; 
    _mobileCatImage = null;
    selectedBreed = null; 
    selectedAge = 1; 
    selectedGender = "Male";

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text("Add New Cat", textAlign: TextAlign.center, style: GoogleFonts.raleway(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildImagePickerInDialog(setDialogState),
                TextField(controller: nameController, decoration: const InputDecoration(labelText: "Cat Name")),
                _buildAgePicker(setDialogState),
                _buildGenderRadio(setDialogState),
                _buildBreedDropdown(setDialogState),
                TextField(controller: medicalController, decoration: const InputDecoration(labelText: "Medical Sensitivities")),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
              onPressed: _saveCatToFirestore,
              child: const Text("Add Cat"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePickerInDialog(StateSetter setDialogState) {
    return GestureDetector(
      onTap: () async {
        final XFile? image = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 500, imageQuality: 70);
        if (image != null) {
          if (kIsWeb) {
            var f = await image.readAsBytes();
            setDialogState(() => _webCatImage = f);
          } else {
            setDialogState(() => _mobileCatImage = File(image.path));
          }
        }
      },
      child: SizedBox(
        width: 90,
        height: 90,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircleAvatar(
              radius: 45,
              backgroundColor: const Color.fromARGB(255, 73, 41, 29),
              child: CircleAvatar(
                radius: 42,
                backgroundColor: Colors.white,
                child: ClipOval(
                  child: kIsWeb 
                    ? (_webCatImage != null ? Image.memory(_webCatImage!, fit: BoxFit.cover, width: 84, height: 84) : Image.asset('assets/images/default_cat.jpg', fit: BoxFit.cover, width: 84, height: 84))
                    : (_mobileCatImage != null ? Image.file(_mobileCatImage!, fit: BoxFit.cover, width: 84, height: 84) : Image.asset('assets/images/default_cat.jpg', fit: BoxFit.cover, width: 84, height: 84)),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 73, 41, 29),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(
                  Icons.edit,
                  color: Color(0xFFF5E6CA),
                  size: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAgePicker(StateSetter setDialogState) {
    return ListTile(
      title: const Text("Age"),
      trailing: Text("$selectedAge Years"),
      onTap: () {
        showModalBottomSheet(
          context: context,
          builder: (context) => SizedBox(
            height: 250,
            child: ListWheelScrollView.useDelegate(
              itemExtent: 40,
              onSelectedItemChanged: (i) => setDialogState(() => selectedAge = i + 1),
              childDelegate: ListWheelChildBuilderDelegate(childCount: 20, builder: (c, i) => Center(child: Text("${i + 1} Years"))),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGenderRadio(StateSetter setDialogState) {
    return Row(
      children: [
        const Text("Gender: ", style: TextStyle(fontSize: 14)),
        Expanded(
          child: Row(
            children: ["Male", "Female"].map((g) => Expanded(
              // ignore: deprecated_member_use
              child: RadioListTile<String>(
                title: Text(g, style: const TextStyle(fontSize: 12)),
                value: g,
                // ignore: deprecated_member_use
                groupValue: selectedGender,
                contentPadding: EdgeInsets.zero,
                dense: true,
                // ignore: deprecated_member_use
                onChanged: (String? v) {

                  if (v != null) {
                    setDialogState(() => selectedGender = v);
                  }
                },
              ),
            )).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildBreedDropdown(StateSetter setDialogState) {
    return DropdownButtonFormField<String>(
      // ignore: deprecated_member_use
      value: selectedBreed,
      items: _catBreeds.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
      onChanged: (v) => setDialogState(() => selectedBreed = v),
      hint: const Text("Select Breed"),
    );
  }

  Future<void> _saveCatToFirestore() async {
    if (nameController.text.isNotEmpty) {
      String base64Image = "null";

      try {
        if (kIsWeb && _webCatImage != null) {
          base64Image = base64Encode(_webCatImage!);
        } else if (!kIsWeb && _mobileCatImage != null) {
          List<String> bytes = base64Encode(_mobileCatImage!.readAsBytesSync()).split('\n');
          base64Image = bytes.join('');
        }
      } catch (e) {
        debugPrint("Error encoding image: $e");
      }

      await FirebaseFirestore.instance.collection('cats').add({
        "catName": nameController.text,
        "catAge": selectedAge,
        "breed": selectedBreed ?? "Unknown",
        "gender": selectedGender,
        "catImage": base64Image, 
        "medicalSensitivities": medicalController.text,
        "userID": currentUid,
      });
      
      if (mounted) Navigator.pop(context);
    }
  }
}
