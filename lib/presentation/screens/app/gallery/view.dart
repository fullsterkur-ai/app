import 'dart:io';

import 'package:app/core/clients/api.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/models/media_metadata.dart';
import 'package:app/presentation/screens/settings/widgets/tappable_field.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/image_display.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/numeric_input.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:app/presentation/widgets/video_player.dart';
import 'package:app/services/gallery/abstract.service.dart';
import 'package:app/services/gallery/offline.service.dart';
import 'package:app/services/gallery/online.service.dart';
import 'package:app/utils/datetime.dart';
import 'package:app/utils/media.dart';
import 'package:app/utils/notifications.dart';
import 'package:app/utils/strings.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:toastification/toastification.dart';

final client = ApiClient();

class GalleryViewScreen extends StatefulWidget {
  const GalleryViewScreen({super.key});

  @override
  State<StatefulWidget> createState() => _GalleryViewScreenState();
}

class _GalleryViewScreenState extends State<GalleryViewScreen> {
  final GalleryService galleryService = kIsWeb
      ? OnlineGalleryService()
      : OfflineGalleryService();

  MediaMetadata? _metadata;
  Map<String, String>? _headers;
  bool _actionsEnabled = true;
  bool _uploading = false;
  bool _analyzing = false;

  Future<void> _handleDelete(BuildContext context, String path) async {
    try {
      setState(() => _actionsEnabled = false);
      await galleryService.deleteMedia(path);
      if (context.mounted) context.pop(true);
    } catch (err) {
      print(err);
      if (context.mounted) {
        showNotification(
          context,
          title: 'An error occured, please try again later',
          type: ToastificationType.error,
        );
      }
    } finally {
      setState(() => _actionsEnabled = true);
    }
  }

  Future<MediaMetadata?> _handleUploadToCloud(
    File file,
    MediaMetadata metadata,
  ) async {
    if (kIsWeb) return null;
    if (metadata.url != null) return null;
    if (!mounted) return null;
    try {
      setState(() {
        _actionsEnabled = false;
        _uploading = true;
      });
      showNotification(
        context,
        title: 'Uploading...',
        type: ToastificationType.info,
      );

      final updated = await (galleryService as OfflineGalleryService)
          .uploadToCloud(file, metadata);
      if (!mounted) return null;
      setState(() => _metadata = updated);
      showNotification(
        context,
        title: 'Uploaded to cloud',
        type: ToastificationType.success,
      );

      return updated;
    } catch (error) {
      print(error);
      if (mounted) {
        showNotification(
          context,
          title: 'An error occured, please try again later',
          type: ToastificationType.error,
        );
      }
      return null;
    } finally {
      setState(() {
        _actionsEnabled = true;
        _uploading = false;
      });
    }
  }

  Future<void> _handleAnalysisRequest(File file, MediaMetadata metadata) async {
    setState(() => _analyzing = true);
    final latest = metadata.url == null
        ? await _handleUploadToCloud(file, metadata)
        : metadata;
    setState(() => _analyzing = false);
    if (latest == null) return;
    if (!mounted) return;
    context.push('/app/train/analysis', extra: latest);
  }

  String? getPathFromContext() {
    final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
    final path = extra?['imagePath'] as String?;
    return path;
  }

  MediaMetadata? getMetadataFromContext() {
    final extra = GoRouterState.of(context).extra as Map<String, dynamic>?;
    final path = extra?['metadata'] as MediaMetadata?;
    return path;
  }

  Future<void> handleField(
    String fieldName,
    String fieldType,
    dynamic value, {
    required File file,
  }) async {
    dynamic pending = value;
    final controller = TextEditingController(
      text: (fieldType == 'text' || fieldType == 'number')
          ? (value?.toString() ?? '')
          : '',
    );

    showAppBottomSheet(
      context,
      child: StatefulBuilder(
        builder: (sheetContext, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 32,
          children: [
            Column(
              spacing: 14,
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TertiaryHeading(
                  text: 'Update ${capitalizeFirstLetter(fieldName)}',
                ),
                switch (fieldType) {
                  'text' => TextInput(
                    inputProperties: InputProperties(controller: controller),
                  ),
                  'number' || 'int' => NumericInput(
                    inputProperties: InputProperties(controller: controller),
                  ),
                  'datetime' => SizedBox(
                    height: 200,
                    child: CupertinoDatePicker(
                      initialDateTime: value is DateTime ? value : null,
                      onDateTimeChanged: (value) => pending = value,
                      mode: CupertinoDatePickerMode.date,
                    ),
                  ),

                  String() => throw UnimplementedError(),
                },
              ],
            ),
            Button(
              text: 'Update',
              onTap: () async {
                final newValue = switch (fieldType) {
                  'text' => controller.text,
                  'number' => double.tryParse(controller.text),
                  'int' => num.tryParse(controller.text)?.toInt(),
                  _ => pending,
                };
                try {
                  final updated = await galleryService.updateMediaField(
                    file.uri,
                    fieldName,
                    newValue,
                  );
                  if (!mounted || !sheetContext.mounted) return;
                  setState(() => _metadata = updated);
                  Navigator.of(sheetContext)
                    ..pop(true)
                    ..pop(true);
                } catch (err) {
                  print(err);
                  showNotification(
                    context,
                    title: 'An error occured, please try again later',
                    type: ToastificationType.error,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void showDeleteConfirmation(BuildContext context, String path) {
    showAppBottomSheet(
      context,
      child: IntrinsicHeight(
        child: Column(
          spacing: 14,
          children: [
            TertiaryHeading(text: 'Are you sure to delete this?'),
            Button(
              text: 'Yes, delete.',
              variant: ButtonVariant.danger_primary,
              onTap: () {
                _handleDelete(context, path);
                Navigator.of(context).pop();
              },
            ),
            Button(
              text: 'Cancel',
              variant: ButtonVariant.secondary,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  void openEditMetadataMenu(MediaMetadata metadata, File file) {
    final isVideo = isVideoFile(file.path);

    showAppBottomSheet(
      context,
      child: IntrinsicHeight(
        child: Column(
          spacing: 14,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SecondaryHeading(text: 'Progress picture'),
            TappableField(
              name: 'Date',
              value: formatDate(metadata.date),
              action: () =>
                  handleField('date', 'datetime', metadata.date, file: file),
            ),
            TappableField(
              name: 'Bodyweight',
              value: metadata.bodyWeight?.toString() ?? 'Not set',
              action: () => handleField(
                'bodyWeight',
                'number',
                metadata.bodyWeight ?? 70.0,
                file: file,
              ),
            ),
            if (isVideo) ...[
              TappableField(
                name: 'Exercise',
                value: metadata.lift ?? 'Not set',
                action: () =>
                    handleField('lift', 'text', metadata.lift, file: file),
              ),
              TappableField(
                name: 'Weight',
                value: metadata.weight?.toString() ?? 'Not set',
                action: () => handleField(
                  'weight',
                  'number',
                  metadata.weight,
                  file: file,
                ),
              ),
              TappableField(
                name: 'Reps',
                value: metadata.reps?.toString() ?? 'Not set',
                action: () =>
                    handleField('reps', 'int', metadata.reps, file: file),
              ),
              TappableField(
                name: 'RPE',
                value: metadata.rpe?.toString() ?? 'Not set',
                action: () =>
                    handleField('rpe', 'int', metadata.rpe, file: file),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _initHeaders() async {
    final headers = await client.defaultHeaders;
    if (!mounted) return;
    setState(() => _headers = headers);
  }

  @override
  void initState() {
    super.initState();
    _initHeaders();
  }

  @override
  Widget build(BuildContext context) {
    final path = getPathFromContext();
    final metadata = _metadata ?? getMetadataFromContext();
    if (path == null || metadata == null) {
      return const Text('Invalid invocation');
    }
    final isVideo = isVideoFile(path);

    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final day = weekdays[metadata.date.weekday - 1];

    final captionTitle = !isVideo
        ? 'Progress photo'
        : metadata.lift != null
        ? '$day\'s ${metadata.lift}'
        : '$day\'s workout';

    String fmt(num n) => n % 1 == 0 ? n.toInt().toString() : n.toString();

    final parts = <String>[
      if (isVideo) ...[
        if (metadata.lift != null) metadata.lift!,
        if (metadata.weight != null && metadata.reps != null)
          '${fmt(metadata.weight!)} kg × ${metadata.reps}'
        else if (metadata.weight != null)
          '${fmt(metadata.weight!)} kg'
        else if (metadata.reps != null)
          '${metadata.reps} reps',
        if (metadata.rpe != null) 'RPE ${fmt(metadata.rpe!)}',
      ] else if (metadata.bodyWeight != null)
        '${fmt(metadata.bodyWeight!)} kg',
      'Tap to edit',
    ];

    final captionText = parts.join(' · ');

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: InteractiveViewer(
              maxScale: 5,
              child: SizedBox.expand(
                child: isVideo
                    ? AppVideoPlayer(file: File(path))
                    : _headers == null
                    ? const Center(child: CupertinoActivityIndicator())
                    : ImageDisplay(
                        path: path,
                        fit: BoxFit.contain,
                        headers: _headers,
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Clickable(
                  onTap: () => openEditMetadataMenu(metadata, File(path)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SecondaryHeading(text: captionTitle),
                      Text(
                        captionText,
                        style: TextStyle(color: AppColor.fonts.secondary),
                      ),
                    ],
                  ),
                ),
                Row(
                  spacing: 14,
                  children: [
                    if (isVideo)
                      Clickable(
                        enabled: _actionsEnabled,
                        child: Icon(
                          _analyzing && _uploading
                              ? LucideIcons.hourglass
                              : LucideIcons.scan_eye,
                          color: _actionsEnabled
                              ? AppColor.primary
                              : AppColor.secondary,
                        ),
                        onTap: () =>
                            _handleAnalysisRequest(File(path), metadata),
                      ),
                    Clickable(
                      enabled: _actionsEnabled,
                      child: _uploading
                          ? CircularLoadingWidget(radius: 10)
                          : Icon(
                              metadata.url == null
                                  ? LucideIcons.cloud_upload
                                  : LucideIcons.cloud_check,
                              color: _actionsEnabled
                                  ? AppColor.fonts.secondary
                                  : AppColor.secondary,
                            ),
                      onTap: () => _handleUploadToCloud(File(path), metadata),
                    ),
                    Clickable(
                      enabled: _actionsEnabled,
                      child: Icon(
                        LucideIcons.trash,
                        color: _actionsEnabled
                            ? AppColor.danger
                            : AppColor.secondary,
                      ),
                      onTap: () => showDeleteConfirmation(context, path),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
