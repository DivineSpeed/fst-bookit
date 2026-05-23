import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/student/student_model.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/shared/left_border_container.dart';
import '../../core/shared/pagination_bar.dart';
import '../view_model/students_view_model.dart';

class StudentsManageTab extends StatefulWidget {
  const StudentsManageTab({super.key});

  @override
  State<StudentsManageTab> createState() => _StudentsManageTabState();
}

class _StudentsManageTabState extends State<StudentsManageTab> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedSection;
  String? _selectedClub;
  _FilterMode _filterMode = _FilterMode.section;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final viewModel = context.read<StudentsViewModel>();
      if (viewModel.students.isEmpty && !viewModel.isLoading) {
        _fetchStudents(viewModel, page: 1);
      }
      viewModel.fetchSections();
      viewModel.fetchClubs();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchStudents(
    StudentsViewModel viewModel, {
    int page = 1,
    String? searchQuery,
  }) {
    final sectionFilter = _filterMode == _FilterMode.section
        ? (_selectedSection ?? '')
        : '';
    final clubFilter = _filterMode == _FilterMode.club
        ? (_selectedClub ?? '')
        : '';

    return viewModel.fetchStudents(
      page: page,
      section: sectionFilter,
      club: clubFilter,
      searchQuery: searchQuery,
    );
  }

  Future<void> _deleteStudent(Student student) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.studentsDeleteStudentTitle),
          content: Text(l10n.studentsDeleteStudentConfirm(student.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.studentsDeleteCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.studentsDeleteConfirm),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final viewModel = context.read<StudentsViewModel>();
    final deleted = await viewModel.deleteStudent(student.id);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? l10n.studentsDeleteStudentSuccess
              : (viewModel.errorMessage ?? l10n.studentsDeleteStudentFailed),
        ),
      ),
    );
  }

  Future<void> _deleteAllStudents() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.studentsDeleteAllTitle),
          content: Text(l10n.studentsDeleteAllConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.studentsDeleteCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.studentsDeleteAllAction),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final viewModel = context.read<StudentsViewModel>();
    final deleted = await viewModel.deleteAllStudents();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? l10n.studentsDeleteAllSuccess
              : (viewModel.errorMessage ?? l10n.studentsDeleteAllFailed),
        ),
      ),
    );
  }

  Future<void> _deleteStudentsBySection(String section) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.studentsDeleteSectionTitle),
          content: Text(
            l10n.studentsDeleteSectionConfirm(section),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.studentsDeleteCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.studentsDeleteSectionAction),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final viewModel = context.read<StudentsViewModel>();
    final deleted = await viewModel.deleteStudentsBySection(section);

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? l10n.studentsDeleteSectionSuccess(section)
              : (viewModel.errorMessage ?? l10n.studentsDeleteSectionFailed),
        ),
      ),
    );
  }

  String _initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) {
      return '?';
    }

    if (words.length == 1) {
      final first = words.first;
      return first.length >= 2
          ? first.substring(0, 2).toUpperCase()
          : first.substring(0, 1).toUpperCase();
    }

    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StudentsViewModel>();
    final l10n = AppLocalizations.of(context)!;
    final students = viewModel.students;
    final sections = viewModel.sections;
    final clubs = viewModel.clubs;
    final isFilteringBySection = _filterMode == _FilterMode.section;
    final selectedFilterLabel = isFilteringBySection
        ? _selectedSection
        : _selectedClub;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SearchBar(
            controller: _searchController,
            hintText: l10n.studentsSearchHint,
            leading: const Icon(Icons.search),
            elevation: WidgetStateProperty.all(2),
            backgroundColor: WidgetStateProperty.all(Colors.grey[100]),
            trailing: [
              IconButton(
                onPressed: () async {
                  final hadText = _searchController.text.trim().isNotEmpty;
                  _searchController.clear();
                  if (!hadText) {
                    return;
                  }
                  await _fetchStudents(viewModel, page: 1, searchQuery: '');
                },
                icon: const Icon(Icons.close),
              ),
            ],
            onSubmitted: (value) async {
              await _fetchStudents(viewModel, page: 1, searchQuery: value);
            },
            onChanged: (value) async {
              if (value.trim().isEmpty &&
                  viewModel.activeSearchQuery.isNotEmpty) {
                await _fetchStudents(viewModel, page: 1, searchQuery: '');
              }
            },
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, right: 4),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<_FilterMode>(
                            value: _filterMode,
                            borderRadius: BorderRadius.circular(8),
                            onChanged: (value) async {
                              if (value == null || value == _filterMode) {
                                return;
                              }
                              setState(() {
                                _filterMode = value;
                                if (value == _FilterMode.section) {
                                  _selectedClub = null;
                                } else {
                                  _selectedSection = null;
                                }
                              });
                              await _fetchStudents(viewModel, page: 1);
                            },
                            items: [
                              DropdownMenuItem(
                                value: _FilterMode.section,
                                child: Text(l10n.studentsFilterSections),
                              ),
                              DropdownMenuItem(
                                value: _FilterMode.club,
                                child: Text(l10n.studentsFilterClubs),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(l10n.studentsFilterAll),
                        selected: selectedFilterLabel == null,
                        onSelected: (_) async {
                          setState(() {
                            _selectedSection = null;
                            _selectedClub = null;
                          });
                          await _fetchStudents(viewModel, page: 1);
                        },
                      ),
                      const SizedBox(width: 8),
                      ..._buildFilterChips(
                        isFilteringBySection ? sections : clubs,
                        isLoading: isFilteringBySection
                            ? viewModel.isLoadingSections
                            : viewModel.isLoadingClubs,
                        selectedValue: selectedFilterLabel,
                        l10n: l10n,
                        onSelected: (value) async {
                          setState(() {
                            if (isFilteringBySection) {
                              _selectedSection = value;
                            } else {
                              _selectedClub = value;
                            }
                          });
                          await _fetchStudents(viewModel, page: 1);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (selectedFilterLabel == null || isFilteringBySection)
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: viewModel.isLoading
                    ? null
                    : () async {
                        if (selectedFilterLabel == null) {
                          await _deleteAllStudents();
                        } else if (isFilteringBySection) {
                          await _deleteStudentsBySection(selectedFilterLabel);
                        }
                      },
                icon: const Icon(Icons.delete_outline),
                label: Text(
                  selectedFilterLabel == null
                      ? l10n.studentsDeleteAllButton
                      : l10n.studentsDeleteSectionButton,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: viewModel.isLoading
                ? const Center(child: CircularProgressIndicator())
                : viewModel.errorMessage != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          viewModel.errorMessage!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          onPressed: () => _fetchStudents(
                            viewModel,
                            page: viewModel.currentPage,
                          ),
                          icon: const Icon(Icons.refresh),
                          label: Text(l10n.studentsRetry),
                        ),
                      ],
                    ),
                  )
                : students.isEmpty
                ? Center(
                    child: Text(l10n.studentsEmpty),
                  )
                : ListView.separated(
                    itemCount: students.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final student = students[index];

                      return LeftBorderContainer(
                        borderColor: Theme.of(context).colorScheme.primary,
                        child: Card(
                          margin: EdgeInsets.zero,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              child: Text(
                                _initials(student.name),
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            title: Text(
                              student.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(student.email),
                                const SizedBox(height: 8),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _studentTag(
                                        text: student.section,
                                        textColor: const Color(0xFF3E5A6D),
                                        backgroundColor: const Color(
                                          0xFFD7E9F2,
                                        ),
                                      ),
                                      if (student.club != null &&
                                          student.club!.trim().isNotEmpty)
                                        const SizedBox(width: 8),
                                      if (student.club != null &&
                                          student.club!.trim().isNotEmpty)
                                        _studentTag(
                                          text: student.club!,
                                          textColor: const Color(0xFF6E3B2A),
                                          backgroundColor: const Color(
                                            0xFFF0B59D,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            trailing: IconButton(
                              tooltip: l10n.studentsDeleteTooltip,
                              onPressed: () => _deleteStudent(student),
                              icon: Icon(
                                Icons.delete_outline,
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            isThreeLine: true,
                          ),
                        ),
                      );
                    },
                  ),
          ),
          PaginationBar(
            currentPage: viewModel.currentPage,
            totalPages: viewModel.totalPages,
            onPageSelected: (page) => _fetchStudents(viewModel, page: page),
          ),
        ],
      ),
    );
  }

  Widget _studentTag({
    required String text,
    required Color textColor,
    required Color backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  List<Widget> _buildFilterChips(
    List<String> values, {
    required bool isLoading,
    required String? selectedValue,
    required AppLocalizations l10n,
    required ValueChanged<String> onSelected,
  }) {
    if (isLoading) {
      return [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(l10n.studentsFilterLoading),
            selected: false,
          ),
        ),
      ];
    }

    if (values.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(l10n.studentsFilterNoData),
            selected: false,
          ),
        ),
      ];
    }

    return values
        .map(
          (value) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(value),
              selected: selectedValue == value,
              onSelected: (_) => onSelected(value),
            ),
          ),
        )
        .toList();
  }
}

enum _FilterMode { section, club }
