import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../domain/photo_entity.dart';
import '../bloc/photo_bloc.dart';

/// Displays the patient's photo evolution timeline.
///
/// Shows a chronological grid grouped by [LifecycleStage].
/// Each item shows the date, lifecycle stage label, and weight if available.
/// A "Comparar" button enables side-by-side before/after view.
class PhotoTimelineScreen extends StatefulWidget {
  final String patientId;

  const PhotoTimelineScreen({
    super.key,
    required this.patientId,
  });

  @override
  State<PhotoTimelineScreen> createState() => _PhotoTimelineScreenState();
}

class _PhotoTimelineScreenState extends State<PhotoTimelineScreen> {
  PhotoType _activeFilter = PhotoType.front;
  final Set<String> _selectedForComparison = {};

  @override
  void initState() {
    super.initState();
    context.read<PhotoBloc>().add(
          LoadPhotoTimeline(
            patientId: widget.patientId,
            filterType: _activeFilter,
          ),
        );
  }

  void _changeFilter(PhotoType type) {
    if (_activeFilter == type) return;
    setState(() {
      _activeFilter = type;
      _selectedForComparison.clear();
    });
    context.read<PhotoBloc>().add(
          LoadPhotoTimeline(
            patientId: widget.patientId,
            filterType: type,
          ),
        );
  }

  void _toggleSelection(String photoId) {
    setState(() {
      if (_selectedForComparison.contains(photoId)) {
        _selectedForComparison.remove(photoId);
      } else if (_selectedForComparison.length < 2) {
        _selectedForComparison.add(photoId);
      } else {
        // Replace the oldest selection.
        _selectedForComparison.remove(_selectedForComparison.first);
        _selectedForComparison.add(photoId);
      }
    });
  }

  void _startComparison(BuildContext context) {
    if (_selectedForComparison.length < 2) return;
    final ids = _selectedForComparison.toList();
    context.read<PhotoBloc>().add(SelectPhotosForComparison(
          beforePhotoId: ids[0],
          afterPhotoId: ids[1],
        ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PhotoBloc, PhotoState>(
      listener: (context, state) {
        if (state is PhotoComparisonReady) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => _ComparisonScreen(
                before: state.beforePhoto,
                after: state.afterPhoto,
              ),
            ),
          );
        } else if (state is PhotoError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: const Color(0xFFEF4444),
            ),
          );
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: _buildAppBar(context, state),
          body: _buildBody(context, state),
          floatingActionButton: _buildFab(context, state),
        );
      },
    );
  }

  AppBar _buildAppBar(BuildContext context, PhotoState state) {
    final pendingCount = state is PhotoTimelineLoaded
        ? state.pendingSyncCount
        : 0;

    return AppBar(
      backgroundColor: const Color(0xFF0F172A),
      foregroundColor: Colors.white,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Evolución fotográfica',
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          if (pendingCount > 0)
            Text(
              '$pendingCount sin sincronizar',
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFFF59E0B),
                fontFamily: 'Inter',
              ),
            ),
        ],
      ),
      actions: [
        if (pendingCount > 0)
          IconButton(
            icon: const Icon(Icons.cloud_upload_outlined),
            tooltip: 'Sincronizar ahora',
            onPressed: () => context.read<PhotoBloc>().add(const SyncPhotos()),
          ),
        IconButton(
          icon: const Icon(Icons.add_a_photo_rounded),
          tooltip: 'Nueva foto',
          onPressed: () => Navigator.of(context).pushNamed(
            '/patient/photos/capture',
            arguments: widget.patientId,
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: _buildTypeFilterBar(),
      ),
    );
  }

  Widget _buildTypeFilterBar() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: PhotoType.values.map((type) {
          final isActive = _activeFilter == type;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: GestureDetector(
                onTap: () => _changeFilter(type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFF6366F1)
                        : const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    type.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isActive ? Colors.white : const Color(0xFF64748B),
                      fontFamily: 'Inter',
                      fontWeight:
                          isActive ? FontWeight.w600 : FontWeight.w400,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBody(BuildContext context, PhotoState state) {
    if (state is PhotoLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF6366F1)),
      );
    }

    if (state is PhotoTimelineLoaded) {
      if (state.photos.isEmpty) {
        return _buildEmptyState();
      }
      return _buildPhotoGrid(context, state.photos);
    }

    if (state is PhotoSyncCompleted) {
      return _buildPhotoGrid(context, state.allPhotos);
    }

    return _buildEmptyState();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.photo_library_outlined,
            color: Color(0xFF334155),
            size: 72,
          ),
          const SizedBox(height: 16),
          const Text(
            'Sin fotos todavía',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Captura tu primera foto de ${_activeFilter.label.toLowerCase()}',
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 14,
              fontFamily: 'Inter',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoGrid(BuildContext context, List<PhotoEntity> photos) {
    final grouped = _groupByStage(photos);
    final stages = grouped.keys.toList();

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: stages.length,
      itemBuilder: (context, sectionIndex) {
        final stage = stages[sectionIndex];
        final stagePhotos = grouped[stage]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      stage.label,
                      style: const TextStyle(
                        color: Color(0xFF818CF8),
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${stagePhotos.length} foto${stagePhotos.length != 1 ? 's' : ''}',
                    style: const TextStyle(
                      color: Color(0xFF475569),
                      fontFamily: 'Inter',
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.75,
              ),
              itemCount: stagePhotos.length,
              itemBuilder: (context, index) =>
                  _buildPhotoCard(context, stagePhotos[index]),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPhotoCard(BuildContext context, PhotoEntity photo) {
    final isSelected = _selectedForComparison.contains(photo.id);
    final dateFormat = DateFormat('d MMM yyyy', 'es');

    return GestureDetector(
      onTap: () => _toggleSelection(photo.id),
      onLongPress: () => _showPhotoOptions(context, photo),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6366F1)
                : Colors.transparent,
            width: 2.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Photo.
              Image.file(
                File(photo.filePath),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: const Color(0xFF1E293B),
                  child: const Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: Color(0xFF475569),
                      size: 40,
                    ),
                  ),
                ),
              ),
              // Gradient overlay.
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 90,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black87, Colors.transparent],
                    ),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateFormat.format(photo.takenAt.toLocal()),
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      if (photo.weightKgAtTime != null)
                        Text(
                          '${photo.weightKgAtTime!.toStringAsFixed(1)} kg',
                          style: const TextStyle(
                            color: Color(0xFF818CF8),
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // Sync indicator.
              if (photo.syncStatus == 'pending')
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF59E0B),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              // Selection checkmark.
              if (isSelected)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Color(0xFF6366F1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  FloatingActionButton? _buildFab(BuildContext context, PhotoState state) {
    if (_selectedForComparison.length < 2) return null;

    return FloatingActionButton.extended(
      onPressed: () => _startComparison(context),
      backgroundColor: const Color(0xFF6366F1),
      label: const Text(
        'Comparar',
        style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700),
      ),
      icon: const Icon(Icons.compare_rounded),
    );
  }

  void _showPhotoOptions(BuildContext context, PhotoEntity photo) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFF334155),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
            title: const Text(
              'Eliminar foto',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontFamily: 'Inter',
              ),
            ),
            onTap: () {
              Navigator.of(context).pop();
              _confirmDelete(context, photo);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, PhotoEntity photo) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Eliminar foto',
          style: TextStyle(color: Colors.white, fontFamily: 'Inter'),
        ),
        content: const Text(
          'Esta acción no se puede deshacer. La foto se eliminará de tu dispositivo y del servidor.',
          style: TextStyle(color: Color(0xFF94A3B8), fontFamily: 'Inter'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              context.read<PhotoBloc>().add(
                    DeletePhotoRequested(photoId: photo.id),
                  );
            },
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Color(0xFFEF4444)),
            ),
          ),
        ],
      ),
    );
  }

  Map<LifecycleStage, List<PhotoEntity>> _groupByStage(
      List<PhotoEntity> photos) {
    final Map<LifecycleStage, List<PhotoEntity>> result = {};
    for (final photo in photos) {
      result.putIfAbsent(photo.lifecycleStage, () => []).add(photo);
    }
    return result;
  }
}

// ---------------------------------------------------------------------------
// Before/After comparison screen
// ---------------------------------------------------------------------------

/// Full-screen side-by-side comparison of two photos.
class _ComparisonScreen extends StatelessWidget {
  final PhotoEntity before;
  final PhotoEntity after;

  const _ComparisonScreen({required this.before, required this.after});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('d MMM yy', 'es');
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(
          'Antes / Ahora',
          style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                Expanded(child: _buildSide(context, before, 'Antes')),
                const VerticalDivider(
                    width: 2, color: Color(0xFF6366F1), thickness: 2),
                Expanded(child: _buildSide(context, after, 'Ahora')),
              ],
            ),
          ),
          if (before.weightKgAtTime != null && after.weightKgAtTime != null)
            Container(
              color: const Color(0xFF0F172A),
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.trending_down, color: Color(0xFF22C55E)),
                  const SizedBox(width: 8),
                  Text(
                    'Diferencia: ${(before.weightKgAtTime! - after.weightKgAtTime!).abs().toStringAsFixed(1)} kg',
                    style: const TextStyle(
                      color: Color(0xFF22C55E),
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSide(BuildContext context, PhotoEntity photo, String label) {
    final dateFormat = DateFormat('d MMM yy', 'es');
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(File(photo.filePath), fit: BoxFit.cover),
        Positioned(
          top: 12,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 12,
          left: 0,
          right: 0,
          child: Center(
            child: Column(
              children: [
                Text(
                  dateFormat.format(photo.takenAt.toLocal()),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontFamily: 'Inter',
                    fontSize: 11,
                  ),
                ),
                if (photo.weightKgAtTime != null)
                  Text(
                    '${photo.weightKgAtTime!.toStringAsFixed(1)} kg',
                    style: const TextStyle(
                      color: Color(0xFF818CF8),
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
