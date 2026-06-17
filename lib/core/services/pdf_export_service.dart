import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_listener/domain/entities/entry_entity.dart';
import 'package:my_listener/domain/entities/entry_block.dart';
import 'package:my_listener/data/repositories/attachment_repository_impl.dart';

class PdfExportService {
  static Future<Uint8List> generateBookPdf({
    required List<EntryEntity> entries,
    required String bookTitle,
    required WidgetRef ref,
  }) async {
    final pdf = pw.Document();

    // Load fonts. We will download high-quality Serif fonts (Lora) via PdfGoogleFonts.
    // If offline, we catch the exception and fall back to the built-in Times font.
    pw.Font regularFont;
    pw.Font boldFont;
    pw.Font italicFont;
    pw.Font boldItalicFont;
    pw.Font emojiFont;

    try {
      regularFont = await PdfGoogleFonts.loraRegular();
      boldFont = await PdfGoogleFonts.loraBold();
      italicFont = await PdfGoogleFonts.loraItalic();
      boldItalicFont = await PdfGoogleFonts.loraBoldItalic();
      emojiFont = await PdfGoogleFonts.notoColorEmoji();
    } catch (_) {
      // Fallbacks in case of offline/network failures
      regularFont = pw.Font.times();
      boldFont = pw.Font.timesBold();
      italicFont = pw.Font.timesItalic();
      boldItalicFont = pw.Font.timesBoldItalic();
      emojiFont = pw.Font.helvetica();
    }

    final attachmentRepo = ref.read(attachmentRepositoryProvider);

    // ─── 1. COVER PAGE ───────────────────────────────────────────────────────
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) {
          return pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Container(
                margin: const pw.EdgeInsets.only(top: 40),
                child: pw.Text(
                  'MY LISTENER',
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 16,
                    letterSpacing: 3,
                    color: PdfColors.grey700,
                  ),
                ),
              ),
              pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text(
                    bookTitle,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      font: boldFont,
                      fontSize: 34,
                      color: PdfColors.black,
                      height: 1.2,
                    ),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Container(
                    width: 80,
                    height: 1.5,
                    color: PdfColors.grey400,
                  ),
                ],
              ),
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 40),
                child: pw.Text(
                  'Created on ${DateFormat('MMMM d, y').format(DateTime.now())}',
                  style: pw.TextStyle(
                    font: italicFont,
                    fontSize: 12,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    // ─── 2. TABLE OF CONTENTS ───────────────────────────────────────────────
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(50),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  'Table of Contents',
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 22,
                  ),
                ),
              ),
              pw.SizedBox(height: 40),
              ...entries.asMap().entries.map((item) {
                final index = item.key;
                final entry = item.value;
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 8),
                  child: pw.Row(
                    children: [
                      pw.Text(
                        'Chapter ${index + 1}',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 13,
                          color: PdfColors.black,
                        ),
                      ),
                      pw.SizedBox(width: 14),
                      pw.Expanded(
                        child: pw.Text(
                          entry.displayTitle,
                          maxLines: 1,
                          style: pw.TextStyle(
                            font: fontStyle(index, regularFont, italicFont),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );

    // ─── 3. CHAPTERS FLOW ────────────────────────────────────────────────────
    final List<pw.Widget> contentWidgets = [];

    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];

      if (i > 0) {
        contentWidgets.add(pw.NewPage());
      }

      // Large Centered Chapter Number
      contentWidgets.add(
        pw.Center(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(top: 40, bottom: 8),
            child: pw.Text(
              'CHAPTER ${i + 1}',
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 12,
                letterSpacing: 3,
                color: PdfColors.grey700,
              ),
            ),
          ),
        ),
      );

      // Centered Bold Large Entry Title
      contentWidgets.add(
        pw.Center(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 30),
            child: pw.Text(
              entry.displayTitle,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 24,
                color: PdfColors.black,
                height: 1.25,
              ),
            ),
          ),
        ),
      );

      // Add a separator line
      contentWidgets.add(
        pw.Center(
          child: pw.Container(
            width: 50,
            height: 1,
            color: PdfColors.grey300,
            margin: const pw.EdgeInsets.only(bottom: 30),
          ),
        ),
      );

      // Renders each block sequentially
      for (final block in entry.blocks) {
        if (block is TextBlock) {
          final paragraphs = block.text.split('\n');
          for (final pText in paragraphs) {
            final trimmed = pText.trim();
            if (trimmed.isEmpty) continue;
            contentWidgets.add(_buildTextParagraph(trimmed, regularFont, boldFont, italicFont, boldItalicFont));
          }
        } else if (block is ImageBlock) {
          final path = await attachmentRepo.resolveFilePath(block.fileName);
          final file = File(path);
          if (file.existsSync()) {
            try {
              final bytes = file.readAsBytesSync();
              final image = pw.MemoryImage(bytes);
              
              double width = block.width;
              double height = block.height;
              // Constrain width and height for printable margins
              if (width > 420) {
                final ratio = 420 / width;
                width = 420;
                height = height * ratio;
              }
              if (height > 250) {
                final ratio = 250 / height;
                height = 250;
                width = width * ratio;
              }

              contentWidgets.add(
                pw.Center(
                  child: pw.Container(
                    margin: const pw.EdgeInsets.symmetric(vertical: 14),
                    child: pw.Image(image, width: width, height: height, fit: pw.BoxFit.contain),
                  ),
                ),
              );
            } catch (_) {
              contentWidgets.add(_buildFallbackWidget('[Error loading image attachment]', italicFont));
            }
          } else {
            contentWidgets.add(_buildFallbackWidget('[Missing image attachment]', italicFont));
          }
        } else if (block is DrawingBlock) {
          final path = await attachmentRepo.resolveFilePath(block.fileName);
          final file = File(path);
          if (file.existsSync()) {
            try {
              final bytes = file.readAsBytesSync();
              final image = pw.MemoryImage(bytes);

              double width = block.width;
              double height = block.height;
              if (width > 420) {
                final ratio = 420 / width;
                width = 420;
                height = height * ratio;
              }
              if (height > 250) {
                final ratio = 250 / height;
                height = 250;
                width = width * ratio;
              }

              contentWidgets.add(
                pw.Center(
                  child: pw.Container(
                    margin: const pw.EdgeInsets.symmetric(vertical: 14),
                    child: pw.Image(image, width: width, height: height, fit: pw.BoxFit.contain),
                  ),
                ),
              );
            } catch (_) {
              contentWidgets.add(_buildFallbackWidget('[Error loading drawing]', italicFont));
            }
          } else {
            contentWidgets.add(_buildFallbackWidget('[Missing drawing file]', italicFont));
          }
        } else if (block is StickerBlock) {
          // Render stickers centered at their size within PDF
          contentWidgets.add(
            pw.Center(
              child: pw.Container(
                margin: const pw.EdgeInsets.symmetric(vertical: 10),
                child: pw.Text(
                  block.sticker,
                  style: pw.TextStyle(
                    font: emojiFont,
                    fontSize: block.size * 0.5, // scale emoji size for print
                  ),
                ),
              ),
            ),
          );
        } else if (block is VoiceBlock) {
          // Clean waveform simulator box
          contentWidgets.add(
            pw.Center(
              child: pw.Container(
                margin: const pw.EdgeInsets.symmetric(vertical: 10),
                padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  color: PdfColors.grey100,
                ),
                child: pw.Text(
                  '🎙️ Voice Note (${block.duration}s)',
                  style: pw.TextStyle(
                    font: regularFont,
                    fontSize: 10,
                    color: PdfColors.grey800,
                  ),
                ),
              ),
            ),
          );
        }
      }
    }

    // Add flowing MultiPage for all chapters
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(50),
        header: (context) {
          if (context.pageNumber <= 2) return pw.SizedBox.shrink();
          return pw.Container(
            alignment: pw.Alignment.centerLeft,
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
            ),
            padding: const pw.EdgeInsets.only(bottom: 6),
            margin: const pw.EdgeInsets.only(bottom: 15),
            child: pw.Text(
              bookTitle,
              style: pw.TextStyle(font: italicFont, fontSize: 8.5, color: PdfColors.grey600),
            ),
          );
        },
        footer: (context) {
          if (context.pageNumber <= 1) return pw.SizedBox.shrink();
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 20),
            child: pw.Text(
              '${context.pageNumber}',
              style: pw.TextStyle(font: regularFont, fontSize: 10, color: PdfColors.grey600),
            ),
          );
        },
        build: (context) => contentWidgets,
      ),
    );

    return pdf.save();
  }

  static pw.Font fontStyle(int index, pw.Font regular, pw.Font italic) {
    return regular;
  }

  static pw.Widget _buildFallbackWidget(String text, pw.Font italicFont) {
    return pw.Center(
      child: pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 8),
        child: pw.Text(
          text,
          style: pw.TextStyle(font: italicFont, fontSize: 10, color: PdfColors.grey500),
        ),
      ),
    );
  }

  static pw.Widget _buildTextParagraph(
    String text,
    pw.Font regularFont,
    pw.Font boldFont,
    pw.Font italicFont,
    pw.Font boldItalicFont,
  ) {
    final List<pw.TextSpan> spans = [];

    // Simple markdown parser for **bold** and *italic*
    final regExp = RegExp(r'(\*\*\*.*?\*\*\*|\*\*.*?\*\*|\*.*?\*|__.*?__|_.*?_)');
    final matches = regExp.allMatches(text);

    int lastMatchEnd = 0;

    for (final match in matches) {
      if (match.start > lastMatchEnd) {
        spans.add(
          pw.TextSpan(
            text: text.substring(lastMatchEnd, match.start),
            style: pw.TextStyle(font: regularFont, fontSize: 11.5, lineSpacing: 4),
          ),
        );
      }

      final matchedText = match.group(0)!;
      if (matchedText.startsWith('***') && matchedText.endsWith('***')) {
        spans.add(
          pw.TextSpan(
            text: matchedText.substring(3, matchedText.length - 3),
            style: pw.TextStyle(font: boldItalicFont, fontSize: 11.5, lineSpacing: 4),
          ),
        );
      } else if (matchedText.startsWith('**') && matchedText.endsWith('**')) {
        spans.add(
          pw.TextSpan(
            text: matchedText.substring(2, matchedText.length - 2),
            style: pw.TextStyle(font: boldFont, fontSize: 11.5, lineSpacing: 4),
          ),
        );
      } else if (matchedText.startsWith('*') && matchedText.endsWith('*')) {
        spans.add(
          pw.TextSpan(
            text: matchedText.substring(1, matchedText.length - 1),
            style: pw.TextStyle(font: italicFont, fontSize: 11.5, lineSpacing: 4),
          ),
        );
      } else if (matchedText.startsWith('__') && matchedText.endsWith('__')) {
        spans.add(
          pw.TextSpan(
            text: matchedText.substring(2, matchedText.length - 2),
            style: pw.TextStyle(font: boldFont, fontSize: 11.5, lineSpacing: 4),
          ),
        );
      } else if (matchedText.startsWith('_') && matchedText.endsWith('_')) {
        spans.add(
          pw.TextSpan(
            text: matchedText.substring(1, matchedText.length - 1),
            style: pw.TextStyle(font: italicFont, fontSize: 11.5, lineSpacing: 4),
          ),
        );
      }

      lastMatchEnd = match.end;
    }

    if (lastMatchEnd < text.length) {
      spans.add(
        pw.TextSpan(
          text: text.substring(lastMatchEnd),
          style: pw.TextStyle(font: regularFont, fontSize: 11.5, lineSpacing: 4),
        ),
      );
    }

    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 12),
      child: pw.RichText(
        text: pw.TextSpan(children: spans),
      ),
    );
  }
}
