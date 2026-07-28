import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class StripeService {
  // Pass via --dart-define=STRIPE_PUBLISHABLE_KEY=pk_... and STRIPE_SECRET_KEY=sk_...
  // Never commit real secret keys. Prefer moving secret-key calls to Cloud Functions.
  static const String _publishableKey = String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');
  static const String _secretKey = String.fromEnvironment('STRIPE_SECRET_KEY');
  static const String _apiBaseUrl = 'https://api.stripe.com/v1';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get publishable key for client-side
  static String get publishableKey => _publishableKey;

  // Create payment intent (server-side operation)
  // Note: In production, this should be done on your backend server
  Future<Map<String, dynamic>> createPaymentIntent({
    required int amount,
    required String currency,
    required String userId,
    required String planType,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_apiBaseUrl/payment_intents'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'amount': amount.toString(),
          'currency': currency.toLowerCase(),
          'metadata[user_id]': userId,
          'metadata[plan_type]': planType,
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create payment intent: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating payment intent: $e');
    }
  }

  // Create customer in Stripe
  Future<String> createCustomer({
    required String email,
    required String name,
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_apiBaseUrl/customers'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'email': email,
          'name': name,
          'metadata[user_id]': userId,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['id'] as String;
      } else {
        throw Exception('Failed to create customer: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating customer: $e');
    }
  }

  // Create subscription
  Future<Map<String, dynamic>> createSubscription({
    required String customerId,
    required String priceId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_apiBaseUrl/subscriptions'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'customer': customerId,
          'items': json.encode([{'price': priceId}]),
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create subscription: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error creating subscription: $e');
    }
  }

  // Update user subscription in Firestore
  Future<void> updateUserSubscription({
    required String userId,
    required String subscriptionStatus,
    required String subscriptionPlan,
    DateTime? subscriptionExpiry,
    String? stripeCustomerId,
    String? stripeSubscriptionId,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'subscriptionStatus': subscriptionStatus,
        'subscriptionPlan': subscriptionPlan,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (subscriptionExpiry != null) {
        updateData['subscriptionExpiry'] = Timestamp.fromDate(subscriptionExpiry);
      }

      if (stripeCustomerId != null) {
        updateData['stripeCustomerId'] = stripeCustomerId;
      }

      if (stripeSubscriptionId != null) {
        updateData['stripeSubscriptionId'] = stripeSubscriptionId;
      }

      await _firestore.collection('users').doc(userId).update(updateData);
    } catch (e) {
      throw Exception('Error updating subscription: $e');
    }
  }

  // Create Stripe Checkout Session
  Future<String?> createCheckoutSession({
    required String customerId,
    required int amount,
    required String planType,
    required String userEmail,
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_apiBaseUrl/checkout/sessions'),
        headers: {
          'Authorization': 'Bearer $_secretKey',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'customer': customerId,
          'payment_method_types[]': 'card',
          'line_items[0][price_data][currency]': 'usd',
          'line_items[0][price_data][product_data][name]': 'Pro ${planType == 'monthly' ? 'Monthly' : planType == 'yearly' ? 'Yearly' : 'Lifetime'} Plan',
          'line_items[0][price_data][unit_amount]': amount.toString(),
          'line_items[0][quantity]': '1',
          'mode': planType == 'lifetime' ? 'payment' : 'subscription',
          'success_url': 'https://voxofide.app/success?session_id={CHECKOUT_SESSION_ID}',
          'cancel_url': 'https://voxofide.app/cancel',
          'metadata[user_id]': userId,
          'metadata[plan_type]': planType,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['url'] as String?;
      } else {
        debugPrint('Error creating checkout session: ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('Error creating checkout session: $e');
      return null;
    }
  }

  // Handle successful payment
  Future<void> handleSuccessfulPayment({
    required String userId,
    required String planType,
    required String paymentIntentId,
  }) async {
    try {
      String subscriptionStatus = 'Free';
      String subscriptionPlan = 'None';
      DateTime? expiryDate;

      switch (planType.toLowerCase()) {
        case 'monthly':
          subscriptionStatus = 'Premium';
          subscriptionPlan = 'Monthly';
          expiryDate = DateTime.now().add(const Duration(days: 30));
          break;
        case 'yearly':
          subscriptionStatus = 'Pro';
          subscriptionPlan = 'Yearly';
          expiryDate = DateTime.now().add(const Duration(days: 365));
          break;
        case 'lifetime':
          subscriptionStatus = 'Pro';
          subscriptionPlan = 'Lifetime';
          expiryDate = DateTime.now().add(const Duration(days: 36500)); // ~100 years
          break;
      }

      await updateUserSubscription(
        userId: userId,
        subscriptionStatus: subscriptionStatus,
        subscriptionPlan: subscriptionPlan,
        subscriptionExpiry: expiryDate,
      );

      // Log payment in admin collection
      await _firestore.collection('payments').add({
        'userId': userId,
        'planType': planType,
        'paymentIntentId': paymentIntentId,
        'amount': _getPlanAmount(planType),
        'status': 'succeeded',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error handling successful payment: $e');
      rethrow;
    }
  }

  // Get plan amount (in cents)
  int _getPlanAmount(String planType) {
    switch (planType.toLowerCase()) {
      case 'monthly':
        return 799; // $7.99
      case 'yearly':
        return 5900; // $59.00
      case 'lifetime':
        return 19900; // $199.00
      default:
        return 0;
    }
  }

  // Check if user subscription is active
  Future<bool> isSubscriptionActive(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return false;

      final data = userDoc.data();
      final status = data?['subscriptionStatus'] as String? ?? 'Free';
      final expiry = data?['subscriptionExpiry'] as Timestamp?;

      if (status == 'Free' || status.isEmpty) return false;

      if (expiry != null) {
        final expiryDate = expiry.toDate();
        if (expiryDate.isBefore(DateTime.now())) {
          // Subscription expired, update to Free
          await updateUserSubscription(
            userId: userId,
            subscriptionStatus: 'Free',
            subscriptionPlan: 'None',
            subscriptionExpiry: null,
          );
          return false;
        }
      }

      return true;
    } catch (e) {
      debugPrint('Error checking subscription: $e');
      return false;
    }
  }
}

