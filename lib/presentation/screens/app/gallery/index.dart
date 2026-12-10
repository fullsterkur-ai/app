import 'dart:async';
import 'dart:io';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/screens/app/gallery/widgets/media_pill.dart';
import 'package:app/presentation/screens/app/gallery/widgets/media_tile.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/gallery.service.dart';
import 'package:app/utils/media.dart';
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
  String _mode = 'all';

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
      final isVideo = isVideoFile(f.path);
      if (_mode == 'all' ||
          (_mode == 'videos' && isVideo) ||
          (_mode == 'pictures' && !isVideo)) {
        (groups[_dateOf(f)] ??= []).add(f);
      }
    }
    for (final list in groups.values) {
      list.sort(
        (a, b) => b.statSync().modified.compareTo(a.statSync().modified),
      );
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsGeometry.symmetric(
            horizontal: 20,
            vertical: 20,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                spacing: 8,
                children: [
                  MediaPill(
                    text: 'All',
                    active: _mode == 'all',
                    onTap: () => setState(() => _mode = 'all'),
                  ),
                  MediaPill(
                    text: 'Pictures',
                    active: _mode == 'pictures',
                    onTap: () => setState(() => _mode = 'pictures'),
                  ),
                  MediaPill(
                    text: 'Videos',
                    active: _mode == 'videos',
                    onTap: () => setState(() => _mode = 'videos'),
                  ),
                ],
              ),
              Clickable(
                onTap: handleAddMedia,
                child: const Icon(LucideIcons.plus, color: AppColor.primary),
              ),
            ],
          ),
        ),
        Expanded(
          child: CustomScrollView(
            slivers: [
              if (days.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsetsGeometry.symmetric(horizontal: 30),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 14,
                      children: [
                        const Icon(
                          LucideIcons.file_image,
                          color: AppColor.secondary,
                          size: 128,
                        ),
                        SecondaryHeading(text: 'Nothing to see. Yet'),
                        Text(
                          'Your gallery is emptier than the squat rack at 4 a.m.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColor.fonts.secondary),
                        ),
                        IntrinsicWidth(
                          child: Button(
                            text: 'Prove it',
                            prefix: Icon(
                              LucideIcons.camera,
                              color: AppColor.fonts.primary,
                            ),
                            onTap: handleAddMedia,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final d in days) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    sliver: SliverToBoxAdapter(
                      child: TertiaryHeading(text: _label(d)),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverGrid.builder(
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 80,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                          ),
                      itemCount: groups[d]!.length,
                      itemBuilder: (context, i) => MediaTile(
                        fileEntity: groups[d]![i],
                        onDeleted: _loadGallery,
                      ),
                    ),
                  ),
                  const SliverPadding(
                    padding: EdgeInsetsGeometry.only(top: 20),
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}
