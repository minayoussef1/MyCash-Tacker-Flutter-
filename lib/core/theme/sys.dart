import 'package:flutter/material.dart';

/// (518) ألوان النظام بأسماء أبل — المرجع الوحيد لأي لون في التطبيق.
///
/// القاعدة: أي لون قريب من دول بيتحوّل ليهم، مهما كان الفرق. اللي مش لون نظام
/// (ألوان التصنيفات وسلاسل التقارير) بيروح `tints.dart` زي ما هو.
///
/// الأسماء والقيم من قايمة أبل نفسها (light / dark). الدرجة الغامقة بتتقرا
/// من [dark] لما الثيم غامق، والفاتحة من [light].
abstract final class Sys {
  // دلالي
  static const incomeLight = Color(0xFF34C759);
  static const incomeDark = Color(0xFF30D158);
  static const expenseLight = Color(0xFFFF3B30);
  static const expenseDark = Color(0xFFFF453A);
  static const warningLight = Color(0xFFFF9500);
  static const warningDark = Color(0xFFFF9F0A);

  // تمييز
  static const blueLight = Color(0xFF007AFF);
  static const blueDark = Color(0xFF0A84FF);
  static const purpleLight = Color(0xFFAF52DE);
  static const purpleDark = Color(0xFFBF5AF2);
  static const indigoLight = Color(0xFF5856D6);
  static const indigoDark = Color(0xFF5E5CE6);
  static const tealLight = Color(0xFF30B0C7);
  static const tealDark = Color(0xFF64D2FF);
  static const pinkLight = Color(0xFFFF2D55);
  static const pinkDark = Color(0xFFFF375F);
  static const yellowLight = Color(0xFFFFCC00);
  static const yellowDark = Color(0xFFFFD60A);

  // نصوص
  static const labelLight = Color(0xFF000000);
  static const labelDark = Color(0xFFFFFFFF);
  static const labelSecondaryLight = Color(0x993C3C43);
  static const labelSecondaryDark = Color(0x99EBEBF5);
  static const labelTertiaryLight = Color(0x4D3C3C43);
  static const labelTertiaryDark = Color(0x4DEBEBF5);
  static const placeholderLight = Color(0x4D3C3C43);
  static const placeholderDark = Color(0x4DEBEBF5);

  // فواصل
  static const separatorLight = Color(0x4A3C3C43);
  static const separatorDark = Color(0x99545458);
  static const separatorOpaqueLight = Color(0xFFC6C6C8);
  static const separatorOpaqueDark = Color(0xFF38383A);

  // تعبئات
  static const fillLight = Color(0x33787880);
  static const fillDark = Color(0x5C787880);
  static const fillSecondaryLight = Color(0x29787880);
  static const fillSecondaryDark = Color(0x52787880);
  static const fillTertiaryLight = Color(0x1F767680);
  static const fillTertiaryDark = Color(0x3D767680);

  // خلفيات
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF000000);
  static const surfaceGroupedLight = Color(0xFFF2F2F7);
  static const surfaceGroupedDark = Color(0xFF1C1C1E);
  static const surfaceElevatedLight = Color(0xFFFFFFFF);
  static const surfaceElevatedDark = Color(0xFF2C2C2E);

  // رمادي النظام
  static const grayLight = Color(0xFF8E8E93);
  static const grayDark = Color(0xFF8E8E93);
}
