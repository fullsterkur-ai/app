import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class PasswordInput extends StatelessWidget {
  const PasswordInput({
    super.key,
    this.inputProperties = const InputProperties(),
    this.inputFormatters,
    this.prefix,
    this.suffix,
  });

  final InputProperties inputProperties;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? prefix;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return Input(
      keyboardType: TextInputType.text,
      inputProperties: inputProperties,
      inputFormatters: inputFormatters,
      prefix: prefix,
      suffix: suffix,
      obscure: true,
    );
  }
}
