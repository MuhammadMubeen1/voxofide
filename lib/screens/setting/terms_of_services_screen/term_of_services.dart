import 'package:flutter/material.dart';


class TermOfServices extends StatefulWidget {
  final int tabndex;
  TermOfServices({super.key, required this.tabndex});

  @override
  State<TermOfServices> createState() => _TermOfServicesState();
}

class _TermOfServicesState extends State<TermOfServices> {

  late int _currentIndex;
  @override
  void initState() {
    super.initState();
    _currentIndex = widget.tabndex;
  }

 final List tabsData=[
   'Terms of services',
   'Privacy Policy',
 ];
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
          tabsData[_currentIndex],
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(left: 15, right: 15, bottom: 15),
        children: [
          SizedBox(height: 10,),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            children: List.generate(tabsData.length, (index)=> Expanded(
              child: GestureDetector(
                onTap: (){
                  setState(() {
                    _currentIndex=index;
                  });
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                    tabsData[index],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _currentIndex==index?Color(0xFF3B82F6):Color(0xff6B7280),
                        fontSize: 14,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 5,),
                    Divider(thickness: 1,height: 1,color: _currentIndex==index?Color(0xFF3B82F6):Colors.transparent,),

                ],),
              ),
            )),
          ),
          SizedBox(height: 18,),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '📌',
                  style: TextStyle(
                    color: const Color(0xFF007AFF),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextSpan(
                  text: '  Overview',
                  style: TextStyle(
                    color: const Color(0xFF444444),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16,),
          Text(
            'Welcome to Voxofied. By using our voice analysis application, you agree to be bound by these Terms of Service. Please read them carefully before using our services.',
            style: TextStyle(
              color: const Color(0xFF9B9B9B),
              fontSize: 12,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16,),
          Text(
            'These terms constitute a legal agreement between you and Voxofied regarding your use of our voice analysis technology and related services.',
            style: TextStyle(
              color: const Color(0xFF9B9B9B),
              fontSize: 12,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16,),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '📌',
                  style: TextStyle(
                    color: const Color(0xFF007AFF),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextSpan(
                  text: '  User Responsibilities',
                  style: TextStyle(
                    color: const Color(0xFF374151),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16,),
          Text(
            'You are responsible for ensuring that any voice recordings you submit comply with applicable laws and do not infringe on the rights of others.',
            style: TextStyle(
              color: const Color(0xFF868686),
              fontSize: 12,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16,),
          Text(
            'You must obtain proper consent before recording and analyzing voices of other individuals.',
            style: TextStyle(
              color: const Color(0xFF868686),
              fontSize: 12,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16,),
          Text(
            'You must obtain proper consent before recording and analyzing voices of other individuals.',
            style: TextStyle(
              color: const Color(0xFF868686),
              fontSize: 12,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16,),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '📌',
                  style: TextStyle(
                    color: const Color(0xFF007AFF),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextSpan(
                  text: '  Voice Analysis Limitations',
                  style: TextStyle(
                    color: const Color(0xFF444444),
                    fontSize: 14,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16,),
          Text(
            'Our voice analysis technology provides AI-powered predictions and insights. It is not a lie detector or definitive truth assessment tool.',
            style: TextStyle(
              color: const Color(0xFF818181),
              fontSize: 12,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16,),
          Text(
            'Results should be considered as supplementary information and not as conclusive evidence for any legal, medical, or critical decision-making purposes.',
            style: TextStyle(
              color: const Color(0xFF818181),
              fontSize: 12,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16,),
          Text(
            'Analysis accuracy may vary based on recording quality, background noise, and other environmental factors.',
            style: TextStyle(
              color: const Color(0xFF818181),
              fontSize: 12,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16,),
          SizedBox(height: 16,),




        ]
      ),
    );
  }
}


