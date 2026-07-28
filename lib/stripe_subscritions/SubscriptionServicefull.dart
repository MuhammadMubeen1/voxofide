import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:voxofide/stripe_subscritions/PaymentPopup.dart';

class SubscriptionServicefull {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Map<String, dynamic>? paymentIntent;
  String? tum;
  String collectionPath = 'scan_records';
  String priceId = '';
  int clickCount = 0;
  String? paymentMethodId;
  bool _isLoading = false;
  late BuildContext _context;

  // Product IDs for different plans
  static const Map<String, String> productIds = {
    'monthly': 'prod_TmfvEwUdPJDAN6',
    'yearly': 'prod_Tmfw7CEzTqy2i5',
    'lifetime': 'prod_Tmfx0WRoBx0ymk',
  };

  Future<void> showSubscriptionPopup(
    BuildContext context,
    String email,
    String productId,
    String planType,
  ) async {
    _context = context;

    // Fetch the price by product ID
    Map<String, dynamic>? priceDetails = await getPriceByProductId(productId);
    if (priceDetails == null) {
      _showToast("No price found for this product.", false);
      return;
    }

    // Extract relevant information
    priceId = priceDetails['id'];
    tum = (priceDetails['unit_amount'] != null)
        ? (priceDetails['unit_amount'] / 100).toString()
        : '0';

    // Determine period text based on product ID
    String periodText = 'per month';
    if (productId == productIds['yearly']) {
      periodText = 'per year';
    } else if (productId == productIds['lifetime']) {
      periodText = 'one time';
    }

    // Determine plan name for display
    String planName = 'Monthly';
    if (productId == productIds['yearly']) {
      planName = 'Yearly';
    } else if (productId == productIds['lifetime']) {
      planName = 'Lifetime';
    }

    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Title
                  Text(
                    "Subscribe to Voxofied Pro $planName",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF1B1F2A),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Subtitle with benefits
                  Text(
                    "Unlock full AI analysis, unlimited exports, and premium features",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Icon/Image container with gradient background
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF1A73E8), Color(0xFF20C7B6)],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1A73E8).withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      productId == productIds['lifetime']
                          ? Icons.workspace_premium
                          : Icons.auto_awesome,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Price Display
                  Column(
                    children: [
                      Text(
                        "\$$tum",
                        style: GoogleFonts.nunito(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF1A73E8),
                        ),
                      ),
                      Text(
                        periodText,
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),

                  // Show savings for yearly plan
                  if (productId == productIds['yearly'])
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "Save 35% vs monthly",
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                      ),
                    ),

                  // Lifetime badge
                  if (productId == productIds['lifetime'])
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "Pay once, use forever",
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFF59E0B),
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Key Features List
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        _buildFeatureRow("✓ Unlimited Recording Analyses"),
                        _buildFeatureRow("✓ Advanced Mood Timeline"),
                        _buildFeatureRow("✓ Voice Authenticity Check"),
                        _buildFeatureRow("✓ Export PDF + Share Link"),
                        if (productId == productIds['lifetime'])
                          _buildFeatureRow("✓ Lifetime Updates"),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Buttons
                  StatefulBuilder(
                    builder: (BuildContext context, StateSetter setState) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Proceed Button
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1A73E8),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _isLoading
                                  ? null
                                  : () async {
                                      clickCount++;
                                      setState(() => _isLoading = true);

                                      try {
                                        String userName = await getUserName(
                                          email,
                                        );
                                        Navigator.of(context).pop();
                                        _showCardFieldPopup(
                                          context,
                                          email,
                                          userName,
                                          planType,
                                          productId,
                                        );
                                        clickCount = 0;
                                      } catch (e) {
                                        print('Error in button press: $e');
                                        _showToast("Error: $e", false);
                                      }

                                      setState(() => _isLoading = false);
                                    },
                              child: _isLoading
                                  ? Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                  Colors.white,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          "Please Wait",
                                          style: GoogleFonts.nunito(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      "Subscribe Now",
                                      style: GoogleFonts.nunito(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Close Button
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: TextButton(
                              onPressed: () {
                                Navigator.of(context).pop();
                              },
                              style: TextButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                "Maybe Later",
                                style: GoogleFonts.nunito(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF6B7280),
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeatureRow(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF10B981), size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Pass via --dart-define=STRIPE_SECRET_KEY=sk_... — never commit real keys
  static const String SECRET_KEY =
      String.fromEnvironment('STRIPE_SECRET_KEY');

  Future<String> getUserName(String email) async {
    try {
      final QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('RegisterUsers')
          .where('email', isEqualTo: email)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        return querySnapshot.docs.first.get('name');
      } else {
        return 'User';
      }
    } catch (error) {
      print('Error fetching user name: $error');
      return 'User';
    }
  }

  Future<Map<String, dynamic>?> getPriceByProductId(String productId) async {
    try {
      var response = await http.get(
        Uri.parse('https://api.stripe.com/v1/prices?product=$productId'),
        headers: {
          'Authorization': 'Bearer $SECRET_KEY',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
      );

      if (response.statusCode == 200) {
        Map<String, dynamic> data = jsonDecode(response.body);
        if (data['data'] != null && data['data'].isNotEmpty) {
          return data['data'][0];
        }
      } else {
        print('Failed to fetch price: ${response.body}');
      }
    } catch (e) {
      print('Error fetching price: $e');
    }
    return null;
  }

  void _showCardFieldPopup(
    BuildContext context,
    String email,
    String name,
    String planType,
    String productId,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => PaymentPopup(
        email: email,
        priceId: priceId,
        name: name,
        // planType: planType,
        // productId: productId,
        onSuccess: () {
          // Update user subscription status in Firestore
          _updateUserSubscription(email, planType);

          // Show success message
          _showToast("🎉 $planType subscription activated successfully!", true);

          // Close all modals
          Navigator.of(context).pop();
        },
        onToast: (String message, bool isSuccess) {
          _showToast(message, isSuccess);
        },
      ),
    );
  }

  Future<void> _updateUserSubscription(String email, String planType) async {
    try {
      await FirebaseFirestore.instance
          .collection('RegisterUsers')
          .where('email', isEqualTo: email)
          .get()
          .then((querySnapshot) async {
            if (querySnapshot.docs.isNotEmpty) {
              final doc = querySnapshot.docs.first;
              final Map<String, dynamic> updateData = {
                'hasSubscription': true,
                'subscriptionActive': true,
                'subscriptionDate': FieldValue.serverTimestamp(),
                'subscriptionPlan': planType,
                'subscriptionType':
                    planType, // 'monthly', 'yearly', or 'lifetime'
              };

              // For lifetime subscription, set expiration far in the future
              if (planType == 'lifetime') {
                final DateTime now = DateTime.now();
                final DateTime lifetimeExpiry = DateTime(
                  now.year + 100,
                  now.month,
                  now.day,
                );
                updateData['subscriptionExpiry'] = lifetimeExpiry;
                updateData['isLifetime'] = true;
              } else if (planType == 'yearly') {
                final DateTime now = DateTime.now();
                final DateTime yearlyExpiry = DateTime(
                  now.year + 1,
                  now.month,
                  now.day,
                );
                updateData['subscriptionExpiry'] = yearlyExpiry;
              } else if (planType == 'monthly') {
                final DateTime now = DateTime.now();
                final DateTime monthlyExpiry = DateTime(
                  now.year,
                  now.month + 1,
                  now.day,
                );
                updateData['subscriptionExpiry'] = monthlyExpiry;
              }

              await doc.reference.update(updateData);
            }
          });
    } catch (e) {
      print('Error updating subscription: $e');
    }
  }

  void _showToast(String message, bool isSuccess) {
    Color backgroundColor = isSuccess ? Colors.green : Colors.red;

    // Using ScaffoldMessenger for SnackBar (better UX)
    ScaffoldMessenger.of(_context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    // Also show Fluttertoast as backup
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.TOP,
      backgroundColor: backgroundColor,
      timeInSecForIosWeb: 3,
      textColor: Colors.white,
      fontSize: 14.0,
    );
  }
}
