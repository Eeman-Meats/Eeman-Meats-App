import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../core/icons.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/shop.dart';

/// 05 · Sign In
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    final app = AppScope.read(context);
    final success = await app.signIn(_phone.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (success) {
      Navigator.of(context).pushNamedAndRemoveUntil(Routes.shell, (_) => false);
    } else if (app.authError != null) {
      showToast(context, app.authError!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: staggered(stepMs: 55, [
              const AuthHero(),
              const SizedBox(height: 8),
              Text('Welcome back', style: ts(30, w: W.black, ls: -0.8)),
              Text('Sign in to shop meat cuts for your next meal.', style: ts(15, c: AppColors.muted, lh: 22)),
              const SizedBox(height: 4),
              AppTextField(
                icon: AppIcon.phone,
                hint: 'Phone number',
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
              ),
              AppTextField(
                icon: AppIcon.lock,
                hint: 'Password',
                controller: _password,
                obscure: _obscure,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _signIn(),
                trailing: Pressable(
                  onTap: () => setState(() => _obscure = !_obscure),
                  child: Ic(_obscure ? AppIcon.eye : AppIcon.eyeOff, size: 20, color: AppColors.muted),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: Pressable(
                  onTap: () => showToast(context, 'Password recovery will be available soon.'),
                  child: Text(
                    'Forgot password?',
                    style: ts(13, w: W.bold, c: AppColors.leafDark),
                  ),
                ),
              ),
              PrimaryButton(label: 'Sign in', loading: _loading, onTap: _signIn),
              Row(
                children: [
                  const Expanded(child: Divider(color: AppColors.line)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'or continue with',
                      style: ts(13, w: W.medium, c: AppColors.muted),
                    ),
                  ),
                  const Expanded(child: Divider(color: AppColors.line)),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlineButton(
                      label: 'Phone',
                      icon: AppIcon.phone,
                      onTap: () => showToast(context, 'We sent a code to your phone'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlineButton(
                      label: 'Guest',
                      icon: AppIcon.user,
                      onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(Routes.shell, (_) => false),
                    ),
                  ),
                ],
              ),
              Pressable(
                onTap: () => Navigator.of(context).pushReplacementNamed(Routes.signUp),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Center(
                    child: Text.rich(
                      TextSpan(
                        text: 'New to Eeman Meats? ',
                        children: [
                          TextSpan(
                            text: 'Create account',
                            style: ts(14, w: W.bold, c: AppColors.leafDark),
                          ),
                        ],
                      ),
                      style: ts(14, w: W.medium, c: AppColors.muted),
                    ),
                  ),
                ),
              ),
            ]).expand((w) => [w, const SizedBox(height: 14)]).toList(),
          ),
        ),
      ),
    );
  }
}

/// Dark produce banner at the top of Sign In.
class AuthHero extends StatelessWidget {
  const AuthHero({super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Container(
        height: 176,
        color: AppColors.forest,
        child: LayoutBuilder(
          builder: (context, c) {
            final k = c.maxWidth / 342;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 160 * k,
                  top: -60,
                  child: Dot(size: 240, color: AppColors.lime.withValues(alpha: 0.1)),
                ),
                Positioned(left: -40, top: 90, child: Dot(size: 150, color: AppColors.leaf.withValues(alpha: 0.18))),
                const Positioned(left: 22, top: 22, child: EemanMeatsLogo(size: 30)),
                Positioned(
                  right: 18,
                  bottom: 12,
                  child: Container(
                    width: 150,
                    height: 106,
                    decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(20)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: ColorFiltered(
                        colorFilter: logoBlueFilter,
                        child: Image.asset('assets/brand/eeman_cyan_wordmark.jpg', fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
