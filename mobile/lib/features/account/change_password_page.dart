import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_failure.dart';
import '../../core/ui/toaster.dart';
import '../auth/data/me_provider.dart';
import 'data/account_repository.dart';
import 'widgets/account_widgets.dart';

/// Change Password (website `profile/components/change-password.tsx`, its
/// bottom sheet as a page).
class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Toaster get _toast => ref.read(toasterProvider);

  Future<void> _submit() async {
    if (_busy || _current.text.isEmpty) return;
    if (_new.text.isEmpty || _confirm.text.isEmpty) {
      _toast.error('Please enter and confirm your new password'.tr());
      return;
    }
    if (_new.text != _confirm.text) {
      _toast.error('Passwords do not match'.tr());
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    try {
      await ref
          .read(accountRepositoryProvider)
          .changePassword(_current.text, _new.text);
      if (!mounted) return;
      _current.clear();
      _new.clear();
      _confirm.clear();
      // The profile now has a password (website `patchProfile`).
      ref.invalidate(meProvider);
      _toast.success('Password updated successfully'.tr());
    } on ApiFailure catch (failure) {
      if (!mounted || failure is CancelledFailure) return;
      _toast.error(
        failure.messageWithFallback(
          'Failed to change password Please try again'.tr(),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = !_busy && _current.text.isNotEmpty;
    return AccountScaffold(
      title: 'Change Password'.tr(),
      spacing: 16,
      footer: AccountFooterButton(
        label: _busy ? 'Updating'.tr() : 'Confirm'.tr(),
        onPressed: canSubmit ? _submit : null,
      ),
      children: [
        AccountHint('Enter your current password to change it'.tr()),
        AutofillGroup(
          child: AccountFormCard(
            children: [
              AccountField(
                label: 'Current Password'.tr(),
                child: AccountInput(
                  controller: _current,
                  obscure: true,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              AccountField(
                label: 'New Password'.tr(),
                child: AccountInput(
                  controller: _new,
                  hint: 'Please enter new password'.tr(),
                  obscure: true,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                ),
              ),
              AccountField(
                label: 'Confirm Password'.tr(),
                child: AccountInput(
                  controller: _confirm,
                  hint: 'Confirm Password'.tr(),
                  obscure: true,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onSubmitted: _submit,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
