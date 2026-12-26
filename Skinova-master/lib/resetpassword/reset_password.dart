import 'package:flutter/material.dart';
import 'package:flutter_skinova_/navigation/main_navigation.dart';
import 'package:flutter_skinova_/services/api_service.dart';

class ResetPassword extends StatefulWidget {
  final bool isChangePasswordMode;

  const ResetPassword({
    super.key,
    this.isChangePasswordMode = false,
  });

  @override
  State<ResetPassword> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends State<ResetPassword> {
  final emailcontroller = TextEditingController();
  final tokenController = TextEditingController();
  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final formkey = GlobalKey<FormState>();

  final Color primaryColor = const Color(0xFF451329);
  final Color backgroundColor = const Color(0xFFFAF7F8);

  bool isLoading = false;
  bool showTokenStep = false;
  bool obscureNew = true;

  @override
  void dispose() {
    emailcontroller.dispose();
    tokenController.dispose();
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 9, color: Colors.black54),
      filled: true,
      fillColor: const Color(0xFFF7F2F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFE5DADD)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFE5DADD)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: BorderSide(color: primaryColor),
      ),
    );
  }

  Future<void> _submit() async {
    if (!formkey.currentState!.validate() || isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      if (widget.isChangePasswordMode) {
        final res = await ApiService.changePassword(
          currentPassword: currentPasswordController.text,
          newPassword: newPasswordController.text,
          confirmPassword: confirmPasswordController.text,
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] as String?) ?? "Password updated successfully",
            ),
          ),
        );
        Navigator.pop(context);
        return;
      }

      if (!showTokenStep) {
        final res = await ApiService.forgotPassword(
          email: emailcontroller.text,
        );
        if (!mounted) return;

        final devToken = res['resetToken'] as String?;
        if (devToken != null && devToken.isNotEmpty) {
          tokenController.text = devToken;
        }

        setState(() {
          showTokenStep = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] as String?) ??
                  "Password reset link request submitted successfully!",
            ),
          ),
        );
      } else {
        final res = await ApiService.resetPassword(
          token: tokenController.text,
          newPassword: newPasswordController.text,
          confirmPassword: confirmPasswordController.text,
        );

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (res['message'] as String?) ?? "Password reset successfully",
            ),
          ),
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MainNavigation()),
          (route) => false,
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isChangeMode = widget.isChangePasswordMode;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                height: 30,
                                width: 30,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFE5DDDF),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.arrow_back,
                                  size: 16,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              isChangeMode
                                  ? "Change password"
                                  : "Reset password",
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isChangeMode
                              ? "Update your password"
                              : showTokenStep
                                  ? "Enter reset token"
                                  : "Forgot your password?",
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF191919),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isChangeMode
                              ? "Enter your current password and choose a strong new password (8+ characters)."
                              : showTokenStep
                                  ? "Paste the 15-minute reset token and choose your new password."
                                  : "Enter the email linked to your Skinova account and we'll send a secure reset link.",
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black54,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE5DDDF)),
                          ),
                          child: Form(
                            key: formkey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (isChangeMode) ...[
                                  const Text(
                                    "Current password",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  TextFormField(
                                    controller: currentPasswordController,
                                    obscureText: true,
                                    style: const TextStyle(fontSize: 10),
                                    decoration: _fieldDecoration(
                                      "Enter current password",
                                    ),
                                    validator: (val) =>
                                        (val == null || val.isEmpty)
                                            ? "Enter your current password"
                                            : null,
                                  ),
                                  const SizedBox(height: 10),
                                ] else if (!showTokenStep) ...[
                                  const Text(
                                    "Email address",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  TextFormField(
                                    controller: emailcontroller,
                                    keyboardType: TextInputType.emailAddress,
                                    style: const TextStyle(fontSize: 10),
                                    decoration: _fieldDecoration(
                                      "maya.patel@example.org",
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return "Please enter your email";
                                      }
                                      if (!RegExp(
                                        r'^[^@]+@[^@]+\.[^@]+$',
                                      ).hasMatch(value)) {
                                        return "Enter a valid email address";
                                      }
                                      return null;
                                    },
                                  ),
                                ] else ...[
                                  const Text(
                                    "Reset token",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  TextFormField(
                                    controller: tokenController,
                                    style: const TextStyle(fontSize: 10),
                                    decoration: _fieldDecoration(
                                      "Paste reset token",
                                    ),
                                    validator: (val) =>
                                        (val == null || val.trim().isEmpty)
                                            ? "Reset token is required"
                                            : null,
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                if (isChangeMode || showTokenStep) ...[
                                  const Text(
                                    "New password",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  TextFormField(
                                    controller: newPasswordController,
                                    obscureText: obscureNew,
                                    style: const TextStyle(fontSize: 10),
                                    decoration: _fieldDecoration(
                                      "Minimum 8 characters",
                                    ).copyWith(
                                      suffixIcon: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            obscureNew = !obscureNew;
                                          });
                                        },
                                        icon: Icon(
                                          obscureNew
                                              ? Icons.visibility_off
                                              : Icons.visibility,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                    validator: (val) {
                                      if (val == null || val.length < 8) {
                                        return "Password must contain at least 8 characters";
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    "Confirm new password",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  TextFormField(
                                    controller: confirmPasswordController,
                                    obscureText: obscureNew,
                                    style: const TextStyle(fontSize: 10),
                                    decoration: _fieldDecoration(
                                      "Re-enter new password",
                                    ),
                                    validator: (val) {
                                      if (val != newPasswordController.text) {
                                        return "Passwords do not match";
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  height: 42,
                                  child: ElevatedButton(
                                    onPressed: isLoading ? null : _submit,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    child: isLoading
                                        ? const SizedBox(
                                            height: 18,
                                            width: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            isChangeMode
                                                ? "Update Password"
                                                : showTokenStep
                                                    ? "Reset Password"
                                                    : "Send Reset Link",
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                                if (!isChangeMode) ...[
                                  const SizedBox(height: 8),
                                  Center(
                                    child: TextButton(
                                      onPressed: () {
                                        setState(() {
                                          showTokenStep = !showTokenStep;
                                        });
                                      },
                                      child: Text(
                                        showTokenStep
                                            ? "Request a new reset token"
                                            : "Already have a reset token?",
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: primaryColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                                const Divider(
                                  color: Color(0xFFEAE3E5),
                                  height: 1,
                                ),
                                const SizedBox(height: 10),
                                Center(
                                  child: GestureDetector(
                                    onTap: () => Navigator.pop(context),
                                    child: RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                          fontSize: 9,
                                          color: Colors.black54,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: isChangeMode
                                                ? "Cancel and go "
                                                : "Remembered it? ",
                                          ),
                                          TextSpan(
                                            text: isChangeMode
                                                ? "Back to profile"
                                                : "Back to sign in",
                                            style: TextStyle(
                                              color: primaryColor,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(height: 30),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF7F2F3),
                            border: Border.all(color: const Color(0xFFE5DADD)),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: const Text(
                            "Reset links expire after 15 minutes "
                            "for your account security.",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.black54,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
