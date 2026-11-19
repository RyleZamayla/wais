import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'money_input_formatter.dart';
import 'money_keypad.dart';

/// Put this once, near the root of the app (inside MaterialApp.builder). While any
/// [MoneyTextField] anywhere in the app has focus, the [MoneyKeypad] is docked at the bottom of the
/// screen, full width and the same size every time, exactly where a system keyboard would be. The
/// app above it shrinks to make room, so screens, dialogs and sheets all behave the same way.
class MoneyKeypadHost extends StatefulWidget {
  const MoneyKeypadHost({super.key, required this.child});
  final Widget child;

  @override
  State<MoneyKeypadHost> createState() => _MoneyKeypadHostState();
}

class _MoneyKeypadHostState extends State<MoneyKeypadHost> {
  final _active = ValueNotifier<TextEditingController?>(null);
  var _disposed = false;

  void _activate(TextEditingController c) {
    if (!_disposed) _active.value = c;
  }

  void _deactivate(TextEditingController c) {
    if (!_disposed && _active.value == c) _active.value = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _active.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _HostScope(
      state: this,
      child: ValueListenableBuilder<TextEditingController?>(
        valueListenable: _active,
        child: widget.child,
        builder: (context, active, child) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The keypad looks after the bottom safe area, so the app above must not add it again.
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: active != null,
                child: child!,
              ),
            ),
            if (active != null)
              MoneyKeypad(
                key: ValueKey(active),
                controller: active,
                onDone: () => FocusManager.instance.primaryFocus?.unfocus(),
              ),
          ],
        ),
      ),
    );
  }
}

class _HostScope extends InheritedWidget {
  const _HostScope({required this.state, required super.child});
  final _MoneyKeypadHostState state;

  @override
  bool updateShouldNotify(_HostScope old) => state != old.state;
}

/// An amount field that is typed with the in-app [MoneyKeypad] instead of the system keyboard, so
/// only digits, ".", + - × ÷ and "=" can be entered, the same on Android and iOS.
///
/// Needs a [MoneyKeypadHost] above it. Without one it falls back to the system number keyboard, and
/// the input formatter still keeps the text valid either way.
class MoneyTextField extends StatefulWidget {
  const MoneyTextField({
    super.key,
    required this.controller,
    this.decoration,
    this.validator,
    this.allowNegative = false,
    this.autofocus = false,
    this.focusNode,
    this.textAlign = TextAlign.start,
    this.style,
  });

  final TextEditingController controller;
  final InputDecoration? decoration;
  final FormFieldValidator<String>? validator;
  final bool allowNegative;
  final bool autofocus;
  final FocusNode? focusNode;
  final TextAlign textAlign;
  final TextStyle? style;

  @override
  State<MoneyTextField> createState() => _MoneyTextFieldState();
}

class _MoneyTextFieldState extends State<MoneyTextField> {
  FocusNode? _ownNode;
  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());
  _MoneyKeypadHostState? _host;

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _host = context.dependOnInheritedWidgetOfExactType<_HostScope>()?.state;
    if (_node.hasFocus) _host?._activate(widget.controller);
  }

  @override
  void didUpdateWidget(MoneyTextField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _ownNode)?.removeListener(_onFocus);
      _node.addListener(_onFocus);
    }
  }

  void _onFocus() {
    if (_node.hasFocus) {
      _host?._activate(widget.controller);
    } else {
      _host?._deactivate(widget.controller);
    }
  }

  @override
  void dispose() {
    _node.removeListener(_onFocus);
    final host = _host;
    final c = widget.controller;
    // Hide the keypad if this field was the one using it, once the tree has finished changing.
    SchedulerBinding.instance.addPostFrameCallback((_) => host?._deactivate(c));
    _ownNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      focusNode: _node,
      autofocus: widget.autofocus,
      keyboardType: _host == null ? moneyKeyboard : moneyKeypadInputType,
      onFieldSubmitted: (_) => resolveAmountFormula(widget.controller),
      inputFormatters: [
        MoneyInputFormatter(allowNegative: widget.allowNegative),
      ],
      textAlign: widget.textAlign,
      style: widget.style,
      decoration: widget.decoration,
      validator: widget.validator,
    );
  }
}
