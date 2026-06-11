import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:convert'; 
import 'package:flutter/foundation.dart';
import 'package:maobulous/models/user_model.dart'; 
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_page.dart';
import 'package:firebase_messaging/firebase_messaging.dart';


class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  // ignore: unused_field
  File? _image;
  Uint8List? _webImage;
  final ImagePicker _picker = ImagePicker();

  String hashPassword(String password) {
    var bytes = utf8.encode(password); 
    var digest = sha256.convert(bytes); 
    return digest.toString();
  }

  Future<void> getImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50,
    );

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _webImage = bytes;
        _image = File(pickedFile.path);
      });
    }
  }

Future<void> registerUser(UserModel user, String originalPassword) async {
    try {
      // 1. Create user dekat Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: user.email,
        password: originalPassword,
      );

      await userCredential.user!.updateDisplayName(user.username);
      await userCredential.user!.reload();

      // 2. Ambil FCM Token secara asynchronous masa user register
      String? fcmToken;
      try {
        if (kIsWeb) {
          final settings = await FirebaseMessaging.instance.getNotificationSettings();
          if (settings.authorizationStatus == AuthorizationStatus.denied) {
            fcmToken = '';
          }
        }
        if (fcmToken == null) {
          fcmToken = await FirebaseMessaging.instance.getToken();
        }
      } catch (e) {
        debugPrint("FCM token skipped during register: $e");
      }

      // 3. Tukar UserModel ke Map dan selitkan fcmToken sekali
      Map<String, dynamic> userData = user.toFirestore();
      userData['fcmToken'] = fcmToken ?? '';
      userData['fcmTokenUpdatedAt'] = FieldValue.serverTimestamp();

      // 4. Hantar data lengkap ke Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid) 
          .set(userData);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Registration Successful! Redirecting to login page..."),
            backgroundColor: Colors.green,
            duration: Durations.medium4),
      );

      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );

    } on FirebaseAuthException catch (e) {
      String errorMsg = e.message ?? "Registration failed";
      if (e.code == 'weak-password') {
        errorMsg = "The password provided is too weak.";
      } else if (e.code == 'email-already-in-use') {
        errorMsg = "The account already exists for that email.";
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 73, 41, 29),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Register",
          style: GoogleFonts.raleway(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 30),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 25),
        child: Column(
          children : [
            const SizedBox(height: 40),
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: const Color.fromARGB(255, 255, 237, 237),
                    backgroundImage: _webImage != null ? MemoryImage(_webImage!) : null,
                    child : _webImage == null ? Icon(Icons.person, size: 60, color: const Color.fromARGB(255, 73, 41, 29)) : null,
                  ),
                  Positioned(
                    bottom: 0, right: 0,
                    child: GestureDetector(
                      onTap: getImage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: const Color.fromARGB(255, 73, 41, 29), shape: BoxShape.circle),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),
            _buildTextField("Username", Icons.person_outline, _nameController),
            const SizedBox(height: 20),
            _buildTextField("Email Address", Icons.email_outlined, _emailController),
            const SizedBox(height: 20),
            _buildTextField("Phone Number", Icons.call, _phoneController),
            const SizedBox(height: 20),
            _buildTextField("Password", Icons.lock_outline, _passwordController, isPassword: true),
            const SizedBox(height: 40),
            
            // --- REGISTER BUTTON ---
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : () async {
                  if (_nameController.text.isEmpty || 
                      _emailController.text.isEmpty ||
                      _phoneController.text.isEmpty ||
                      _passwordController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Please fill in all fields"),  backgroundColor: Colors.red),
                    );
                    return;
                  } 

                  setState(() => _isLoading = true);

                  try {
                    String base64Image = "";
                    if (_webImage != null) {
                      base64Image = base64Encode(_webImage!); 
                   }

                  String rawPassword = _passwordController.text;
                  String hashedPassword = hashPassword(_passwordController.text);

                    UserModel newUser = UserModel(
                      username: _nameController.text.trim(),
                      email: _emailController.text.trim(),
                      phoneNum: _phoneController.text.trim(),
                      password: hashedPassword,
                      profileImg: base64Image,
                    );
                  
                    await registerUser(newUser, rawPassword);
                  } finally {
                  if (mounted) setState(() => _isLoading = false);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 73, 41, 29),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                child: _isLoading 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text("Create Account", style: GoogleFonts.raleway(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
            const SizedBox(height: 20),
           
            Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Already have an account? "),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Text(
                      "Login here",
                      style: GoogleFonts.raleway(fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 73, 41, 29)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, IconData icon, TextEditingController controller, {bool isPassword = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.raleway(fontWeight: FontWeight.w600, color: Colors.black)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword && !_isPasswordVisible,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color.fromARGB(255, 73, 41, 29)),
           suffixIcon: isPassword 
              ? IconButton(
                  icon: Icon(
                    _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordVisible =
                       !_isPasswordVisible;
                    });
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.grey[100],
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          hintText: "Enter your $label",
          ),
        ),
      ],
    );
  }
}