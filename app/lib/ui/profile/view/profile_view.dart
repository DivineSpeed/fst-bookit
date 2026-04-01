import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No profile loaded yet.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => viewModel.loadProfile(forceRefresh: true),
                    child: const Text('Load Profile'),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CircleAvatar(
                  radius: 44,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(44),
                    child: Image.network(profile.imageURL),
                  ),
                ),
                const SizedBox(height: 16),
                _ProfileTile(label: 'Name', value: profile.name),
                _ProfileTile(label: 'Email', value: profile.email),
                _ProfileTile(label: 'Role', value: profile.role),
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
