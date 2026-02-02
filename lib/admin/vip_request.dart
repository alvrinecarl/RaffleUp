import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class VIPRequest {
  final String id;
  final String userId;
  final String fullName;
  final String username;
  final String phone;
  final String reason;
  final DateTime requestedAt;
  final String status; // 'pending', 'approved', 'denied'

  VIPRequest({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.username,
    required this.phone,
    required this.reason,
    required this.requestedAt,
    required this.status,
  });

  factory VIPRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final vipRequest = data['vipRequest'] as Map<String, dynamic>? ?? {};
    
    return VIPRequest(
      id: doc.id,
      userId: doc.id,
      fullName: data['name'],
      username: data['username'] ?? 'Unknown',
      phone: data['phone'] ?? 'No phone',
      reason: vipRequest['reason'] ?? 'No reason provided',
      requestedAt: (vipRequest['requestedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: vipRequest['status'] ?? 'pending',
    );
  }
}

class VIPRequestScreen extends StatefulWidget {
  const VIPRequestScreen({super.key});

  @override
  State<VIPRequestScreen> createState() => _VIPRequestScreenState();
}

class _VIPRequestScreenState extends State<VIPRequestScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<VIPRequest> _requests = [];
  List<VIPRequest> _filteredRequests = [];
  String _filterStatus = 'pending';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadVIPRequests();
  }

  void _loadVIPRequests() async {
    try {
      final querySnapshot = await _firestore
          .collection('vipaccount')
          .where('vipRequest.status', isEqualTo: 'pending')
          .get();

      setState(() {
        _requests = querySnapshot.docs
            .map((doc) => VIPRequest.fromFirestore(doc))
            .toList();
        _filteredRequests = _requests;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading VIP requests: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _filterRequests(String status) {
    setState(() {
      _filterStatus = status;
      if (status == 'all') {
        _filteredRequests = _requests;
      } else {
        _filteredRequests = _requests.where((request) => request.status == status).toList();
      }
    });
  }

  void _approveRequest(VIPRequest request) async {
    try {
      // Update user role to VIP and request status
      await _firestore.collection('vipaccount').doc(request.userId).update({
        'role': 'vip',
        'vipRequest.status': 'approved',
        'vipRequest.reviewedAt': FieldValue.serverTimestamp(),
        'vipRequest.reviewedBy': 'Admin', // You can replace with actual admin name
      });

      // Remove from current list
      setState(() {
        _requests.removeWhere((req) => req.id == request.id);
        _filteredRequests = _filteredRequests.where((req) => req.id != request.id).toList();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('VIP access approved for ${request.fullName}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error approving request: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _denyRequest(VIPRequest request) async {
    try {
      // Update request status to denied
      await _firestore.collection('vipaccount').doc(request.userId).update({
        'vipRequest.status': 'denied',
        'vipRequest.reviewedAt': FieldValue.serverTimestamp(),
        'vipRequest.reviewedBy': 'Admin', // You can replace with actual admin name
      });

      // Remove from current list
      setState(() {
        _requests.removeWhere((req) => req.id == request.id);
        _filteredRequests = _filteredRequests.where((req) => req.id != request.id).toList();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('VIP request denied for ${request.fullName}'),
          backgroundColor: Colors.orange,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error denying request: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showRequestDetails(VIPRequest request) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('VIP Request Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Name', request.fullName),
              _buildDetailRow('Username', request.username),
              _buildDetailRow('Phone', request.phone),
              _buildDetailRow('Requested', _formatDate(request.requestedAt)),
              _buildDetailRow('Status', request.status.toUpperCase()),
              const SizedBox(height: 16),
              const Text(
                'Reason for VIP Access:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(request.reason),
              ),
            ],
          ),
        ),
        actions: [
          if (request.status == 'pending') ...[
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _denyRequest(request);
              },
              child: const Text('Deny', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _approveRequest(request);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Approve'),
            ),
          ] else
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VIP Requests'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: _filterRequests,
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Requests')),
              const PopupMenuItem(value: 'pending', child: Text('Pending')),
              const PopupMenuItem(value: 'approved', child: Text('Approved')),
              const PopupMenuItem(value: 'denied', child: Text('Denied')),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _filteredRequests.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No VIP Requests',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      Text(
                        'All requests have been processed',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Filter Chip
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const Text('Filter: ', style: TextStyle(fontWeight: FontWeight.bold)),
                          Chip(
                            label: Text(_filterStatus.toUpperCase()),
                            backgroundColor: _getStatusColor(_filterStatus),
                          ),
                          const Spacer(),
                          Text('${_filteredRequests.length} requests'),
                        ],
                      ),
                    ),
                    // Requests List
                    Expanded(
                      child: ListView.builder(
                        itemCount: _filteredRequests.length,
                        itemBuilder: (context, index) {
                          final request = _filteredRequests[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.purple,
                                child: Text(
                                  request.fullName[0].toUpperCase(),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(request.fullName),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('@${request.username}'),
                                  Text(request.phone),
                                  const SizedBox(height: 4),
                                  Text(
                                    request.reason.length > 50
                                        ? '${request.reason.substring(0, 50)}...'
                                        : request.reason,
                                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                                  ),
                                ],
                              ),
                              trailing: Chip(
                                label: Text(request.status.toUpperCase()),
                                backgroundColor: _getStatusColor(request.status),
                              ),
                              onTap: () => _showRequestDetails(request),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange.withOpacity(0.2);
      case 'approved':
        return Colors.green.withOpacity(0.2);
      case 'denied':
        return Colors.red.withOpacity(0.2);
      default:
        return Colors.grey.withOpacity(0.2);
    }
  }
}