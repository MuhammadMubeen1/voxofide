import 'package:flutter/material.dart';


class ReusableTextForm extends StatelessWidget {
  final String? Function(String?)? validator;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final Color filledColor;
  final String? hintText;
  final bool? obscureText;
  final bool? enabled;
  final Widget? suffixIcon;
  final Widget? prefixIcon;
  final TextCapitalization? capitalize;
  final int? maxLine;
  final Color? textColor;
  final Color? borderColor;
  final double? borderRadius;
  final Function(String)? onChanged;
  final Function()? onTap;
  final bool? readOnly;


 const ReusableTextForm({
    super.key,
    this.validator,
    this.controller,
    this.keyboardType,
    this.textColor=Colors.black,
    this.capitalize=TextCapitalization.none,
    this.hintText,
    this.suffixIcon,
    this.maxLine=1,
    this.obscureText = false,
    this.enabled = true,
    this.prefixIcon,  this.filledColor =const Color(0xFFF4F7FA),
    this.borderRadius=14,
    this.onChanged,
    this.onTap,
    this.readOnly=false, this.borderColor

  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      minLines: maxLine,
        controller: controller,
        keyboardType: keyboardType,
        onTap: onTap,
        obscureText: obscureText!,
        textCapitalization: capitalize!,
        maxLines: maxLine!,
        onChanged: onChanged,
        readOnly: readOnly!,
        style: TextStyle(color: textColor!),
        decoration: InputDecoration(
          filled: true,
          fillColor: filledColor,
          suffixIcon: suffixIcon,
          prefixIcon: prefixIcon,
          enabled: enabled!,
          hintText: hintText,

          hintStyle: TextStyle(color:  Color(0xFFADAEBC)),

          contentPadding: const EdgeInsets.all(10),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius!),
            borderSide: BorderSide(
              color: Colors.redAccent
            ),
          ),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius!),
            borderSide: BorderSide(
              color: Colors.redAccent
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(borderRadius!),
            borderSide: BorderSide(
              color:  Color(0xF70007AFF),
            )
          ),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(borderRadius!),
              borderSide: BorderSide(
                color:  borderColor??Colors.transparent,
              )
          )
        ),
        // validations
        validator: validator);
  }
}
