import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'main_wrapper.dart'; 
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'register_page.dart';
import 'forgot_passwordpage.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  
  bool _isLoading = false;
  bool _isPasswordVisible = false;

  Future<void> loginUser() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

     try {
      UserCredential userCredential = await FirebaseAuth.instance
        .signInWithEmailAndPassword( 
      email: _emailController.text.trim(), 
      password: _passwordController.text.trim(), 
      );

    DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userCredential.user!.uid)
        .get();

    if (doc.exists) {
      final userData = doc.data() as Map<String, dynamic>;
      final String displayUsername = userData['username'] ?? "User";

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
         SnackBar(
          content: Text("Login Successful ! Welcome back, $displayUsername"),
          backgroundColor: Colors.green,  
          duration: Durations.medium4),
      );

      await Future.delayed(const Duration(seconds: 2));
      
      if (!mounted) return;
       Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainWrapper()),
      );

    } else {
      if (!mounted) return; 
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("User not found"),
          backgroundColor: Colors.red, 
          duration: Durations.long4),
      );
    }
  } on FirebaseAuthException catch (e) {
    String errorMessage = "An error occurred. Please try again.";

    switch (e.code) {
    case 'invalid-credential': 
      errorMessage = "Invalid email or password. Please try again.";
      break;
    case 'user-not-found':
      errorMessage = "No account found with this email. Please register first.";
      break;
    case 'wrong-password':
      errorMessage = "Incorrect password. Please try again.";
      break;
    case 'invalid-email':
      errorMessage = "The email address is not valid.";
      break;
    case 'network-request-failed':
        errorMessage = "Network error. Please check your internet connection.";
        break;
    default:
      errorMessage = e.message ?? "Authentication failed. Please try again.";
  }
    ScaffoldMessenger.of(context).showSnackBar( 
      SnackBar(
        content: Text(errorMessage), 
        backgroundColor: Colors.red, 
        duration: Durations.long2), 
    ); 
  } catch (e) {
    if (!mounted) return; 
    ScaffoldMessenger.of(context).showSnackBar( 
      SnackBar (
      content: Text("Error: ${e.toString()}"), 
      backgroundColor: Colors.red, 
      ), 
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
        backgroundColor:const Color.fromARGB(255, 73, 41, 29),
        elevation: 0,
        title: Text("Login",
          style: GoogleFonts.raleway(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 30,
        ),
      ),
    ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(25.0),
          child: Form(
            key: _formKey, 
            child: Column(
              children: [
                const SizedBox(height: 80),
                Image.asset (
                  'assets/images/maobulous_Icon.png', 
                  height:170, 
                  fit: BoxFit.contain, 
                ), 

                Text(
                  "Māobulous",
                  style: GoogleFonts.raleway(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: const Color.fromARGB(255, 73, 41, 29),
                  ),
                ),
                const SizedBox(height: 50),

                TextFormField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: "Email Address",
                    prefixIcon: const Icon(Icons.mail_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  validator: (value) => value!.isEmpty ? "Enter your email address" : null,
                ),
                const SizedBox(height: 20),

                TextFormField(
                  controller: _passwordController,
                  obscureText: !_isPasswordVisible,
                  decoration: InputDecoration(
                    labelText: "Password",
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                  icon: Icon(
                    _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordVisible = !_isPasswordVisible;
                    });
                  },
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
              validator: (value) => value!.isEmpty ? "Enter your password" : null,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
              onPressed: () {
              Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ForgotPasswordPage()),
            );
          },
          child: Text(
          "Forgot Password?",
          style: GoogleFonts.raleway(
          color: const Color.fromARGB(255, 73, 41, 29),
          fontWeight: FontWeight.bold,
          fontSize: 14,
      ),
    ),
  ),
),
          const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading  ? null : loginUser,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 73, 41, 29), 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      disabledBackgroundColor: const Color(0xFF3B0909).withValues(alpha: 0.6),
                    ),
                    child: _isLoading 
                      ? const SizedBox(
                          height: 20, 
                          width: 20, 
                          child: CircularProgressIndicator(
                          color: Colors.white, 
                          strokeWidth: 2,
                          ), 
                        )
                      : Text("LOGIN",
                      style: GoogleFonts.raleway (color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                
                const SizedBox(height: 20),
                Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("New here ? "),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const RegisterPage()),
                    );
                  },
                  child: Text(
                  "Register here",
                  style: GoogleFonts.raleway(fontWeight: FontWeight.bold, color: const Color.fromARGB(255, 73, 41, 29)),
                  )    
                      ),
                    ],
                  ),
                ),
              ], // Penutup Column
            ),
          ),
        ),
      ),
    );
  }
}