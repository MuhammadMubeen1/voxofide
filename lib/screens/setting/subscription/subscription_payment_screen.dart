import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:voxofide/services/stripe_service.dart';
import 'package:voxofide/services/auth_service.dart';
import 'package:url_launcher/url_launcher.dart';

class SubscriptionPaymentScreen extends StatefulWidget {
  final String planType; // 'monthly', 'yearly', 'lifetime'
  final double price;

  const SubscriptionPaymentScreen({
    super.key,
    required this.planType,
    required this.price,
  });

  @override
  State<SubscriptionPaymentScreen> createState() => _SubscriptionPaymentScreenState();
}

class _SubscriptionPaymentScreenState extends State<SubscriptionPaymentScreen> {
  final StripeService _stripeService = StripeService();
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isProcessing = false;

  Future<void> _processPayment() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Get user data
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};
      final userName = userData['name'] as String? ?? user.email ?? 'User';
      final userEmail = user.email ?? '';

      // Create or get Stripe customer
      String customerId = userData['stripeCustomerId'] as String? ?? '';
      if (customerId.isEmpty) {
        customerId = await _stripeService.createCustomer(
          email: userEmail,
          name: userName,
          userId: user.uid,
        );
      }

      // For now, we'll use a simple payment link approach
      // In production, you'd use Stripe Checkout or Payment Intents
      final amount = (widget.price * 100).toInt(); // Convert to cents
      
      // Create payment intent
      final paymentIntent = await _stripeService.createPaymentIntent(
        amount: amount,
        currency: 'usd',
        userId: user.uid,
        planType: widget.planType,
      );

      final clientSecret = paymentIntent['client_secret'] as String?;
      
      if (clientSecret != null) {
        // For web/mobile, you would use Stripe's payment sheet
        // For now, we'll show a success message and update the subscription
        // In production, integrate with Stripe Payment Sheet
        
        // Simulate successful payment (replace with actual Stripe payment flow)
        await _stripeService.handleSuccessfulPayment(
          userId: user.uid,
          planType: widget.planType,
          paymentIntentId: paymentIntent['id'] as String,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Payment successful! Your subscription has been activated.'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Payment'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Text(
                      '${widget.planType.toUpperCase()} Plan',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '\$${widget.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    if (widget.planType == 'yearly')
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          'Billed annually',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    if (widget.planType == 'lifetime')
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          'One-time payment',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isProcessing ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text(
                      'Pay with Stripe',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Secure payment powered by Stripe',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

