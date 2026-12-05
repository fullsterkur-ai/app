import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:flutter/material.dart';

class TrainingStyles {
  // Layout
  static const pagePadding = EdgeInsets.all(20);
  static const sectionGap = 24.0;
  static const itemGap = 12.0;

  // Text
  static final title = TextStyle(
    color: AppColor.fonts.primary,
    fontSize: AppFont.header.secondary,
    fontWeight: FontWeight.bold,
  );

  static final subtitle = TextStyle(
    color: AppColor.fonts.secondary,
    fontSize: AppFont.normal,
  );
  // Containers
  static final cardDecoration = BoxDecoration(
    color: AppColor.background,
    borderRadius: BorderRadius.all(Radius.circular(14)),
    border: Border.fromBorderSide(BorderSide(color: AppColor.secondary)),
  );

  // Form fields
  static final inputDecoration = InputDecoration(
    filled: true,
    fillColor: AppColor.secondary.withOpacity(0.25),
    hintStyle: TextStyle(color: AppColor.fonts.secondary),
    labelStyle: TextStyle(color: AppColor.fonts.secondary),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: AppColor.secondary),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: AppColor.primary),
    ),
  );
}
