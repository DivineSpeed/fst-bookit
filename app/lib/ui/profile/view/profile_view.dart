import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../language/view/language_view.dart';
import '../../logout/view/log_out_view.dart';
import '../view_model/profile_view_model.dart';

class ProfileView extends StatefulWidget {
  static const String routeName = '/profile';

  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfileViewModel>().loadProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfileViewModel>();

    if (viewModel.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(viewModel.errorMessage!)));
        viewModel.clearError();
      });
    }

    final profile = viewModel.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            onPressed: viewModel.isLoading
                ? null
                : () => viewModel.loadProfile(forceRefresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: viewModel.isLoading && profile == null
          ? const Center(child: CircularProgressIndicator())
          : profile == null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SizedBox(height: 12),
                const Icon(Icons.person_outline, size: 64),
                const SizedBox(height: 12),
                const Text(
                  'No profile loaded yet.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => viewModel.loadProfile(forceRefresh: true),
                  child: const Text('Load Profile'),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    LanguageSelectorButton(),
                  ],
                ),
                const SizedBox(height: 12),
                const LogOutView(),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundImage: NetworkImage(profile.imageURL),
                        onBackgroundImageError: (_, _) {},
                        child: profile.imageURL.trim().isEmpty
                            ? const Icon(Icons.person, size: 32)
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _ProfileTile(label: 'Name', value: profile.name),
                _ProfileTile(label: 'Email', value: profile.email),
                _ProfileTile(label: 'Role', value: profile.role),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.language),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Language')),
                        const LanguageSelectorButton(),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const LogOutView(),
              ],
            ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(title: Text(label), subtitle: Text(value)),
    );
  }
}
