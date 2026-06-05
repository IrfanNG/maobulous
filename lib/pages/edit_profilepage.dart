import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert'; 
import 'dart:typed_data'; 
import 'package:flutter/foundation.dart' show kIsWeb;
import 'forgot_passwordpage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class EditProfilePage extends StatefulWidget{
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  File? _imageFile;
  Uint8List? _webImage;
  bool _isLoading = false;
  String? _currentFirestoreImageUrl;
  final User? user = FirebaseAuth.instance.currentUser;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController(text: "********");
 
  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    if (user != null) {
      try {
        DocumentSnapshot userData = await FirebaseFirestore.instance
            .collection('users')                                                                           
            .doc(user!.uid)
            .get();

        if (userData.exists) {
          setState(() {
            _nameController.text = userData['username'] ?? "";
            _phoneController.text = userData['phoneNum'] ?? "";
            _emailController.text = userData['email'] ?? "";
            _currentFirestoreImageUrl = userData['profile_img'];
          });
        } else {
        }
      } catch (e) {
        return;
      }
    }
  }

  Future<void> _saveProfile() async {
    setState(() { _isLoading = true; });

    try {
    if (user != null) {
      String? base64Image;

      // Logic Upload Gambar
      if (_imageFile != null || _webImage != null) {
        Uint8List? compressedBytes;
        if (kIsWeb && _webImage != null) {
          compressedBytes = _webImage;
        } else if (_imageFile != null) {
          compressedBytes = await FlutterImageCompress.compressWithFile(
            _imageFile!.absolute.path,
            minWidth: 800,
            minHeight: 800,
            quality: 80, 
          );
        }

        if (compressedBytes != null) {
          base64Image = base64Encode(compressedBytes);
        }
      }

      Map<String, dynamic> updateData = {
        'username': _nameController.text.trim(),
        'phoneNum': _phoneController.text.trim(),
      };

      if (base64Image != null) {
        updateData['profile_img'] = base64Image;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .update(updateData);

      await _fetchUserData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile updated succesfully!"), backgroundColor: Colors.green, duration: Durations.medium4,),
        );
      }
    }
  } catch (e) {

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Try again with another image."), backgroundColor: Colors.red),
      );
    }
  } finally {
    if (mounted) setState(() { _isLoading = false; });
  }
}
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      if (kIsWeb) {
        var f = await image.readAsBytes();
        setState(() {
          _webImage = f;
        });
      } else {
        setState(() {
          _imageFile = File(image.path); });
      }
    }
  }

  Widget _buildProfilePicture() {
    const String defaultProfileAsset = 'assets/images/default_user.jpg';

  Widget currentImage() {
    if (!kIsWeb && _imageFile != null) {
      return Image.file(_imageFile!, width: 100, height: 100, fit: BoxFit.cover);
    }

     if (!kIsWeb && _webImage != null) {
      return Image.memory(_webImage!, width: 100, height: 100, fit: BoxFit.cover);
    }

     if (_currentFirestoreImageUrl !=null && _currentFirestoreImageUrl!.isNotEmpty) {
    try {
      if (!_currentFirestoreImageUrl!.startsWith('http')) {
        return Image.memory(
          base64Decode(_currentFirestoreImageUrl!),
          width: 100, height: 100, fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Image.asset(defaultProfileAsset, fit: BoxFit.cover),
        );
      } else {
        return Image.network(_currentFirestoreImageUrl!, width: 100, height: 100, fit: BoxFit.cover);
      }
    } catch (e) {
      return Image.asset(defaultProfileAsset, fit: BoxFit.cover);
    }
  }
  return Image.asset(defaultProfileAsset, width: 100, height: 100, fit: BoxFit.cover);
}

    return Column(
      children: [
        Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: ClipOval(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color.fromARGB(255, 73, 41, 29),
                  child: ClipOval(
                    child: currentImage(),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: InkWell(
                onTap: _pickImage, 
                child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: Color(0xFF3B0909), shape: BoxShape.circle),
                  child: const Icon(Icons.edit, color: Colors.white, size: 16),
                ),
              ),
            ),
          ),
        ],
      ),
        const SizedBox(height: 10),

        TextButton.icon(
          onPressed: _pickImage,
          icon: const Icon(Icons.edit, color: Color(0xFF3B0909), size: 18),
          label: Text(
            "Edit Image",
            style: GoogleFonts.raleway(color: const Color(0xFF3B0909), fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
  Widget _buildEditItem(String title, String value, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric (horizontal: 16.0, vertical: 8.0),
      child: Container(
      decoration:  BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0), 
        border: Border.all(
          color: Colors.grey.shade300, 
          width: 1.5,
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.8 * 255),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        title: Text(
          title, 
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value, 
              style: const TextStyle(color: Colors.grey, fontSize: 14)
            ),
            const SizedBox(width: 5),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
          ],
        ),
        onTap: onTap,
      ),
    ),
  );
}

Future<void> _showEditDialog(String title, TextEditingController controller) async {
  return showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text("Edit $title", style: GoogleFonts.raleway(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: "Enter new $title",
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3B0909)),
            onPressed: () {
              setState(() {});
              Navigator.pop(context);
            },
            child: const Text("OK", style: TextStyle(color: Colors.white)),
          ),
        ],
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 73, 41, 29),
        elevation: 0,
        leading: IconButton(
          icon:  Icon(Icons.arrow_back_ios_new, color:Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Edit Profile",
          style: GoogleFonts.raleway(color:Colors.white,fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(child: _buildProfilePicture()),
            const SizedBox(height: 30),

            _buildEditItem("Username", _nameController.text, 
            onTap: () => _showEditDialog("Username", _nameController),
            ),
            const SizedBox(height: 15),

            _buildEditItem("Phone", _phoneController.text,
            onTap: () => _showEditDialog("Phone", _phoneController),
            ),
            const SizedBox(height: 15),

            _buildEditItem("Email", _emailController.text),
            const SizedBox(height: 15),

            _buildEditItem("Password", _passwordController.text),
            const SizedBox(height: 15),

            _buildEditItem( "Change Password", "******", 
            onTap: () {
             Navigator.push(context,
              MaterialPageRoute(builder: (context) => const ForgotPasswordPage()),
             );
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 10), 
            child: SizedBox(
            width: double.infinity, 
            height: 45, 
            child: ElevatedButton(
            onPressed: _isLoading ? null : _saveProfile,
            style: ElevatedButton.styleFrom(
            backgroundColor: const Color.fromARGB(255, 73, 41, 29),
            elevation: 0, 
        ),
      child: _isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
            )
          : Text(
              "Save Changes",
              style: GoogleFonts.raleway(
                color: Colors.white, 
                fontSize: 16, 
                fontWeight: FontWeight.bold
              ),
            ),
          ),
        ),
        ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}