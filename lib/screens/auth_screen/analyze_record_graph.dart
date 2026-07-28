// import 'package:fl_chart/fl_chart.dart';
// import 'package:flutter/material.dart';
// import 'package:horizontal_stepper_flutter/horizontal_stepper_flutter.dart';
// import 'package:percent_indicator/circular_percent_indicator.dart';
// import 'package:percent_indicator/linear_percent_indicator.dart';
// import 'package:voxofide/screens/auth_screen/call_summary.dart';


// class AnalyzeRecordingGraphScreen extends StatefulWidget {
//   const AnalyzeRecordingGraphScreen({super.key});

//   @override
//   State<AnalyzeRecordingGraphScreen> createState() => _AnalyzeRecordingGraphScreenState();
// }

// class _AnalyzeRecordingGraphScreenState extends State<AnalyzeRecordingGraphScreen> {

//   int activeStep = 1;
//   @override
//   Widget build(BuildContext context) {
//     const blue = Color(0xFF007AFF);
//     const barColor = Color(0xFF3392FA); // blue
//     const zeroLineColor = Color(0xFFE17A42); // light orange

//     final values = [10.0, 7.0, 6.0, 6.0, 7.0, 9.0];
//     return Scaffold(
//       body:
//       Padding(
//         padding:EdgeInsets.only(top: MediaQuery.of(context).padding.top,left: 15,right: 15,bottom: 15),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           mainAxisAlignment: MainAxisAlignment.start,
//           children: [
//             SizedBox(height: 10,),
//             Row(
//               crossAxisAlignment: CrossAxisAlignment.center,
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 SizedBox(),
//                 Text(
//                   'Recording Details',
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     color: const Color(0xFF444444),
//                     fontSize: 16,
//                     fontFamily: 'Inter',
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//                 GestureDetector(
//                     onTap: (){
//                       Navigator.push(context, MaterialPageRoute(builder: (context)=>CallSummaryScreen(filePath: _filePath, fileName: _fileName) ),);
//                     },
//                     child: Icon(Icons.close,color: blue,))
//               ],
//             ),
//             SizedBox(height: 30,),
//             Center(
//               child:
//               SizedBox(
//                 height: 200,
//                 child: BarChart(
//                   BarChartData(
//                     maxY: 11,
//                     minY: 0,
//                     alignment: BarChartAlignment.spaceAround,
//                     barTouchData: BarTouchData(enabled: false),
//                     gridData: const FlGridData(show: false),
//                     borderData: FlBorderData(show: false),
//                     titlesData: FlTitlesData(
//                       topTitles: const AxisTitles(
//                         sideTitles: SideTitles(showTitles: false),
//                       ),
//                       rightTitles: const AxisTitles(
//                         sideTitles: SideTitles(showTitles: false),
//                       ),
//                       bottomTitles: const AxisTitles(
//                         sideTitles: SideTitles(showTitles: false),
//                       ),
//                       leftTitles: AxisTitles(
//                         sideTitles: SideTitles(
//                           showTitles: true,
//                           reservedSize: 16,
//                           getTitlesWidget: (value, meta) {
//                             // only show the '0' label
//                             if (value == 0) {
//                               return const Text(
//                                 '0',
//                                 style: TextStyle(
//                                   fontSize: 10,
//                                   color: zeroLineColor,
//                                 ),
//                               );
//                             }
//                             return const SizedBox.shrink();
//                           },
//                         ),
//                       ),
//                     ),
//                     extraLinesData: ExtraLinesData(
//                       horizontalLines: [
//                         HorizontalLine(
//                           y: 0,
//                           color: zeroLineColor,
//                           strokeWidth: 1,
//                         ),
//                       ],
//                     ),
//                     barGroups: List.generate(values.length, (i) {
//                       return BarChartGroupData(
//                         x: i,
//                         barRods: [
//                           BarChartRodData(
//                             toY: values[i],
//                             width: 18,
//                             borderRadius: BorderRadius.zero,
//                             color: barColor,
//                           ),
//                         ],
//                       );
//                     }),
//                   ),
//                 ),
//               ),
//             ),
//             SizedBox(height: 60,),
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
//               decoration: ShapeDecoration(
//                 color: const Color(0xFFF5F5F5),
//                 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
//               ),
//               child:

//               FlutterHorizontalStepper(
//                 steps: const ["Cleaning audio", "Detecting voice patterns", "Generating mood", ],
//                 radius: 45,
//                 inActiveStepColor: Color(0xffC6C6C6),
//                 currentStepColor: Color(0xff007AFF),
//                 completeStepColor: Color(0xff007AFF),
//                 titleStyle: TextStyle(
//                   color: const Color(0xFF6F6F6F),
//                   fontSize: 10,
//                   fontFamily: 'Lato',
//                   fontWeight: FontWeight.w500,
//                   letterSpacing: 0.50,
//                 ),
//                 currentStep: 2,
//                 child:  [Text("1"), Container(
//                   height: 4,
//                   width: 4,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     color: Color(0xff007AFF),

//                   ),), Text(""), ],
//               ),
//             ),
//             SizedBox(height: 28,),
//             Row(
//               crossAxisAlignment: CrossAxisAlignment.center,
//               mainAxisAlignment: MainAxisAlignment.center,
//               spacing: 15,
//               children: [
//                 Text(
//                   '75%',
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     color: const Color(0xFF262626),
//                     fontSize: 16,
//                     fontFamily: 'Lato',
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//                 Text(
//                   'Analysis in progress',
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     color: const Color(0xFF6F6F6F),
//                     fontSize: 12,
//                     fontFamily: 'Lato',
//                     fontWeight: FontWeight.w500,
//                     letterSpacing: 0.73,
//                   ),
//                 )
//               ],
//             ),
//             SizedBox(height: 10,),
//             LinearPercentIndicator(
//               width: MediaQuery.sizeOf(context).width*0.9,
//               animation: true,
//               lineHeight: 12.0,
//               animationDuration: 2500,
//               percent: 0.8,
//               backgroundColor: Color(0xffE0E0E0),
//               barRadius: Radius.circular(33),
//               linearStrokeCap: LinearStrokeCap.roundAll,
//               progressColor: Color(0xff007AFF),
//             ),
//             SizedBox(height: 10,),
//             Center(
//               child: Text(
//                 'Cleaning audio & detecting voice patterns\nTakes less than a minute',
//                 textAlign: TextAlign.center,
//                 style: TextStyle(
//                   color: const Color(0xFF6F6F6F),
//                   fontSize: 12,
//                   fontFamily: 'Lato',
//                   fontWeight: FontWeight.w500,
//                   letterSpacing: 0.73,
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

