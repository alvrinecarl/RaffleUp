import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Simple login that just checks credentials
  Future<bool> loginWithUsernamePassword(String username, String password) async {
    try {
      final querySnapshot = await _firestore
          .collection('adminaccount')
          .where('username', isEqualTo: username)
          .where('password', isEqualTo: password)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }
}