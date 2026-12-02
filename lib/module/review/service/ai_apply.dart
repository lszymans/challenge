import '../../../data/review/entity/ai_suggestion.dart';
import '../../../data/review/entity/review_pack.dart';

enum AiPart { ticketThemes, watchOut, agenda }

/// Puts one part of a suggestion into the pack. Applying again replaces the earlier AI text.
ReviewPack applySuggestion(ReviewPack pack, AiSuggestion suggestion, AiPart part) {
  ReviewPack replace(ReviewSectionKind kind, String prefix, List<ReviewItem> added) =>
      pack.copyWith(
        sections: [
          for (final section in pack.sections)
            if (section.kind == kind)
              section.withItems([...section.items.where((i) => !i.id.startsWith(prefix)), ...added])
            else
              section,
        ],
      );

  return switch (part) {
    AiPart.watchOut => pack.copyWith(aiWatchOut: suggestion.watchOut),
    // Internal, and to be checked: Claude has not read any ticket.
    AiPart.ticketThemes => replace(ReviewSectionKind.support, 'support.ai.', [
      for (final (i, theme) in suggestion.ticketThemes.indexed)
        ReviewItem(
          id: 'support.ai.$i',
          text: 'AI draft theme (from counts and categories only): $theme',
          tone: ItemTone.neutral,
          requiresExplicitApproval: true,
        ),
    ]),
    // Off in the deck until the AM switches each one on.
    AiPart.agenda => replace(ReviewSectionKind.agenda, 'agenda.ai.', [
      for (final (i, line) in suggestion.agenda.indexed)
        ReviewItem(
          id: 'agenda.ai.$i',
          text: line,
          tone: ItemTone.neutral,
          audience: Audience.customerOptional,
        ),
    ]),
  };
}
