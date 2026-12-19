import 'dart:async';

import 'package:app/core/constants/theme/colors.dart';
import 'package:app/models/media_metadata.dart';
import 'package:app/presentation/screens/app/gallery/widgets/media_pill.dart';
import 'package:app/presentation/screens/app/gallery/widgets/media_tile.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/radio.dart';
import 'package:app/services/gallery/abstract.service.dart';
import 'package:app/services/gallery/offline.service.dart';
import 'package:app/services/gallery/online.service.dart';
import 'package:app/utils/media.dart';
import 'package:app/utils/notifications.dart';
import 'package:app/utils/strings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:toastification/toastification.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<StatefulWidget> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final GalleryService galleryService = kIsWeb
      ? OnlineGalleryService()
      : OfflineGalleryService();
  final List<(Uri, MediaMetadata)> _files = [];
  StreamSubscription<(Uri, MediaMetadata)>? _sub;
  String _mode = 'all';
  String _selectedExercise = 'any exercise';

  Future<void> _saveAndRefresh(XFile file) async {
    final metadata = MediaMetadata(date: DateTime.now());
    final path = await galleryService.saveMedia(file, metadata);
    if (mounted) {
      _loadGallery();
      await context.push<bool>(
        '/app/gallery/view',
        extra: {'imagePath': path, 'metadata': metadata},
      );
      _loadGallery();
    }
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

  Future<void> handleGallerySync() async {
    if (kIsWeb) return;
    try {
      if (mounted) {
        showNotification(
          context,
          title: 'Syncing in progress...',
          type: ToastificationType.info,
        );
      }
      await (galleryService as OfflineGalleryService).syncMediaToDevice();
      _loadGallery();
      if (mounted) {
        showNotification(
          context,
          title: 'Sync successful!',
          type: ToastificationType.success,
        );
      }
    } catch (error) {
      print(error);
      if (mounted) {
        showNotification(
          context,
          title: 'An error occured, please try again later.',
          type: ToastificationType.error,
        );
      }
    }
  }

  void openLiftFilterMenu(Set<String> exercises) {
    final exerciseOptions = ['any exercise', ...exercises];
    showAppBottomSheet(
      context,
      child: IntrinsicHeight(
        child: Column(
          spacing: 28,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TertiaryHeading(text: 'Select exercise'),
            SizedBox(
              height: 200,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    for (final exercise in exerciseOptions)
                      Radio(
                        label: capitalizeFirstLetter(exercise),
                        value: exercise,
                        groupValue: _selectedExercise,
                        onChanged: (value) {
                          setState(() => _selectedExercise = value);
                          Navigator.of(context).pop();
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _loadGallery() {
    _sub?.cancel();
    _files.clear();
    _sub = galleryService.fetchGallery().listen(
      (f) => setState(() => _files.add(f)),
      onError: (error) {
        print(error);
        if (mounted) {
          showNotification(
            context,
            title: 'An error occured, please try again later.',
          );
        }
      },
    );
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

  DateTime _dateOf(MediaMetadata m) {
    final d = m.date.toLocal();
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
    final groups = <DateTime, List<(Uri, MediaMetadata)>>{};
    final exercises = <String>{};
    for (final item in _files) {
      final isVideo = isVideoFile(item.$1.path);
      final exercise = item.$2.lift;
      if (exercise != null) exercises.add(exercise);
      if (_mode == 'all' ||
          (_mode == 'videos' &&
              isVideo &&
              (_selectedExercise == 'any exercise' ||
                  _selectedExercise == exercise)) ||
          (_mode == 'pictures' && !isVideo)) {
        (groups[_dateOf(item.$2)] ??= []).add(item);
      }
    }
    for (final list in groups.values) {
      list.sort((a, b) => b.$2.date.compareTo(a.$2.date));
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsGeometry.symmetric(
            horizontal: 20,
            vertical: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      MediaPill(
                        active: _mode == 'all',
                        onTap: () => setState(() => _mode = 'all'),
                        child: const Text('All'),
                      ),
                      MediaPill(
                        active: _mode == 'pictures',
                        onTap: () => setState(() => _mode = 'pictures'),
                        child: const Text('Pictures'),
                      ),
                      MediaPill(
                        active: _mode == 'videos',
                        onTap: () => setState(() => _mode = 'videos'),
                        child: const Text('Videos'),
                      ),
                    ],
                  ),
                  Row(
                    spacing: 14,
                    children: [
                      if (!kIsWeb)
                        Clickable(
                          onTap: handleGallerySync,
                          child: Icon(
                            LucideIcons.cloud_sync,
                            color: AppColor.fonts.secondary,
                          ),
                        ),
                      Clickable(
                        onTap: handleAddMedia,
                        child: const Icon(
                          LucideIcons.plus,
                          color: AppColor.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (_mode == 'videos')
                MediaPill(
                  active: true,
                  onTap: () => openLiftFilterMenu(exercises),
                  child: IntrinsicWidth(
                    child: Row(
                      spacing: 8,
                      children: [
                        Text(capitalizeFirstLetter(_selectedExercise)),
                        Icon(
                          LucideIcons.chevron_down,
                          color: AppColor.fonts.primary,
                        ),
                      ],
                    ),
                  ),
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
                      itemBuilder: (context, i) {
                        final (uri, metadata) = groups[d]![i];
                        return MediaTile(
                          key: Key(uri.toString()),
                          uri: uri,
                          metadata: metadata,
                          onModified: _loadGallery,
                        );
                      },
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
