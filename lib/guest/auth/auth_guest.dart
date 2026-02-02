import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:raffleup/guest/auth/guest_register.dart';
import 'package:raffleup/guest/auth/guest_login.dart';
import 'package:raffleup/homepage.dart';

class AuthService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // ✅ PURE AUTH: Only check username & password
  Future<bool> loginWithUsernamePassword(String username, String password) async {
    try {
      final querySnapshot = await _firestore
          .collection('guestaccount')
          .where('username', isEqualTo: username)
          .where('password', isEqualTo: password)
          .where('isActive', isEqualTo: true) // Check if account is active
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }
  
  // ✅ Check if username already exists
  Future<bool> checkUsernameExists(String username) async {
    try {
      final querySnapshot = await _firestore
          .collection('guestaccount')
          .where('username', isEqualTo: username)
          .get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Check username error: $e');
      return false;
    }
  }
}