import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:app/core/constants/calendar_constants.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';

class MonthYearPicker extends StatefulWidget {
  const MonthYearPicker({super.key, required this.initialDate});

  final DateTime initialDate;

  static Future<DateTime?> show(
    BuildContext context, {
    required DateTime initialDate,
  }) {
    return showGeneralDialog<DateTime>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close month picker',
      barrierColor: const Color(0x99000000),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Center(child: MonthYearPicker(initialDate: initialDate));
      },
    );
  }

  @override
  State<MonthYearPicker> createState() => _MonthYearPickerState();
}

class _MonthYearPickerState extends State<MonthYearPicker> {
  late int _selectedMonth;
  late int _selectedYear;

  @override
  void initState() {
    super.initState();
    _selectedMonth = widget.initialDate.month;
    _selectedYear = widget.initialDate.year;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 320,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Month',
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: AppFont.header.secondary,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Year',
                style: TextStyle(
                  color: AppColor.fonts.secondary,
                  fontSize: AppFont.normal,
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (_selectedYear > 2020) {
                        setState(() => _selectedYear--);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        LucideIcons.chevron_left,
                        color: AppColor.fonts.primary,
                        size: 18,
                      ),
                    ),
                  ),
                  Text(
                    '$_selectedYear',
                    style: TextStyle(
                      color: AppColor.fonts.primary,
                      fontSize: AppFont.normal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      if (_selectedYear < 2035) {
                        setState(() => _selectedYear++);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        LucideIcons.chevron_right,
                        color: AppColor.fonts.primary,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            'Month',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),

          const SizedBox(height: 12),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2,
            ),
            itemCount: 12,
            itemBuilder: (context, index) {
              final month = index + 1;
              final selected = _selectedMonth == month;

              return GestureDetector(
                onTap: () {
                  setState(() => _selectedMonth = month);
                },
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? AppColor.primary : AppColor.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected
                          ? AppColor.primary
                          : AppColor.fonts.secondary,
                    ),
                  ),
                  child: Text(
                    CalendarConstants.months[index].substring(0, 3),
                    style: TextStyle(
                      color: selected
                          ? AppColor.background
                          : AppColor.fonts.primary,
                      fontSize: AppFont.normal,
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              GestureDetector(
                onTap: () {
                  Navigator.of(context)
                      .pop(DateTime(_selectedYear, _selectedMonth, 1));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Apply',
                    style: TextStyle(
                      color: AppColor.background,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
