import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'students_manage_tab.dart';
import 'students_upload_tab.dart';

class StudentsView extends StatelessWidget {
  /// /students
  static String routeName = '/students';
  const StudentsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.studentsRegistryTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.studentsTabUpload),
              Tab(text: l10n.studentsTabManage),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const StudentsUploadTab(),
            const StudentsManageTab(),
          ],
        ),
      ),
    );
  }
}
