  import 'dart:async';
  import 'dart:convert';
  import 'package:flutter/material.dart';
  import 'package:cloud_firestore/cloud_firestore.dart';
  import 'package:http/http.dart' as http;
  import 'package:url_launcher/url_launcher.dart';
  import 'package:voxofide/services/stripe_service.dart';
  import 'package:voxofide/services/auth_service.dart';
import 'package:voxofide/stripe_subscritions/SubscriptionServicefull.dart';
  import '../../../widgets/round_button.dart';

  class SubscriptionScreen extends StatefulWidget {
    const SubscriptionScreen({super.key});

    @override
    State<SubscriptionScreen> createState() => _SubscriptionScreenState();
  }

  class _SubscriptionScreenState extends State<SubscriptionScreen> {
    final FirebaseFirestore _firestore = FirebaseFirestore.instance;
    final StripeService _stripeService = StripeService();
    final AuthService _authService = AuthService();
    double _monthlyPrice = 7.99;
    double _yearlyPrice = 59.00;
    double _lifetimePrice = 199.00;
    bool _isLoading = true;
    bool _isProcessing = false;
    StreamSubscription<DocumentSnapshot>? _settingsSubscription;
    String _selectedPlan = 'yearly'; // Default to yearly (best value)

    @override
    void initState() {
      super.initState();
      _setupPricesListener();
    }

    @override
    void dispose() {
      _settingsSubscription?.cancel();
      super.dispose();
    }

    void _setupPricesListener() {
      // Listen to admin settings changes in real-time
      _settingsSubscription = _firestore
          .collection('admin')
          .doc('settings')
          .snapshots()
          .listen((DocumentSnapshot snapshot) {
        if (snapshot.exists && snapshot.data() != null) {
          _updatePricesFromSnapshot(snapshot.data() as Map<String, dynamic>);
        }
      }, onError: (error) {
        debugPrint('Error listening to admin settings: $error');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      });
      
      // Also load once immediately
      _loadPrices();
    }

    Future<void> _loadPrices() async {
      try {
        final settingsDoc = await _firestore.collection('admin').doc('settings').get();
        if (settingsDoc.exists && settingsDoc.data() != null) {
          final data = settingsDoc.data() as Map<String, dynamic>;
          _updatePricesFromSnapshot(data);
        } else {
          debugPrint('Admin settings document does not exist');
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
          }
        }
      } catch (e) {
        debugPrint('Error loading prices: $e');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }

    void _updatePricesFromSnapshot(Map<String, dynamic> data) {
      if (!mounted) return;
      
      // Debug: Print what we're getting
      debugPrint('Admin settings data: $data');
      final monthly = data['monthlyPrice'];
      final yearly = data['yearlyPrice'];
      final lifetime = data['lifetimePrice'];
      debugPrint('monthlyPrice: $monthly (type: ${monthly?.runtimeType})');
      debugPrint('yearlyPrice: $yearly (type: ${yearly?.runtimeType})');
      debugPrint('lifetimePrice: $lifetime (type: ${lifetime?.runtimeType})');
      
      setState(() {
        // Try to get prices - handle both int and double
        final monthly = data['monthlyPrice'];
        final yearly = data['yearlyPrice'];
        final lifetime = data['lifetimePrice'];
        
        _monthlyPrice = monthly != null 
            ? (monthly is num ? monthly.toDouble() : double.tryParse(monthly.toString()) ?? 7.99)
            : 7.99;
        _yearlyPrice = yearly != null
            ? (yearly is num ? yearly.toDouble() : double.tryParse(yearly.toString()) ?? 59.00)
            : 59.00;
        _lifetimePrice = lifetime != null
            ? (lifetime is num ? lifetime.toDouble() : double.tryParse(lifetime.toString()) ?? 199.00)
            : 199.00;
        
        _isLoading = false;
      });
      
      debugPrint('Updated prices - Monthly: $_monthlyPrice, Yearly: $_yearlyPrice, Lifetime: $_lifetimePrice');
    }

  Future<void> _processPayment() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final user = _authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Get selected plan details
      String planType = _selectedPlan;
      double price = _selectedPlan == 'monthly'
          ? _monthlyPrice
          : _selectedPlan == 'yearly'
          ? _yearlyPrice
          : _lifetimePrice;

      // Get product ID based on selected plan
      String productId;
      switch (_selectedPlan) {
        case 'monthly':
          productId = 'prod_TmfvEwUdPJDAN6';
          break;
        case 'yearly':
          productId = 'prod_Tmfw7CEzTqy2i5';
          break;
        case 'lifetime':
          productId = 'prod_Tmfx0WRoBx0ymk';
          break;
        default:
          productId = 'prod_Tmfw7CEzTqy2i5'; // Default to yearly
      }

      // Get user data
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data() ?? {};
      final userName = userData['name'] as String? ?? user.email ?? 'User';
      final userEmail = user.email ?? '';

      // Call SubscriptionServicefull to show popup with correct product ID
      final subscriptionService = SubscriptionServicefull();
      await subscriptionService.showSubscriptionPopup(
        context,
        userEmail,
        productId, // Pass the product ID
        planType, // Pass plan type for reference
      );

      // No need for further processing here as SubscriptionServicefull handles everything
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment error: $e'),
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


    String _getButtonText() {
      double price = _selectedPlan == 'monthly' 
          ? _monthlyPrice 
          : _selectedPlan == 'yearly' 
              ? _yearlyPrice 
              : _lifetimePrice;
      
      String planName = _selectedPlan == 'monthly' 
          ? 'Monthly' 
          : _selectedPlan == 'yearly' 
              ? 'Yearly' 
              : 'Lifetime';
      
      String priceText = _selectedPlan == 'monthly'
          ? '\$${price.toStringAsFixed(2)}/month'
          : _selectedPlan == 'yearly'
              ? '\$${price.toStringAsFixed(0)}/year'
              : '\$${price.toStringAsFixed(0)} once';
      
      return "Go Pro $planName - $priceText";
    }

    @override
    Widget build(BuildContext context) {
      return Scaffold(
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0,
          leading: GestureDetector(
            onTap: () {
              Navigator.pop(context);
            },
            child: Icon(Icons.arrow_back, color: Colors.black),
          ),

          title: Text(
            'Upgrade to Pro',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF444444),
              fontSize: 16,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
          padding: EdgeInsets.only(left: 15, right: 15, bottom: 15),
          children: [
            SizedBox(height: 10),

            Container(
              padding: EdgeInsets.symmetric(horizontal: 15,vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(

                  begin: Alignment(0.00, 0.50),
                  end: Alignment(1.00, 0.50),
                  colors: [const Color(0xFF007AFF), const Color(0xFF0BD2D4)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Text(
                    'Voxofied Pro',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                      height: 1.75,
                    ),
                  ),
                  SizedBox(height:2),
                  Text(
                    'Smarter analysis. Deeper insights.\nUnlimited exports.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.90),
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  SizedBox(height:10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    spacing: 10,
                    children:[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.start,
                          spacing: 5,
                          children: [
  Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    spacing: 6,
    children: [
      Text(
        '⚡',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.90),
          fontSize: 12,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
      ),
      Text(
        'Faster Processing',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.90),
          fontSize: 12,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
      )

    ],
  ),
  Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    spacing: 6,
    children: [
      Text(
        '🔍',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.90),
          fontSize: 12,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
      ),
      Text(
        'Voice Analysis',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.90),
          fontSize: 12,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
      )

    ],
  ),


                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.start,
                          spacing: 5,
                          children: [
  Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    spacing: 6,
    children: [
      Text(
        '📄',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.90),
          fontSize: 12,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
      ),
      Text(
        'Unlimited Reports',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.90),
          fontSize: 12,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
      )

    ],
  ),
  Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    spacing: 6,
    children: [
      Text(
        '🧠',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.90),
          fontSize: 12,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
      ),
      Text(
        'AI Mood Timelines',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.90),
          fontSize: 12,
          fontFamily: 'Inter',
          fontWeight: FontWeight.w400,
        ),
      )

    ],
  ),


                          ],
                        ),
                      ),

                    ]
                  ),

  SizedBox(height: 25,)

                ],
              ),
            ),

            SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPlan = 'monthly';
                });
              },
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8,vertical: 13),
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                      width: _selectedPlan == 'monthly' ? 2 : 1,
                      color: _selectedPlan == 'monthly' 
                          ? const Color(0xFFFFD700) 
                          : const Color(0xFFF3F4F6),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(
                      'Pro Monthly',
                      style: TextStyle(
                        color: const Color(0xFF6B7280),
                        fontSize: 16,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 4,),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '\$${_monthlyPrice.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: const Color(0xFF3B82F6),
                            fontSize: 16,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        Text(
                          '/month',
                          style: TextStyle(
                            color: const Color(0xFF6B7280),
                            fontSize: 14,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                          ),
                        )
                      ],
                    ),
                    SizedBox(height: 8,),
                    Text(
                      'Includes full AI analysis, export PDFs, all\nfeatures.',
                      style: TextStyle(
                        color: const Color(0xFF4B5563),
                        fontSize: 12,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20,),
            GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPlan = 'yearly';
                });
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 25),
                    decoration: ShapeDecoration(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(
                          width: _selectedPlan == 'yearly' ? 2 : 1,
                          color: _selectedPlan == 'yearly' 
                              ? const Color(0xFFFFD700) 
                              : const Color(0xFFF3F4F6),
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pro Yearly',
                              style: TextStyle(
                                color: const Color(0xFF4B5563),
                                fontSize: 16,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              spacing: 5,
                              children: [
                                Text(
                                  '\$${_yearlyPrice.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    color: const Color(0xFF3291FA),
                                    fontSize: 16,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                Text(
                                  '/year',
                                  style: TextStyle(
                                    color: const Color(0xFF6B7280),
                                    fontSize: 12,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w400,
                                  ),
                                )
                              ],
                            ),

                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '~\$${(_yearlyPrice / 12).toStringAsFixed(2)}/month',
                              style: TextStyle(
                                color: const Color(0xFF4B5563),
                                fontSize: 12,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            Text(
                              'Save 35% vs monthly',
                              style: TextStyle(
                                color: const Color(0xFF16A34A),
                                fontSize: 12,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w400,
                              ),
                            )
                          ],
                        ),
                      ],
                    ),
                  ),
                if (_selectedPlan == 'yearly')
                  Positioned(
                    top: -14,
                    left: 18,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 15,vertical: 8),
                      decoration: ShapeDecoration(
                        color: const Color(0xFFFFD700),
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: const Color(0xFFE5E7EB)),
                          borderRadius: BorderRadius.circular(9999),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '🌟 Best Value',
                          style: TextStyle(
                            color: const Color(0xFF111827),
                            fontSize: 12,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  )
              ],
              ),
            ),
            SizedBox(height: 20,),
            GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPlan = 'lifetime';
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                      width: _selectedPlan == 'lifetime' ? 2 : 1,
                      color: _selectedPlan == 'lifetime' 
                          ? const Color(0xFFFFD700) 
                          : const Color(0xFFF3F4F6),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  shadows: [
                    BoxShadow(
                      color: Color(0x0C000000),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                      spreadRadius: 0,
                    )
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Pro Lifetime',
                          style: TextStyle(
                            color: const Color(0xFF4B5563),
                            fontSize: 16,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              '\$${_lifetimePrice.toStringAsFixed(0)}',
                              style: TextStyle(
                                color: const Color(0xFF3B82F6),
                                fontSize: 16,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            Text(
                              'once',
                              style: TextStyle(
                                color: const Color(0xFF6B7280),
                                fontSize: 12,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w400,
                              ),
                            )

                          ],
                        ),

                      ],
                    ),
                    SizedBox(height: 8,),
                    Text(
                      'One-time purchase, yours forever.',
                      style: TextStyle(
                        color: const Color(0xFF4B5563),
                        fontSize: 12,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                    )
                  ],
                ),
              ),
            ),
            SizedBox(height: 16,),
            ReusableRow(title: "Unlimited Recording Analyses"),
            SizedBox(height: 10,),
            ReusableRow(title: "Advanced Mood Timeline"),
            SizedBox(height: 10,),

            ReusableRow(title: "Reliability Scores + Deep Insights"),
            SizedBox(height: 10,),


            ReusableRow(title: "Voice Authenticity / Deepfake Check"),
            SizedBox(height: 10,),

            ReusableRow(title: "Export PDF + Share Link"),
            SizedBox(height: 10,),

            ReusableRow(title: "Notes + Playback Tools"),
            SizedBox(height: 10,),

            ReusableRow(title: "Auto-Import (Android)"),
            SizedBox(height: 10,),

            ReusableRow(title: "Priority Processinge"),
            SizedBox(height: 60,),



            RoundButton(
              title: _isProcessing 
                  ? "Processing..." 
                  : _getButtonText(),
              onTap: _isProcessing ? null : _processPayment,
            ),
            SizedBox(height: 23),
            Text(
              'Go Pro - Unlock Full Power ',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF6B7280),
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 15),
            Text(
              '7-day refund policy',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF6B7280),
                fontSize: 12,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Cancel anytime',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF6B7280),
                fontSize: 12,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Secure payment encrypted',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF6B7280),
                fontSize: 12,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 15),
          ],
        ),
      );
    }
  }




  class ReusableRow extends StatelessWidget {
    final String title;
    const ReusableRow({super.key, required this.title});

    @override
    Widget build(BuildContext context) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.start,
        spacing: 10,
        children: [
          Icon(Icons.done,color: Color(0xff22C55E),size: 14,),
          Expanded(
            child: Text(
            title,
              style: TextStyle(
                color: const Color(0xFF374151),
                fontSize: 14,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
          )

        ],
      );
    }
  }
