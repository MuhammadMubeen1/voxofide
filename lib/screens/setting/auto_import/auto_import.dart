import 'package:flutter/material.dart';

import '../../../widgets/round_button.dart';


class AutoImport extends StatefulWidget {
  const AutoImport({super.key});

  @override
  State<AutoImport> createState() => _AutoImportState();
}

class _AutoImportState extends State<AutoImport> {
  bool isOn=false;
  final List tabData=[
    'Every 10 min',
    '30 min',
    "1 hr",
  ];
  int _currentIndex=0;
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
          'Auto Import Setup',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: const Color(0xFF444444),
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.only(left: 15, right: 15, bottom: 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,

          children: [
            SizedBox(height: 10),
            Text(
              'Select the folder where your call recordings are saved. Voxofied will automatically import new files and analyze them.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: const Color(0xFF666666),
                fontSize: 12,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w400,
              ),
            ),
            SizedBox(height: 10),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10,vertical: 20),
              decoration: ShapeDecoration(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  width: 1,
                  color: const Color(0xFFD1D5DB),
                ),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child:Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              spacing: 10,
              children:[
                Image.asset("assets/setting/folder.png"),
                Expanded(
                  child: Text(
                    'Select Call Recording Folder',
                    style: TextStyle(
                      color: const Color(0xFF4B5563),
                      fontSize: 14,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded,color: Color(0xff9CA3AF),)
              ]
            ),
            ),
            SizedBox(height: 30),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              spacing: 10,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        'Auto-Import New Recordings',
                        style: TextStyle(
                          color: const Color(0xFF111827),
                          fontSize: 16,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        'New calls will be analyzed\nautomatically',
                        style: TextStyle(
                          color: const Color(0xFF888888),
                          fontSize: 13,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w400,
                        ),
                      )
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: (){
                    setState(() {

                      isOn=!isOn;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(
                      milliseconds: 200,
                    ),
                    width: 56,
                    height: 32,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: isOn
                          ? const Color(0xFF3B82F6)
                          : const Color(0xFFE5E7EB),
                    ),
                    child: AnimatedAlign(
                      duration: const Duration(
                        milliseconds: 200,
                      ),
                      alignment:isOn
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 16),
            Text(
              'Check frequency:',
              style: TextStyle(
                color: const Color(0xFF111827),
                fontSize: 15,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 10),
            Row(
                crossAxisAlignment:
                CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: List.generate(tabData.length, (index)=>

                    GestureDetector(
                                    onTap: (){
                    setState(() {
                      _currentIndex=index;
                    });
                                    },
                                    child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: ShapeDecoration(
                      color:_currentIndex==index? Color(0xFF007AFF):Colors.transparent,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(
                          width: 1,
                          color: _currentIndex==index?Colors.transparent:Color(0xFFD1D5DB),
                        ),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      spacing: 10,
                      children: [
                        Text(
                          tabData[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:_currentIndex==index? Color(0xFFFFFFFF):Color(0xFF374151),
                            fontSize: 14,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                                    ),
                                  ),

                )
            ),
            SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: (){
                    setState(() {
                      _currentIndex=3;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: ShapeDecoration(
                      color:_currentIndex==3? Color(0xFF007AFF):Colors.transparent,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(
                          width: 1,
                          color: _currentIndex==3?Colors.transparent:Color(0xFFD1D5DB),
                        ),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      spacing: 10,
                      children: [
                        Text(
                         "Manual Only",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:_currentIndex==3? Color(0xFFFFFFFF):Color(0xFF374151),
                            fontSize: 14,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 50),
            Container(
              width: double.infinity,
              height: 46,
              padding: EdgeInsets.symmetric(horizontal: 15),
              decoration: ShapeDecoration(
                color: const Color(0xFFFFFBEB),
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    width: 1,
                    color: const Color(0xFFFDE68A),
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.start,
                spacing: 10,
                children: [
                  Image.asset("assets/setting/alert.png"),
                  Text(
                    'To auto-import, storage access must remain enabled.',
                    style: TextStyle(
                      color: const Color(0xFF666666),
                      fontSize: 12,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),

Spacer(),
            RoundButton(
              title:"Save Auto Import settings",
              onTap: () {
                // Navigator.pop(context);
              },
            ),
            SizedBox(height: 16),

          ],
        ),
      ),
    );
  }
}

