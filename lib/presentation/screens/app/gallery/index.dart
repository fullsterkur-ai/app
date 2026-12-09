import 'dart:async';
import 'dart:io';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/screens/app/gallery/widgets/media_tile.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/gallery.service.dart';
import 'package:app/utils/notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:image_picker/image_picker.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<StatefulWidget> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  Future<void> _saveAndRefresh(XFile file) async {
    await saveMediaInGallery(file);
    if (mounted) _loadGallery();
  }

  Future<void> handleCapturePhoto() async {
    final picker = ImagePicker();
    final result = await picker.pickImage(source: ImageSource.camera);
    if (result != null) await _saveAndRefresh(result);
  }

  Future<void> handleRecordVideo() async {
    final picker = ImagePicker();
    final result = await picker.pickVideo(source: ImageSource.camera);
    if (result != null) await _saveAndRefresh(result);
  }

  Future<void> handleBrowseGallery() async {
    final picker = ImagePicker();
    final result = await picker.pickMedia();
    if (result != null) await _saveAndRefresh(result);
  }

  void handleAddMedia() {
    showAppBottomSheet(
      context,
      child: IntrinsicHeight(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            TertiaryHeading(text: 'Add to gallery'),
            if (!kIsWeb) ...[
              Button(
                text: 'Take progress photo',
                variant: ButtonVariant.secondary,
                prefix: Padding(
                  padding: const EdgeInsetsGeometry.symmetric(horizontal: 4),
                  child: Icon(
                    LucideIcons.camera,
                    color: AppColor.fonts.primary,
                  ),
                ),
                alignment: MainAxisAlignment.start,
                onTap: handleCapturePhoto,
              ),
              Button(
                text: 'Record lift',
                variant: ButtonVariant.secondary,
                prefix: Padding(
                  padding: const EdgeInsetsGeometry.symmetric(horizontal: 4),
                  child: Icon(LucideIcons.video, color: AppColor.fonts.primary),
                ),
                alignment: MainAxisAlignment.start,
                onTap: handleRecordVideo,
              ),
            ],
            Button(
              text: 'Browse from device',
              variant: ButtonVariant.secondary,
              prefix: Padding(
                padding: const EdgeInsetsGeometry.symmetric(horizontal: 4),
                child: Icon(LucideIcons.upload, color: AppColor.fonts.primary),
              ),
              alignment: MainAxisAlignment.start,
              onTap: handleBrowseGallery,
            ),
          ],
        ),
      ),
    );
  }

  final List<FileSystemEntity> _files = [];
  StreamSubscription<FileSystemEntity>? _sub;

  void _loadGallery() {
    _sub?.cancel();
    _files.clear();
    _sub = fetchGallery().listen((f) => setState(() => _files.add(f)));
  }

  @override
  void initState() {
    super.initState();
    _loadGallery();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  DateTime _dateOf(FileSystemEntity f) {
    final d = f.statSync().modified;
    return DateTime(d.year, d.month, d.day);
  }

  String _label(DateTime d) {
    final now = DateTime.now();
    if (d == DateTime(now.year, now.month, now.day)) return 'Today';
    if (d == DateTime(now.year, now.month, now.day - 1)) return 'Yesterday';
    const months = [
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
    final year = d.year == now.year ? '' : ', ${d.year}';
    return '${months[d.month - 1]} ${d.day}$year';
  }

  @override
  Widget build(BuildContext context) {
    final groups = <DateTime, List<FileSystemEntity>>{};
    for (final f in _files) {
      (groups[_dateOf(f)] ??= []).add(f);
    }
    for (final list in groups.values) {
      list.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return CustomScrollView(
      slivers: [
        for (final d in days) ...[
          SliverPadding(
            padding: EdgeInsets.fromLTRB(20, d == days.first ? 40 : 20, 20, 10),
            sliver: SliverToBoxAdapter(child: TertiaryHeading(text: _label(d))),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 80,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: groups[d]!.length,
              itemBuilder: (context, i) => MediaTile(
                imagePath: groups[d]![i].path,
                onDeleted: _loadGallery,
              ),
            ),
          ),
        ],
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
          sliver: SliverToBoxAdapter(
            child: Button(text: 'Upload', onTap: handleAddMedia),
          ),
        ),
      ],
    );
  }
}
