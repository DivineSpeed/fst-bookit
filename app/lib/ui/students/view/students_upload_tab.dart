import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fst_book_it/ui/core/shared/left_border_container.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../view_model/students_view_model.dart';

class StudentsUploadTab extends StatefulWidget {
  const StudentsUploadTab({super.key});

  @override
  State<StudentsUploadTab> createState() => _StudentsUploadTabState();
}

class _StudentsUploadTabState extends State<StudentsUploadTab> {
  String? _selectedFilePath;
  String? _selectedFileName;
  bool _isPickingFile = false;
  bool _isUploading = false;

  Future<void> _pickCsvFile() async {
    if (_isPickingFile) {
      return;
    }

    _isPickingFile = true;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );

      final pickedFile = result?.files.single;
      if (!mounted || pickedFile == null) {
        return;
      }

      final name = pickedFile.name;
      final path = pickedFile.path;
      final isCsv = name.toLowerCase().endsWith('.csv');

      if (path == null || !isCsv) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.studentsUploadInvalidCsv,
            ),
          ),
        );
        return;
      }

      setState(() {
        _selectedFilePath = path;
        _selectedFileName = name;
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      if (e.code != 'already_active') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.studentsUploadPickerFailed,
            ),
          ),
        );
      }
    } finally {
      _isPickingFile = false;
    }
  }

  Future<void> _processUpload() async {
    if (_selectedFilePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.studentsUploadSelectFirst,
          ),
        ),
      );
      return;
    }

    setState(() {
      _isUploading = true;
    });

    final viewModel = context.read<StudentsViewModel>();
    final result = await viewModel.uploadStudentsCsv(
      filePath: _selectedFilePath!,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );

    setState(() {
      _isUploading = false;
    });
  }

  void _clearSelectedFile() {
    setState(() {
      _selectedFilePath = null;
      _selectedFileName = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;
    final viewModel = context.watch<StudentsViewModel>();
    final isBusy = _isUploading || viewModel.isLoading;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Text(
            l10n.studentsUploadBulkTitle,
            style: textTheme.bodyMedium,
          ),
          Text(
            l10n.studentsUploadTitle,
            style: textTheme.headlineSmall,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                spacing: 16,
                children: [
                  if (_selectedFileName == null)
                    InkWell(
                      onTap: isBusy ? null : _pickCsvFile,
                      child: CustomPaint(
                        painter: DashedBorderPainter(),
                        child: Container(
                          height: 150,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            spacing: 8,
                            children: [
                              Icon(Icons.cloud_upload, size: 48),
                              Text(
                                l10n.studentsUploadSelectCsv,
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.insert_drive_file_outlined),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _selectedFileName!,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            TextButton(
                              onPressed: isBusy ? null : _pickCsvFile,
                              child: Text(l10n.studentsUploadChange),
                            ),
                            IconButton(
                              tooltip: l10n.studentsUploadRemoveFileTooltip,
                              onPressed: isBusy ? null : _clearSelectedFile,
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Card(
                    child: LeftBorderContainer(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 8,
                          children: [
                            Row(
                              spacing: 8,
                              children: [
                                const Icon(Icons.info_outline, size: 20),
                                Text(
                                  l10n.studentsUploadGuidelinesTitle,
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                            Text(
                              l10n.studentsUploadGuidelinesBody,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: isBusy ? null : _processUpload,
                      label: Text(l10n.studentsUploadProcess),
                      icon: const Icon(Icons.upload_file),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: isBusy ? null : () {},
                      label: Text(
                        l10n.studentsUploadDownloadSample,
                        style: textTheme.labelSmall!.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      icon: const Icon(Icons.file_download_outlined),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final double radius;

  DashedBorderPainter({this.radius = 8});

  @override
  void paint(Canvas canvas, Size size) {
    const dashWidth = 6.0;
    const dashSpace = 8.0;

    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);

    _drawDashedPath(canvas, path, paint, dashWidth, dashSpace);
  }

  void _drawDashedPath(
    Canvas canvas,
    Path path,
    Paint paint,
    double dashWidth,
    double dashSpace,
  ) {
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;

      while (distance < metric.length) {
        final segment = metric.extractPath(
          distance,
          distance + dashWidth,
        );
        canvas.drawPath(segment, paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
