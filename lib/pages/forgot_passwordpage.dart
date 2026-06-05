import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
// Untuk utf8.encode// Untuk sha256
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final  _emailController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  
  @override
  void dispose() {
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose(); 
    super.dispose();
  }

  Future passwordReset() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(
          email: _emailController.text.trim(), 
        );

          if (!mounted ) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar (content: Text("Check your email! We sent a password reset link."),
            backgroundColor: Colors.green,
          ),
        );

        await Future.delayed(const Duration(seconds: 3));
        if (!mounted) return;
        Navigator.pop(context);

      } on FirebaseAuthException catch (e) {
        String errorMsg = "Something went wrong. Try again.";
        if (e.code == 'user-not-found') {
          errorMsg = "This email is not registered in maobulous.";
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg), backgroundColor: Colors.red),
        );
      } finally {
        if (mounted) setState(() => _isLoading = false);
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
        title: Text(
          "Change Password",
          style: GoogleFonts.raleway(fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25.0),
          child: Form(
            key: _formKey, // Wajib letak Form Key di sini
            child: Column(
              children: [
                const SizedBox(height: 20),
                Image.asset('assets/images/password.png', height: 150),
                const SizedBox(height: 10),
                Text(
                  'Don\'t worry! Enter your email and we will send you a password reset link.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.raleway(fontSize: 15),
                ),
                const SizedBox(height: 30),

                // FIELD 1: EMAIL
                TextFormField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: "Email Address",
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  validator: (val) => val!.isEmpty ? "Enter your email" : null,
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : passwordReset,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 73, 41, 29),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(
                            "Change Password",
                            style: GoogleFonts.raleway(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}