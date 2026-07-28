import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:voxofide/screens/auth_screen/audio_import_screen.dart';
import 'package:voxofide/services/openai_voice_analysis_service.dart';

import '../../widgets/round_button.dart';

class ExportAudio extends StatefulWidget {
  final MusicModel recording;
  final VoiceAnalysisResult analysisResult;

  const ExportAudio({
    super.key,
    required this.recording,
    required this.analysisResult,
  });

  @override
  State<ExportAudio> createState() => _ExportAudioState();
}

class _ExportAudioState extends State<ExportAudio> {
  final List<AudiExportModel> formatData=[
AudiExportModel(image: "assets/pdf.png", title: "PDF Report", subTitle: "Full visual summary including mood lines, reliability score & notes.", trailing: "Recommended"),
AudiExportModel(image: "assets/link.png", title: "Share Summary Link", subTitle: "Quick sharable link version for messaging and email.", trailing: ""),
AudiExportModel(image: "assets/data.png", title: "Export Raw Data", subTitle: "CSV/JSON voice analysis raw metrics.", trailing: ""),
  ];

  int _currentIndex=0;
  bool _isGenerating = false;

  String _formatDate(String dateString) {
    if (dateString.isEmpty) {
      return 'Date not available';
    }
    
    try {
      final dateTime = DateTime.parse(dateString);
      final formatter = DateFormat('MMM dd, yyyy', 'en_US');
      return formatter.format(dateTime);
    } catch (e) {
      return 'Invalid date';
    }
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
          'Export Report',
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
          SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 17),
            decoration: ShapeDecoration(
              gradient: LinearGradient(
                begin: Alignment(-0.35, 0.35),
                end: Alignment(0.35, 1.06),
                colors: [const Color(0xFFEFF6FF), const Color(0xFFEEF2FF)],
              ),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: const Color(0xFFE5E7EB)),
                borderRadius: BorderRadius.circular(18),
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
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              spacing: 10,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: ShapeDecoration(
                    color: const Color(0xFFD9EBFF),
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: const Color(0xFFE5E7EB)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Center(
                    child: Image.asset("assets/Group 1.png"),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text(
                        widget.recording.title,
                        style: TextStyle(
                          color: const Color(0xFF374151),
                          fontSize: 15,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4,),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.start,
                        spacing: 10,
                        children: [
                          Icon(Icons.watch_later_outlined,color: Color(0xff4B5563),size: 14,),
                          Text(
                            widget.recording.duration.isEmpty ? '0:00 min' : '${widget.recording.duration} min',
                            style: TextStyle(
                              color: const Color(0xFF6B7280),
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          Icon(Icons.calendar_today,color: Color(0xff4B5563),size: 14,),
                          Text(
                            _formatDate(widget.recording.date),
                            style: TextStyle(
                              color: const Color(0xFF6B7280),
                              fontSize: 12,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),

                    ],
                  ),
                ),


              ],
            ),
          ),


          SizedBox(height: 15),
          Text(
            'Select Format',
            style: TextStyle(
              color: const Color(0xFF6B7280),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              letterSpacing: 0.32,
            ),
          ),

          SizedBox(height: 9),
          ...List.generate(formatData.length, (index)=>   GestureDetector(
            onTap: (){
              setState(() {
                _currentIndex=index;
              });
            },
            child: Container(
              margin: EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
              decoration: ShapeDecoration(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  side: BorderSide(
                    width: 2,
                    color: const Color(0xFFE5E7EB),
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.max,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,spacing: 10,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: ShapeDecoration(
                          color:formatData[index].title=="PDF Report"? Color(0xFFFEE2E2):Color(0xffDBEAFE),
                          shape: RoundedRectangleBorder(
                            side: BorderSide(color: const Color(0xFFE5E7EB)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Center(
                          child: Image.asset(formatData[index].image),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.start,
                          spacing: 3,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    formatData[index].title,
                                    style: TextStyle(
                                      color: const Color(0xFF4B5563),
                                      fontSize: 15,
                                      fontFamily: 'Inter',
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 16,
                                  height: 16,
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    color: _currentIndex==index?Color(0xff007AFF):Colors.black.withValues(alpha: 0),
                                    shape:BoxShape.circle,
                                    border: Border.all(color:  _currentIndex==index?Colors.transparent:Color(0xFF9CA3AF)),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              formatData[index].subTitle,
                              style: TextStyle(
                                color: const Color(0xFF4B5563),
                                fontSize: 12,
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w400,
                                height: 1.67,
                              ),
                            )
                          ],
                        ),
                      )



                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.end,spacing: 10,
                    children: [


                      Text(
                        formatData[index].trailing,
                        style: TextStyle(
                          color: const Color(0xFFDC2626),
                          fontSize: 12,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                        ),
                      )

                    ],
                  ),

                ],
              ),
            ),
          ),),
          SizedBox(height: 30),
          Text(
            'Preview',
            style: TextStyle(
              color: const Color(0xFF6B7280),
              fontSize: 14,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              letterSpacing: 0.32,
            ),
          ),

          SizedBox(height: 8),
          Container(
            padding: EdgeInsets.all(15),
            decoration: ShapeDecoration(
              gradient: LinearGradient(
                begin: Alignment(-0.35, 0.35),
                end: Alignment(0.35, 1.06),
                colors: [const Color(0xFFF9FAFB), const Color(0xFFF3F4F6)],
              ),
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  width: 1,
                  color: const Color(0xFFE5E7EB),
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              shadows: [
                BoxShadow(
                  color: Color(0x19000000),
                  blurRadius: 6,
                  offset: Offset(0, 4),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: Color(0x19000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                  spreadRadius: 0,
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Voice Analysis Report',
                      style: TextStyle(
                        color: const Color(0xFF4B5563),
                        fontSize: 10,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    Text(
                      _formatDate(widget.recording.date),
                      style: TextStyle(
                        color: const Color(0xFF6B7280),
                        fontSize: 8,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                    )

                  ],
                ),
                SizedBox(height: 12,),
                Divider(thickness: 1,height: 1,color: Color(0xffE5E7EB),),
                SizedBox(height: 12,),
                Row(
                  children: [
                    Expanded(
                      child: LinearPercentIndicator(
                        animation: true,
                        lineHeight: 12.0,
                        animationDuration: 2500,
                        percent: 0.8,
                        backgroundColor: Colors.transparent,
                        barRadius: Radius.circular(33),
                        linearStrokeCap: LinearStrokeCap.roundAll,
                        progressColor: Color(0xff007AFF),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12,),
                Row(
                  children: [
                    Expanded(
                      child: LinearPercentIndicator(
                        animation: true,
                        lineHeight: 12.0,
                        animationDuration: 2500,
                        percent: 0.2,
                        backgroundColor: Colors.transparent,
                        barRadius: Radius.circular(33),
                        linearStrokeCap: LinearStrokeCap.roundAll,
                        progressColor: Color(0xff16A34A),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 12,),
                Row(
                  children: [
                    Expanded(
                      child: LinearPercentIndicator(
                        animation: true,
                        lineHeight: 12.0,
                        animationDuration: 2500,
                        percent: 0.4,
                        backgroundColor: Colors.transparent,
                        barRadius: Radius.circular(33),
                        linearStrokeCap: LinearStrokeCap.roundAll,
                        progressColor: Color(0xff9333EA),
                      ),
                    ),
                  ],
                ),

              SizedBox(height: 18,),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mood Timeline',
                      style: TextStyle(
                        color: const Color(0xFF4B5563),
                        fontSize: 8,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    Text(
                      '${(widget.analysisResult.reliability.score * 100).toStringAsFixed(0)}% Reliable',
                      style: TextStyle(
                        color: const Color(0xFF2563EB),
                        fontSize: 9,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  ],
                ),
              SizedBox(height: 18,),

              ],
            ),
          ),

          SizedBox(height: 20),
          RoundButton(
            title: _isGenerating ? "Generating..." : "Generate report",
            onTap: _isGenerating ? () {} : () => _generateReport(),
          ),

          SizedBox(height: 08),
          Text(
            'Estimated wait: 2–4 seconds',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF6B7280),
              fontSize: 11,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 32),
        ],
      ),
    );
  }

  String _formatDuration(String duration) {
    return duration.isEmpty ? '0:00 min' : '$duration min';
  }

  Future<void> _generateReport() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      if (_currentIndex == 0) {
        // PDF Report
        await _exportPDF();
      } else if (_currentIndex == 1) {
        // Share Summary Link
        await _shareSummaryLink();
      } else if (_currentIndex == 2) {
        // Export Raw Data
        await _exportRawData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Future<void> _exportPDF() async {
    try {
      final pdf = pw.Document();

      // Format date
      final analyzedDate = _formatDate(widget.recording.date);

      // Get emotion scores
      final emotions = widget.analysisResult.emotions;
      final primaryEmotion = widget.analysisResult.primaryEmotion;
      final reliability = widget.analysisResult.reliability;
      final keyInsights = widget.analysisResult.analysis['key_insights'] as List<dynamic>? ?? [];
      final tone = widget.analysisResult.analysis['tone'] as String? ?? 'N/A';

      // Build PDF content
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return [
              // Header
              pw.Header(
                level: 0,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Voice Analysis Report',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      widget.recording.title,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Analyzed: $analyzedDate',
                      style: pw.TextStyle(fontSize: 12),
                    ),
                    pw.Text(
                      'Duration: ${_formatDuration(widget.recording.duration)}',
                      style: pw.TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // Summary Section
              pw.Header(
                level: 1,
                child: pw.Text('Summary'),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'Primary Emotion',
                          style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          primaryEmotion,
                          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      children: [
                        pw.Text(
                          'Reliability',
                          style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          '${reliability.level} (${(reliability.score * 100).toStringAsFixed(0)}%)',
                          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 20),

              // Tone
              pw.Header(
                level: 1,
                child: pw.Text('Overall Tone'),
              ),
              pw.SizedBox(height: 8),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  tone,
                  style: pw.TextStyle(fontSize: 12),
                ),
              ),
              pw.SizedBox(height: 20),

              // Emotion Scores
              pw.Header(
                level: 1,
                child: pw.Text('Emotion Breakdown'),
              ),
              pw.SizedBox(height: 10),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Emotion', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('Score', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      ),
                    ],
                  ),
                  ...emotions.entries.map((entry) => pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(entry.key),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text('${(entry.value * 100).toStringAsFixed(1)}%'),
                      ),
                    ],
                  )),
                ],
              ),
              pw.SizedBox(height: 20),

              // Key Insights
              if (keyInsights.isNotEmpty) ...[
                pw.Header(
                  level: 1,
                  child: pw.Text('Key Insights'),
                ),
                pw.SizedBox(height: 10),
                ...keyInsights.asMap().entries.map((entry) {
                  final index = entry.key + 1;
                  final insight = entry.value is String ? entry.value : entry.value.toString();
                  return pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 12),
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Container(
                          width: 24,
                          height: 24,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.blue700,
                            shape: pw.BoxShape.circle,
                          ),
                          child: pw.Center(
                            child: pw.Text(
                              '$index',
                              style: pw.TextStyle(
                                color: PdfColors.white,
                                fontSize: 12,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        pw.SizedBox(width: 12),
                        pw.Expanded(
                          child: pw.Text(
                            insight,
                            style: pw.TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                pw.SizedBox(height: 20),
              ],

              // Footer
              pw.Divider(),
              pw.SizedBox(height: 10),
              pw.Text(
                'Generated by Voxofide on ${DateFormat('MMM dd, yyyy').format(DateTime.now())}',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey600,
                ),
                textAlign: pw.TextAlign.center,
              ),
            ];
          },
        ),
      );

      // Try to use printing plugin first, fallback to file sharing
      try {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => pdf.save(),
        );
      } catch (e) {
        debugPrint('Printing plugin error: $e, falling back to file share');
        // Fallback: Save PDF to file and share it
        await _saveAndSharePDF(pdf);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF exported successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error exporting PDF: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveAndSharePDF(pw.Document pdf) async {
    try {
      // Get the temporary directory
      final directory = await getTemporaryDirectory();
      
      // Create a unique filename
      final fileName = 'Voice_Analysis_${widget.recording.title.replaceAll(RegExp(r'[^\w\s-]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final filePath = '${directory.path}/$fileName';
      
      // Save the PDF to file
      final file = File(filePath);
      await file.writeAsBytes(await pdf.save());
      
      // Share the PDF file
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Voice Analysis Report - ${widget.recording.title}',
        text: 'Voice Analysis Report for ${widget.recording.title}',
      );
    } catch (e) {
      debugPrint('Error saving/sharing PDF: $e');
      rethrow;
    }
  }

  Future<void> _shareSummaryLink() async {
    try {
      // Create a formatted text summary
      final analyzedDate = _formatDate(widget.recording.date);
      final emotions = widget.analysisResult.emotions;
      final primaryEmotion = widget.analysisResult.primaryEmotion;
      final reliability = widget.analysisResult.reliability;
      final keyInsights = widget.analysisResult.analysis['key_insights'] as List<dynamic>? ?? [];
      final tone = widget.analysisResult.analysis['tone'] as String? ?? 'N/A';

      final buffer = StringBuffer();
      buffer.writeln('🎙️ Voice Analysis Report');
      buffer.writeln('═══════════════════════════════════════');
      buffer.writeln('');
      buffer.writeln('📁 Recording: ${widget.recording.title}');
      buffer.writeln('📅 Analyzed: $analyzedDate');
      buffer.writeln('⏱️  Duration: ${_formatDuration(widget.recording.duration)}');
      buffer.writeln('');
      buffer.writeln('📊 Summary:');
      buffer.writeln('   Primary Emotion: $primaryEmotion');
      buffer.writeln('   Reliability: ${reliability.level} (${(reliability.score * 100).toStringAsFixed(0)}%)');
      buffer.writeln('   Overall Tone: $tone');
      buffer.writeln('');
      
      if (emotions.isNotEmpty) {
        buffer.writeln('😊 Emotion Breakdown:');
        emotions.forEach((emotion, score) {
          final percentage = (score * 100).toStringAsFixed(1);
          buffer.writeln('   • $emotion: $percentage%');
        });
        buffer.writeln('');
      }

      if (keyInsights.isNotEmpty) {
        buffer.writeln('💡 Key Insights:');
        for (int i = 0; i < keyInsights.length; i++) {
          final insight = keyInsights[i] is String ? keyInsights[i] : keyInsights[i].toString();
          buffer.writeln('   ${i + 1}. $insight');
        }
        buffer.writeln('');
      }

      buffer.writeln('═══════════════════════════════════════');
      buffer.writeln('Generated by Voxofide');
      buffer.writeln('Share this summary to discuss with your team!');

      final summaryText = buffer.toString();

      // Share the summary text
      await Share.share(
        summaryText,
        subject: 'Voice Analysis Summary - ${widget.recording.title}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Summary link shared successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error sharing summary link: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing summary: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _exportRawData() async {
    // Show dialog to choose format
    final format = await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Export Raw Data'),
          content: const Text('Choose export format:'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop('csv'),
              child: const Text('CSV'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop('json'),
              child: const Text('JSON'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );

    if (format == null) {
      setState(() {
        _isGenerating = false;
      });
      return;
    }

    try {
      if (format == 'json') {
        await _exportJSON();
      } else if (format == 'csv') {
        await _exportCSV();
      }
    } catch (e) {
      debugPrint('Error exporting raw data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error exporting data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _exportJSON() async {
    try {
      // Create JSON structure
      final jsonData = {
        'recording': {
          'title': widget.recording.title,
          'duration': widget.recording.duration,
          'fileSize': widget.recording.time,
          'date': widget.recording.date,
          'filePath': widget.recording.filePath,
        },
        'analysis': {
          'primaryEmotion': widget.analysisResult.primaryEmotion,
          'reliability': {
            'level': widget.analysisResult.reliability.level,
            'score': widget.analysisResult.reliability.score,
          },
          'emotions': widget.analysisResult.emotions.map((k, v) => MapEntry(k, v)),
          'moodTimeline': widget.analysisResult.moodTimeline,
          'transcription': widget.analysisResult.transcription,
          'tone': widget.analysisResult.analysis['tone'],
          'keyInsights': widget.analysisResult.analysis['key_insights'],
          'duration': widget.analysisResult.duration,
        },
        'generatedAt': DateTime.now().toIso8601String(),
      };

      // Convert to formatted JSON
      const encoder = JsonEncoder.withIndent('  ');
      final jsonString = encoder.convert(jsonData);

      // Save to file
      final directory = await getTemporaryDirectory();
      final fileName = 'Voice_Analysis_Raw_${widget.recording.title.replaceAll(RegExp(r'[^\w\s-]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.json';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsString(jsonString);

      // Share the file
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Voice Analysis Raw Data (JSON) - ${widget.recording.title}',
        text: 'Voice Analysis Raw Data in JSON format',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('JSON data exported successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error exporting JSON: $e');
      rethrow;
    }
  }

  Future<void> _exportCSV() async {
    try {
      final buffer = StringBuffer();
      
      // Header section
      buffer.writeln('Voice Analysis Raw Data');
      buffer.writeln('Recording Title,${widget.recording.title}');
      buffer.writeln('Duration,${widget.recording.duration}');
      buffer.writeln('Date,${widget.recording.date}');
      buffer.writeln('File Size,${widget.recording.time}');
      buffer.writeln('');
      
      // Analysis section
      buffer.writeln('Analysis Summary');
      buffer.writeln('Primary Emotion,${widget.analysisResult.primaryEmotion}');
      buffer.writeln('Reliability Level,${widget.analysisResult.reliability.level}');
      buffer.writeln('Reliability Score,${widget.analysisResult.reliability.score}');
      buffer.writeln('Overall Tone,${widget.analysisResult.analysis['tone'] ?? 'N/A'}');
      buffer.writeln('Duration (seconds),${widget.analysisResult.duration}');
      buffer.writeln('');
      
      // Emotion scores
      buffer.writeln('Emotion Scores');
      buffer.writeln('Emotion,Score');
      widget.analysisResult.emotions.forEach((emotion, score) {
        buffer.writeln('$emotion,$score');
      });
      buffer.writeln('');
      
      // Mood timeline
      buffer.writeln('Mood Timeline');
      buffer.writeln('Index,Value');
      for (int i = 0; i < widget.analysisResult.moodTimeline.length; i++) {
        buffer.writeln('$i,${widget.analysisResult.moodTimeline[i]}');
      }
      buffer.writeln('');
      
      // Key insights
      final keyInsights = widget.analysisResult.analysis['key_insights'] as List<dynamic>? ?? [];
      if (keyInsights.isNotEmpty) {
        buffer.writeln('Key Insights');
        buffer.writeln('Index,Insight');
        for (int i = 0; i < keyInsights.length; i++) {
          final insight = keyInsights[i] is String ? keyInsights[i] : keyInsights[i].toString();
          // Escape commas and quotes in CSV
          final escapedInsight = insight.replaceAll('"', '""');
          buffer.writeln('${i + 1},"$escapedInsight"');
        }
        buffer.writeln('');
      }
      
      // Transcription
      final transcription = widget.analysisResult.transcription ?? '';
      if (transcription.isNotEmpty) {
        buffer.writeln('Transcription');
        buffer.writeln('Text');
        final escapedTranscription = transcription.replaceAll('"', '""');
        buffer.writeln('"$escapedTranscription"');
      }

      final csvString = buffer.toString();

      // Save to file
      final directory = await getTemporaryDirectory();
      final fileName = 'Voice_Analysis_Raw_${widget.recording.title.replaceAll(RegExp(r'[^\w\s-]'), '_')}_${DateTime.now().millisecondsSinceEpoch}.csv';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsString(csvString);

      // Share the file
      await Share.shareXFiles(
        [XFile(filePath)],
        subject: 'Voice Analysis Raw Data (CSV) - ${widget.recording.title}',
        text: 'Voice Analysis Raw Data in CSV format',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('CSV data exported successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error exporting CSV: $e');
      rethrow;
    }
  }
}


class AudiExportModel{
  final String image;
  final String title;
  final String subTitle;
  final String trailing;
  AudiExportModel( {required this.image,required this.title,required this.subTitle,required this.trailing});
}