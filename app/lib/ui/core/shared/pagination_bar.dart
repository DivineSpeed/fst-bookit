import 'package:flutter/material.dart';

/// A reusable pagination bar with first/last arrows and 3 page number buttons.
///
/// Shows the current page and its immediate neighbors (max 3 numbers).
/// The left arrow jumps to page 1, the right arrow jumps to the last page.
///
/// Example for page 4 of 8: `[<<] [3] [4] [5] [>>]`
class PaginationBar extends StatelessWidget {
  const PaginationBar({
    required this.currentPage,
    required this.totalPages,
    required this.onPageSelected,
    super.key,
  });

  /// The currently active page (1-based).
  final int currentPage;

  /// Total number of pages available.
  final int totalPages;

  /// Called when the user taps a page number or arrow.
  final ValueChanged<int> onPageSelected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final safeTotalPages = totalPages < 1 ? 1 : totalPages;
    final safeCurrentPage = currentPage.clamp(1, safeTotalPages);

    // Calculate the 3 visible page numbers centered around currentPage
    int start = (safeCurrentPage - 1).clamp(1, safeTotalPages);
    int end = (safeCurrentPage + 1).clamp(1, safeTotalPages);

    // Ensure we always show 3 numbers when possible
    if (end - start < 2 && safeTotalPages >= 3) {
      if (start == 1) {
        end = 3;
      } else if (end == safeTotalPages) {
        start = safeTotalPages - 2;
      }
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Jump to first page
        IconButton(
          onPressed: safeCurrentPage > 1 ? () => onPageSelected(1) : null,
          icon: const Icon(Icons.first_page),
        ),

        // Page number buttons
        for (int page = start; page <= end; page++)
          _PageButton(
            page: page,
            isSelected: page == safeCurrentPage,
            onTap: () => onPageSelected(page),
            textTheme: textTheme,
            colorScheme: colorScheme,
          ),

        // Jump to last page
        IconButton(
          onPressed: safeCurrentPage < safeTotalPages
              ? () => onPageSelected(safeTotalPages)
              : null,
          icon: const Icon(Icons.last_page),
        ),
      ],
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.page,
    required this.isSelected,
    required this.onTap,
    required this.textTheme,
    required this.colorScheme,
  });

  final int page;
  final bool isSelected;
  final VoidCallback onTap;
  final TextTheme textTheme;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: Material(
        color: isSelected ? colorScheme.primary : Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: isSelected ? null : onTap,
          child: Center(
            child: Text(
              '$page',
              style: textTheme.bodyMedium?.copyWith(
                color: isSelected ? colorScheme.onPrimary : null,
                fontWeight: isSelected ? FontWeight.bold : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
