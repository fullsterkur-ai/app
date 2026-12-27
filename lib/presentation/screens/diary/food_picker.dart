import 'dart:async';

import 'package:app/core/clients/api.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/screens/diary/widgets/selectable_tile.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import 'common.dart';

double? positiveGrams(String text) {
  final n = double.tryParse(text);
  return n != null && n.isFinite && n > 0 ? n : null;
}

double? portionGrams(double remaining, double? per100) =>
    remaining.isFinite &&
        remaining > 0 &&
        per100 != null &&
        per100.isFinite &&
        per100 > 0
    ? remaining * 100 / per100
    : null;

class FoodPicker extends StatefulWidget {
  const FoodPicker({super.key, this.requirement});
  final Entry? requirement;
  @override
  State<FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<FoodPicker> {
  final query = TextEditingController(), amount = TextEditingController();
  final combined = <Entry>[];
  String? category, problem;
  Entry? selected;
  List<Entry> results = [];
  bool loading = false;
  bool showNutritionDetails = false;
  int revision = 0;
  Timer? debounce;
  ApiClient? client;
  DateTime? time;

  @override
  void initState() {
    super.initState();
    query.addListener(_onQueryChanged);
    amount.addListener(_onAmountChanged);
    final initialQ = widget.requirement?['initialQuery'];
    if (initialQ is String && initialQ.trim().isNotEmpty) {
      query.text = initialQ.trim();
    }
    search(initial: true);
  }

  void _onQueryChanged() => search();

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    revision++;
    debounce?.cancel();
    query.removeListener(_onQueryChanged);
    amount.removeListener(_onAmountChanged);
    query.dispose();
    amount.dispose();
    super.dispose();
  }

  void search({bool initial = false}) {
    debounce?.cancel();
    final id = ++revision;
    final q = query.text.trim();
    setState(() {
      results = [];
      problem = null;
      loading = true;
    });
    debounce = Timer(Duration(milliseconds: initial ? 10 : 250), () async {
      try {
        client ??= ApiClient();
        final uri = Uri(
          path: '/environment-nutrition/foods',
          queryParameters: {
            if (q.isNotEmpty) 'q': q,
            if (category != null) 'category': category!,
          },
        );
        final r = await client!.get(uri.toString());
        if (!r.success) throw StateError('search');
        final foods = (r.apiResponseBody['foods'] as List).cast<Entry>();
        if (mounted && id == revision) {
          setState(() {
            results = foods;
            loading = false;
          });
        }
      } catch (_) {
        if (mounted && id == revision) {
          setState(() {
            loading = false;
            if (!initial) {
              problem = 'Could not load foods right now. You can still type any meal above and save its weight.';
            }
          });
        }
      }
    });
  }

  void selectFood(Entry food) {
    setState(() {
      selected = food;
      showNutritionDetails = false;
      final target = widget.requirement;
      double? portion;
      if (target != null &&
          target['nutrient'] != null &&
          target['remaining'] is num) {
        final key = target['nutrient'];
        final logged = combined.fold<double>(
          0,
          (n, row) =>
              n +
              ((row['per100']?[key] as num?) ?? 0) *
                  (row['grams'] as num) /
                  100,
        );
        portion = portionGrams(
          (target['remaining'] as num).toDouble() - logged,
          (food[key] as num?)?.toDouble(),
        );
      }
      amount.text =
          portion?.toStringAsFixed(0) ??
          food['servingGrams']?.toString() ??
          '150';
    });
  }

  Entry? item() {
    final grams = positiveGrams(amount.text);
    return selected == null || grams == null
        ? null
        : {
            'name': selected!['name'],
            'foodId': selected!['id'],
            'source': selected!['source'],
            'grams': grams,
            'per100': {
              for (final key in ['carbs', 'protein', 'fat'])
                key: selected![key],
            },
          };
  }

  String? _familiarServingText(Entry food, double? grams) {
    final servingGrams = food['servingGrams'];
    final servingName = food['servingName'];
    if (grams == null || servingGrams is! num || servingGrams <= 0) return null;
    final units = grams / servingGrams;
    final label = servingName?.toString() ?? 'serving';
    return '≈ ${units.toStringAsFixed(1)} × $label (${servingGrams.toStringAsFixed(0)} g each)';
  }

  @override
  Widget build(BuildContext c) {
    final diary = DiaryScope.of(c),
        grams = positiveGrams(amount.text),
        row = item(),
        food = selected,
        req = widget.requirement;

    return DiaryPage(
      [
        if (req != null && req['nutrient'] != null && req['remaining'] is num)
          Panel([
            Text(
              'Remaining target: ${(req['remaining'] as num).toStringAsFixed(0)} g ${req['nutrient']}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            hint('Select a food below to see a suggested portion.'),
          ]),
        TextInput(
          inputProperties: InputProperties(
            label: 'Search food or meal',
            placeholder: 'Rice, oats, chicken...',
            controller: query,
          ),
          prefix: const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(Icons.search, size: 18, color: AppColor.primary),
          ),
        ),
        if (query.text.trim().isEmpty && selected == null)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in const [
                ('Rice & Curry', 'Rice', LucideIcons.wheat),
                ('Oats & Banana', 'Oats', LucideIcons.croissant),
                ('Chicken & Rice', 'Chicken breast', LucideIcons.drumstick),
                ('Eggs', 'Egg', LucideIcons.egg),
                ('Bread & Toast', 'Bread', LucideIcons.sandwich),
                ('Fruits', 'Fruit', LucideIcons.apple),
              ])
                SelectableTile(
                  label: item.$1,
                  icon: item.$3,
                  selected: false,
                  pill: true,
                  background: AppColor.secondary,
                  onTap: () {
                    query.text = item.$2;
                    search();
                  },
                ),
            ],
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              for (final cat in [
                'Carbohydrates',
                'Protein',
                'Fats',
                'Fruits',
                'Vegetables',
              ])
                SelectableTile(
                  label: cat == 'Carbohydrates' ? 'Carbs' : cat,
                  selected: category == cat,
                  pill: true,
                  background: AppColor.secondary,
                  onTap: () {
                    setState(() => category = category == cat ? null : cat);
                    search();
                  },
                ),
            ],
          ),
        ),
        if (food != null)
          Panel([
            title(food['name']),
            if (_familiarServingText(food, grams) != null)
              hint(_familiarServingText(food, grams)!),
            hint('Choose by cup, plate, or grams'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final unit in [
                  if (food['servingGrams'] is num &&
                      (food['servingGrams'] as num) > 0)
                    (
                      '${food['servingName'] ?? '1 serving'} (${(food['servingGrams'] as num).toStringAsFixed(0)}g)',
                      (food['servingGrams'] as num).toDouble(),
                    ),
                  ('½ Cup (80g)', 80.0),
                  ('1 Cup (160g)', 160.0),
                  ('Small Plate (150g)', 150.0),
                  ('1 Plate (250g)', 250.0),
                  ('Large Plate (350g)', 350.0),
                  ('2 Spoons (40g)', 40.0),
                ])
                  GestureDetector(
                    onTap: () => setState(
                      () => amount.text = unit.$2.toStringAsFixed(0),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: grams != null && (grams - unit.$2).abs() < 1
                            ? AppColor.primary
                            : AppColor.background,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        unit.$1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: grams != null && (grams - unit.$2).abs() < 1
                              ? AppColor.fonts.primary
                              : AppColor.fonts.secondary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Row(
              spacing: 8,
              children: [
                IconButton(
                  onPressed: grams == null
                      ? null
                      : () => setState(
                          () => amount.text = (grams - 10)
                              .clamp(10, double.infinity)
                              .toStringAsFixed(0),
                        ),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Expanded(
                  child: TextInput(
                    inputProperties: InputProperties(
                      label: 'Amount eaten (grams)',
                      controller: amount,
                    ),
                    inputFormatters: [Input.digitsOnlyTextInputFormatter],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(
                    () => amount.text = ((grams ?? 0) + 10).toStringAsFixed(0),
                  ),
                  icon: const Icon(Icons.add_circle, color: AppColor.primary),
                ),
              ],
            ),
            if (grams != null &&
                (food['carbs'] != null ||
                    food['protein'] != null ||
                    food['fat'] != null)) ...[
              GestureDetector(
                onTap: () => setState(
                  () => showNutritionDetails = !showNutritionDetails,
                ),
                child: Text(
                  showNutritionDetails
                      ? 'Hide nutrition details'
                      : 'Show nutrition details',
                  style: TextStyle(
                    color: AppColor.fonts.info,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (showNutritionDetails)
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    if (food['carbs'] != null)
                      hint(
                        'Carbs: ${(grams * (food['carbs'] as num) / 100).toStringAsFixed(1)} g',
                      ),
                    if (food['protein'] != null)
                      hint(
                        'Protein: ${(grams * (food['protein'] as num) / 100).toStringAsFixed(1)} g',
                      ),
                    if (food['fat'] != null)
                      hint(
                        'Fat: ${(grams * (food['fat'] as num) / 100).toStringAsFixed(1)} g',
                      ),
                  ],
                ),
            ],
            Button(
              text: '+ Combine another item',
              variant: ButtonVariant.secondary,
              disabled: row == null,
              onTap: () => setState(() {
                combined.add(row!);
                selected = null;
                query.clear();
                amount.clear();
                search(initial: true);
              }),
            ),
          ]),
        if (combined.isNotEmpty)
          Panel([
            title('Combined meal'),
            for (final e in combined)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(e['name']),
                subtitle: hint('${e['grams']} g'),
                trailing: IconButton(
                  onPressed: () => setState(() => combined.remove(e)),
                  icon: const Icon(Icons.close),
                ),
              ),
          ]),
        Panel([
          hint('When did you eat?'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final preset in const [
                ('Just now', 0),
                ('30m ago', 30),
                ('1 hr ago', 60),
                ('2+ hrs ago', 130),
              ])
                GestureDetector(
                  onTap: () => setState(() {
                    time = preset.$2 == 0
                        ? null
                        : DateTime.now().subtract(Duration(minutes: preset.$2));
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (preset.$2 == 0 && time == null) ||
                              (preset.$2 > 0 &&
                                  time != null &&
                                  (DateTime.now().difference(time!).inMinutes -
                                              preset.$2)
                                          .abs() <=
                                      10)
                          ? AppColor.primary
                          : AppColor.background,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      preset.$1,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color:
                            (preset.$2 == 0 && time == null) ||
                                (preset.$2 > 0 &&
                                    time != null &&
                                    (DateTime.now()
                                                    .difference(time!)
                                                    .inMinutes -
                                                preset.$2)
                                            .abs() <=
                                        10)
                            ? AppColor.fonts.primary
                            : AppColor.fonts.secondary,
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                onTap: () async {
                  final t = await pickTime(c, time ?? DateTime.now());
                  if (t != null && mounted) setState(() => time = t);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.background,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    time == null ? 'Custom time' : clockText(c, time!),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColor.fonts.info,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ]),
        if (query.text.trim().isNotEmpty)
          Button(
            text: 'Log “${query.text.trim()}” by weight',
            variant: ButtonVariant.secondary,
            onTap: () => selectFood({'name': query.text.trim()}),
          ),
        TertiaryHeading(
          text: query.text.trim().isEmpty && category == null
              ? 'Common foods'
              : 'Matching foods',
        ),
        if (loading)
          const LinearProgressIndicator()
        else if (problem != null)
          hint(problem!)
        else if (results.isEmpty)
          hint('No matching food found — tap above to log your custom meal.'),
        if (results.isNotEmpty)
          Panel([
            for (var i = 0; i < results.length; i++) ...[
              link(
                results[i]['name'],
                Icons.restaurant_menu,
                () => selectFood(results[i]),
                subtitle: results[i]['source'],
              ),
              if (i < results.length - 1)
                Divider(
                  color: AppColor.fonts.secondary.withValues(alpha: 0.2),
                  height: 1,
                ),
            ],
          ]),
      ],
      footer: action(
        'I ate this',
        diary.saving ||
                (food != null && row == null) ||
                (row == null && combined.isEmpty)
            ? null
            : () async {
                final now = DateTime.now(), items = [...combined, ?row];
                if (await save(
                      c,
                      () => diary.add('foods', [
                        for (var i = 0; i < items.length; i++)
                          {
                            ...items[i],
                            'id': '${now.microsecondsSinceEpoch}-$i',
                            'time': (time ?? now).toUtc().toIso8601String(),
                          },
                      ]),
                    ) &&
                    c.mounted) {
                  message(c, 'Food recorded');
                  if (c.canPop()) {
                    c.pop();
                  } else {
                    c.go('/app/nutrition');
                  }
                }
              },
      ),
    );
  }
}
