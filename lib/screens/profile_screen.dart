import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../cv_storage.dart';
import '../services/account_deletion_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _working = false;

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _logout() async {
    setState(() => _working = true);
    try {
      CvStorage.forgetLoaded();
      await FirebaseAuth.instance.signOut();
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } catch (_) {
      _notice('Could not sign out. Try again.');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _confirmDeletion(User user) async {
    var password = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permanently delete your account?'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your account, saved CVs and this device’s account draft will be '
              'deleted. Guest drafts and PDFs already saved outside the app '
              'will not be affected. This can’t be undone.',
            ),
            const SizedBox(height: 16),
            TextField(
              autofocus: true,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Password'),
              onChanged: (value) => password = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, password.isNotEmpty),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _working = true);
    try {
      final result = await AccountDeletionService().delete(user, password);
      password = '';
      if (!mounted) return;
      _notice(
        result == AccountDeletionResult.complete ? 'Account deleted.' : 'Account deleted online, but this device could not clear all of its local account data.',
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    } on FirebaseAuthException catch (error) {
      _notice(switch (error.code) {
        'wrong-password' ||
        'invalid-credential' => 'That password could not be verified.',
        'too-many-requests' =>
          'Too many attempts. Wait a few minutes and try again.',
        _ =>
          'Could not verify the deletion. Check your connection and try again.',
      });
    } catch (_) {
      _notice(
        'Deletion was not confirmed. Try again, or contact support if you can’t sign in.',
      );
    } finally {
      password = '';
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final canDelete =
        AccountDeletionService.enabled &&
        user != null &&
        !user.isAnonymous &&
        user.providerData.any((provider) => provider.providerId == 'password');
    return PopScope(
      canPop: !_working,
      child: Scaffold(
        appBar: AppBar(title: const Text('Account')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                user?.email ?? 'Your account',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
                onPressed: _working ? null : _logout,
              ),
              if (canDelete) ...[
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _working ? null : () => _confirmDeletion(user),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  child: const Text('Delete account'),
                ),
              ],
              if (_working) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
