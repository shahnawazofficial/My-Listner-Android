import 'package:flutter/material.dart';

/// The 7 AI assistant actions available to the user
enum AIAction {
  correctGrammar,
  improveWriting,
  rewriteAsStory,
  rewriteAsBookChapter,
  continueWriting,
  generateTitle,
  summarizeEntry;

  String get label => switch (this) {
        AIAction.correctGrammar => 'Correct Grammar',
        AIAction.improveWriting => 'Improve Writing',
        AIAction.rewriteAsStory => 'Rewrite As Story',
        AIAction.rewriteAsBookChapter => 'Rewrite As Book Chapter',
        AIAction.continueWriting => 'Continue Writing',
        AIAction.generateTitle => 'Generate Title',
        AIAction.summarizeEntry => 'Summarize Entry',
      };

  String get emoji => switch (this) {
        AIAction.correctGrammar => '✍️',
        AIAction.improveWriting => '✨',
        AIAction.rewriteAsStory => '📖',
        AIAction.rewriteAsBookChapter => '📚',
        AIAction.continueWriting => '➡️',
        AIAction.generateTitle => '💡',
        AIAction.summarizeEntry => '📝',
      };

  String get description => switch (this) {
        AIAction.correctGrammar => 'Fix grammar, spelling & punctuation while preserving your voice',
        AIAction.improveWriting => 'Enhance flow, clarity and expressiveness',
        AIAction.rewriteAsStory => 'Transform into a third-person short story with vivid detail',
        AIAction.rewriteAsBookChapter => 'Craft as a rich, literary book chapter',
        AIAction.continueWriting => 'Add 2–3 paragraphs in your style to continue the entry',
        AIAction.generateTitle => 'Get 5 evocative title options for this entry',
        AIAction.summarizeEntry => 'Produce a concise 2–3 sentence summary',
      };

  Color get color => switch (this) {
        AIAction.correctGrammar => const Color(0xFF06B6D4),
        AIAction.improveWriting => const Color(0xFF6366F1),
        AIAction.rewriteAsStory => const Color(0xFFF97316),
        AIAction.rewriteAsBookChapter => const Color(0xFFEAB308),
        AIAction.continueWriting => const Color(0xFF22C55E),
        AIAction.generateTitle => const Color(0xFFA855F7),
        AIAction.summarizeEntry => const Color(0xFFEC4899),
      };

  IconData get icon => switch (this) {
        AIAction.correctGrammar => Icons.spellcheck_rounded,
        AIAction.improveWriting => Icons.auto_fix_high_rounded,
        AIAction.rewriteAsStory => Icons.menu_book_rounded,
        AIAction.rewriteAsBookChapter => Icons.library_books_rounded,
        AIAction.continueWriting => Icons.arrow_forward_rounded,
        AIAction.generateTitle => Icons.lightbulb_outline_rounded,
        AIAction.summarizeEntry => Icons.summarize_rounded,
      };

  /// Builds the full prompt to send to the AI
  String buildPrompt(String title, String content) {
    final entryText = title.trim().isNotEmpty
        ? 'Title: $title\n\nContent:\n$content'
        : 'Content:\n$content';

    return switch (this) {
      AIAction.correctGrammar =>
        'You are a precise editor. Correct grammar, spelling, and punctuation errors in this diary entry. Keep the author\'s voice, tone, and all original ideas completely intact. Return ONLY the corrected text with no explanations or commentary.\n\n$entryText',
      AIAction.improveWriting =>
        'You are a skilled creative writing editor. Improve the flow, clarity, and expressiveness of this diary entry while preserving the author\'s unique voice and all their original thoughts and experiences. Return ONLY the improved text with no explanations.\n\n$entryText',
      AIAction.rewriteAsStory =>
        'You are a creative fiction writer. Transform this diary entry into an engaging short story written in third person. Add sensory details, vivid descriptions, and narrative flow while keeping all the key events and emotions from the original. Return ONLY the story with no preamble or explanation.\n\n$entryText',
      AIAction.rewriteAsBookChapter =>
        'You are a literary novelist. Rewrite this diary entry as a compelling book chapter with rich prose, scene-setting, character development, and dramatic tension. Write it in third person with a strong narrative voice. Return ONLY the chapter with no preamble.\n\n$entryText',
      AIAction.continueWriting =>
        'You are a creative writer. Continue this diary entry in the same voice, style, and tone as the original author. Add 2–3 more paragraphs that feel natural and authentic. Return ONLY the continuation — not the original text — with no explanations.\n\n$entryText',
      AIAction.generateTitle =>
        'You are a creative writing assistant. Generate 5 compelling, evocative title options for this diary entry. Each title should capture the essence of the entry\'s emotion or theme. Return ONLY the 5 titles, one per line, numbered 1–5, with no other text.\n\n$entryText',
      AIAction.summarizeEntry =>
        'You are a thoughtful assistant. Write a concise 2–3 sentence summary of this diary entry that captures the key events, emotions, and themes. Return ONLY the summary with no preamble.\n\n$entryText',
    };
  }

  /// True when the result is a list of suggestions (Generate Title)
  bool get producesOptions => this == AIAction.generateTitle;
}

/// Which AI backend the user has selected
enum AIProviderType {
  openAI,
  gemini;

  String get label => switch (this) {
        AIProviderType.openAI => 'OpenAI (GPT)',
        AIProviderType.gemini => 'Google Gemini',
      };

  String get subtitle => switch (this) {
        AIProviderType.openAI => 'Requires an OpenAI API key',
        AIProviderType.gemini => 'Requires a Gemini API key',
      };
}
