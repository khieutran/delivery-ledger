import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../auth/login_form.dart';
import '../auth/session_controller.dart';
import '../theme/app_palette.dart';
import 'intro_scene.dart';
import 'paper_tear.dart';

enum _Phase { entering, ready, leaving, opening }

const _wideBreakpoint = 840.0;
const _offscreenShift = 0.8;

/// Trình tự mở đầu: xe vào giữa, nút Đăng nhập, form, xe ra, màn hình bị xé.
class IntroOverlay extends StatefulWidget {
  const IntroOverlay({
    super.key,
    required this.controller,
    required this.title,
    required this.copyright,
    required this.skipEntrance,
    required this.onFinished,
    this.ready = true,
  });

  final SessionController controller;
  final String title;
  final String copyright;

  /// Quay lại từ màn chính thì xe đã đứng sẵn ở giữa.
  final bool skipEntrance;
  final VoidCallback onFinished;

  /// Màn chính đã tải sẵn xong; chưa xong thì đã đăng nhập vẫn đứng ở vòng tải, chưa chạy hoạt ảnh ra.
  final bool ready;

  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay> with TickerProviderStateMixin {
  late final _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final _button = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final _form = AnimationController(vsync: this, duration: const Duration(milliseconds: 280));
  late final _leave = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
  late final _open = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  _Phase _phase = _Phase.entering;
  bool _formVisible = false;
  bool _started = false;

  /// Form đang gửi đăng nhập: form trượt xuống (vẫn giữ trong cây), hiện vòng tải.
  bool _busy = false;

  SessionController get _session => widget.controller;

  bool get _authenticated =>
      _session.status == SessionStatus.signedIn ||
      _session.status == SessionStatus.mustChangePassword;

  bool get _expired => _session.signedOutReason == SignedOutReason.sessionExpired;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onSessionChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      for (final controller in [_enter, _button, _form, _leave, _open]) {
        controller.duration = Duration.zero;
      }
    }
    if (_started) return;
    _started = true;
    if (widget.skipEntrance) {
      _enter.value = 1;
      _phase = _Phase.ready;
      _button.value = 1;
      if (_expired) _showForm();
    } else {
      _runEntrance();
    }
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    for (final controller in [_enter, _button, _form, _leave, _open]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _runEntrance() async {
    await _enter.forward();
    if (!mounted) return;
    setState(() => _phase = _Phase.ready);
    if (_authenticated) {
      if (widget.ready) _runExit();
    } else if (_session.status == SessionStatus.signedOut) {
      _button.forward();
    }
  }

  void _onSessionChanged() {
    if (!mounted || _phase != _Phase.ready) return;
    if (_authenticated) {
      if (widget.ready) _runExit();
    } else if (_session.status == SessionStatus.signedOut && _button.isDismissed) {
      _button.forward();
    }
  }

  @override
  void didUpdateWidget(covariant IntroOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.ready && widget.ready && _phase == _Phase.ready && _authenticated) {
      // Màn chính vừa được dựng cùng khung hình này; chạy hoạt ảnh ra từ khung hình sau để không khựng.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && _phase == _Phase.ready) _runExit();
      });
    }
  }

  void _onBusyChanged(bool busy) {
    setState(() => _busy = busy);
    if (busy) {
      _form.reverse();
    } else {
      _form.forward();
    }
  }

  Future<void> _runExit() async {
    setState(() {
      _phase = _Phase.leaving;
      _busy = false;
    });
    _button.reverse();
    await _form.reverse();
    if (!mounted) return;
    setState(() => _formVisible = false);
    await _leave.forward();
    if (!mounted) return;
    setState(() => _phase = _Phase.opening);
    await _open.forward();
    if (mounted) widget.onFinished();
  }

  void _showForm() {
    setState(() => _formVisible = true);
    _form.forward();
  }

  Future<void> _hideForm() async {
    await _form.reverse();
    if (mounted) setState(() => _formVisible = false);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: PopScope(
        canPop: !_formVisible,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _phase == _Phase.ready && !_busy) _hideForm();
        },
        child: Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: false,
          body: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  const AbsorbPointer(child: SizedBox.expand()),
                  if (_phase == _Phase.opening)
                    _buildPieces(constraints.biggest)
                  else
                    _buildScene(constraints.maxWidth),
                  if (_formVisible) _buildForm(constraints),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildScene(double width) {
    return AnimatedBuilder(
      animation: Listenable.merge([_enter, _button, _leave]),
      builder: (context, _) {
        final entering = Curves.easeOutCubic.transform(_enter.value);
        final leaving = Curves.easeInCubic.transform(_leave.value);
        final shift = (entering - 1) * _offscreenShift + leaving * _offscreenShift;
        final moving = math.max(
          _enter.isAnimating ? 1 - _enter.value : 0.0,
          _leave.isAnimating ? _leave.value : 0.0,
        );
        return IntroScene(
          key: const Key('intro-scene'),
          title: widget.title,
          copyright: widget.copyright,
          bikeShift: shift,
          wheelTurns: entering * 3 + leaving * 3,
          speed: moving,
          buttonOpacity: _button.value,
          onStart: _phase == _Phase.ready && !_formVisible ? _showForm : null,
          loading: _phase == _Phase.ready && (_busy || (_authenticated && !widget.ready)),
        );
      },
    );
  }

  Widget _buildPieces(Size size) {
    final pieces = tearPieces(size);
    final scene = ExcludeSemantics(
      child: IntroScene(title: widget.title, copyright: widget.copyright, showBike: false),
    );
    return AnimatedBuilder(
      animation: _open,
      builder: (context, _) {
        return Stack(
          fit: StackFit.expand,
          children: [
            for (final piece in pieces)
              TearPieceView(piece: piece, size: size, progress: _open.value, child: scene),
          ],
        );
      },
    );
  }

  Widget _buildForm(BoxConstraints constraints) {
    final wide = constraints.maxWidth >= _wideBreakpoint;
    final form = IgnorePointer(
      ignoring: _busy,
      child: LoginForm(
        controller: _session,
        notice: _expired ? sessionExpiredNotice : null,
        onBusyChanged: _onBusyChanged,
      ),
    );
    final curve = CurvedAnimation(parent: _form, curve: Curves.easeOutCubic);

    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: curve,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _busy ? null : _hideForm,
            child: const ColoredBox(color: Color(0x73061B2E)),
          ),
        ),
        if (wide)
          Center(
            child: FadeTransition(
              opacity: curve,
              child: ScaleTransition(
                scale: Tween(begin: 0.96, end: 1.0).animate(curve),
                child: Material(
                  color: AppPalette.surface,
                  borderRadius: BorderRadius.circular(24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 440,
                      maxHeight: constraints.maxHeight - 48,
                    ),
                    child: SingleChildScrollView(padding: const EdgeInsets.all(36), child: form),
                  ),
                ),
              ),
            ),
          )
        else
          Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(curve),
              child: _buildSheet(constraints, form),
            ),
          ),
      ],
    );
  }

  Widget _buildSheet(BoxConstraints constraints, Widget form) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    return Material(
      color: AppPalette.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: constraints.maxHeight - media.padding.top - 24,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + math.max(keyboard, media.padding.bottom)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppPalette.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  form,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
