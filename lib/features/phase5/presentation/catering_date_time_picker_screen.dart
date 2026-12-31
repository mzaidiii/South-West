import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../stores/data/models/store_models.dart';
import '../data/models/phase5_models.dart';
import 'providers/phase5_providers.dart';

/// Catering Date & Time Picker screen matching Figma `261:4358`
/// (`Catering - Date & Time Picker`).
/// Uses live `GET /stores/{id}/catering-slots?date=YYYY-MM-DD` (max 30 days ahead).
class CateringDateTimePickerScreen extends ConsumerStatefulWidget {
  const CateringDateTimePickerScreen({
    super.key,
    this.advanceNoticeDays = 7,
  });

  final int advanceNoticeDays;

  @override
  ConsumerState<CateringDateTimePickerScreen> createState() =>
      _CateringDateTimePickerScreenState();
}

class _CateringDateTimePickerScreenState
    extends ConsumerState<CateringDateTimePickerScreen> {
  late final DateTime _earliestDate;
  late final DateTime _latestDate;
  late DateTime _displayedMonth;
  late DateTime _selectedDate;
  TimeSlotModel? _selectedSlot;

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static const _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _earliestDate = today.add(Duration(days: widget.advanceNoticeDays));
    _latestDate = today.add(const Duration(days: 30));
    _selectedDate = _earliestDate;
    _displayedMonth = DateTime(_earliestDate.year, _earliestDate.month);
  }

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  bool _isSelectable(DateTime d) =>
      !d.isBefore(_earliestDate) && !d.isAfter(_latestDate);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final dateKey = _isoDate(_selectedDate);
    final slotsAsync = ref.watch(cateringSlotsProvider(dateKey));
    final firstOfMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month,
      1,
    );
    final daysInMonth = DateUtils.getDaysInMonth(
      _displayedMonth.year,
      _displayedMonth.month,
    );
    final leadingBlanks = firstOfMonth.weekday % 7; // Sunday = 0

    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.2, 0.3],
            colors: [
              AppColors.tileAccentYellow,
              AppColors.brandYellowBg,
              AppColors.surfaceWhite,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 28,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Select date & time',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    // Notice banner
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8DB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF2DF8A)),
                      ),
                      child: Text(
                        'Orders placed today are available starting '
                        '${_shortMonths[_earliestDate.month - 1]} ${_earliestDate.day} '
                        '(${widget.advanceNoticeDays}-day notice)',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brandOliveHeading,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Month nav
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => setState(() {
                            _displayedMonth = DateTime(
                              _displayedMonth.year,
                              _displayedMonth.month - 1,
                            );
                          }),
                          icon: const Icon(
                            Icons.chevron_left,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                        Text(
                          '${_months[_displayedMonth.month - 1]} ${_displayedMonth.year}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() {
                            _displayedMonth = DateTime(
                              _displayedMonth.year,
                              _displayedMonth.month + 1,
                            );
                          }),
                          icon: const Icon(
                            Icons.chevron_right,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                      ],
                    ),

                    // Weekday row
                    Row(
                      children: [
                        for (final wd in _weekdays)
                          Expanded(
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Text(
                                  wd,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.labelVibrantSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),

                    // Calendar grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: leadingBlanks + daysInMonth,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisExtent: 42,
                          ),
                      itemBuilder: (context, index) {
                        if (index < leadingBlanks) {
                          return const SizedBox.shrink();
                        }
                        final day = index - leadingBlanks + 1;
                        final date = DateTime(
                          _displayedMonth.year,
                          _displayedMonth.month,
                          day,
                        );
                        final selectable = _isSelectable(date);
                        final selected = _sameDay(date, _selectedDate);

                        return GestureDetector(
                          onTap: selectable
                              ? () => setState(() {
                                  _selectedDate = date;
                                  _selectedSlot = null;
                                })
                              : null,
                          child: Center(
                            child: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.actionPrimary
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$day',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? Colors.white
                                      : (selectable
                                            ? AppColors.labelPrimary
                                            : AppColors.gray2),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 18),
                    Text(
                      'Available times \u00B7 ${_shortMonths[_selectedDate.month - 1]} ${_selectedDate.day}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),

                    slotsAsync.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.actionPrimary,
                          ),
                        ),
                      ),
                      error: (err, _) => Text(
                        'Could not load slots: $err',
                        style: AppTypography.errorCaption,
                      ),
                      data: (res) {
                        final availableSlots = res.slots
                            .where((s) => s.available)
                            .toList();
                        if (availableSlots.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFDECEC),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              res.closedReason?.isNotEmpty == true
                                  ? res.closedReason!
                                  : 'No catering slots are available on this date. Please pick another day.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFC62828),
                              ),
                            ),
                          );
                        }
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final slot in availableSlots)
                              GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedSlot = slot),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _selectedSlot?.start == slot.start
                                        ? AppColors.actionPrimary
                                        : AppColors.surfaceWhite,
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                    border: Border.all(
                                      color: _selectedSlot?.start == slot.start
                                          ? AppColors.actionPrimary
                                          : AppColors.cardBorder,
                                    ),
                                  ),
                                  child: Text(
                                    slot.start,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _selectedSlot?.start == slot.start
                                          ? Colors.white
                                          : AppColors.labelPrimary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _selectedSlot == null
                            ? null
                            : () => context.pop(
                                CateringScheduleSelection(
                                  date: _selectedDate,
                                  slotStart: _selectedSlot!.start,
                                  slotEnd: _selectedSlot!.end,
                                ),
                              ),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColors.actionPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text(
                          'Confirm date & time',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
