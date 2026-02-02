// auth_wrapper.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:raffleup/homepage.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Loading...', style: TextStyle(fontSize: 16)),
                ],
              ),
            ),
          );
        }

        final user = snapshot.data;
        
        if (user == null) {
          return const WelcomeScreen();
        }

        // User is logged in, fetch their data
        return FutureBuilder<Map<String, dynamic>>(
          future: _getUserData(user.uid),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Loading your profile...', style: TextStyle(fontSize: 16)),
                    ],
                  ),
                ),
              );
            }

            if (userSnapshot.hasError || !userSnapshot.hasData) {
              // If we can't get user data, show error and log them out
              _auth.signOut();
              return const WelcomeScreen();
            }

            // Success case - return HomePage with user data
            return HomePage(currentUser: userSnapshot.data!);
          },
        );
      },
    );
  }

  Future<Map<String, dynamic>> _getUserData(String uid) async {
    // Check guestaccount first
    var doc = await _firestore.collection('guestaccount').doc(uid).get();
    if (doc.exists) {
      print('✅ User found in guestaccount');
      return doc.data()!;
    }

    // Check vipaccount
    doc = await _firestore.collection('vipaccount').doc(uid).get();
    if (doc.exists) {
      print('✅ User found in vipaccount');
      return doc.data()!;
    }

    // Check users collection as fallback
    doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      print('✅ User found in users collection');
      return doc.data()!;
    }

    print('❌ User not found in any collection');
    throw Exception('User data not found in any collection');
  }
}