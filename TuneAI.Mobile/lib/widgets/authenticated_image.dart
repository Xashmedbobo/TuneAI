import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../services/api_service.dart';
import '../services/auth_storage.dart';

class AuthenticatedImage extends StatefulWidget {
  final String imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final String fallbackLabel;
  final IconData fallbackIcon;

  const AuthenticatedImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.fallbackLabel = 'Vehicle Image',
    this.fallbackIcon = Icons.directions_car_outlined,
  });

  @override
  State<AuthenticatedImage> createState() => _AuthenticatedImageState();
}

class _AuthenticatedImageState extends State<AuthenticatedImage> {
  int _retryKey = 0;
  String? _token;
  bool _isLoadingToken = true;
  bool _didRefreshOnError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resolveToken();
    });
  }

  @override
  void didUpdateWidget(covariant AuthenticatedImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _didRefreshOnError = false;
      _retryKey++;
      _resolveToken();
    }
  }

  Future<void> _resolveToken({bool forceRefresh = false}) async {
    final apiService = context.read<ApiService>();
    if (forceRefresh) {
      final refreshed = await apiService.refreshSession();
      if (refreshed != null) {
        final access = refreshed['accessToken'] as String?;
        if (access != null && access.isNotEmpty) {
          apiService.setAuthToken(access);
        }
      }
    }

    var token = apiService.cachedToken;
    if (token == null || token.isEmpty) {
      token = await AuthStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        apiService.setAuthToken(token);
      }
    }
    if (mounted) {
      setState(() {
        _token = token;
        _isLoadingToken = false;
      });
    }
  }

  Future<void> _retry({bool forceRefresh = false}) async {
    setState(() {
      _isLoadingToken = true;
      _retryKey++;
      if (forceRefresh) _didRefreshOnError = true;
    });
    await _resolveToken(forceRefresh: forceRefresh);
  }

  void _onImageError() {
    if (!_didRefreshOnError) {
      _retry(forceRefresh: true);
      return;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingToken) {
      return _buildLoadingWidget();
    }

    final headers = <String, String>{
      if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
    };

    Widget imageWidget = Image.network(
      widget.imageUrl,
      key: ValueKey('${widget.imageUrl}_$_retryKey'),
      headers: headers,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _buildLoadingWidget(
          progress: progress.expectedTotalBytes != null
              ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
              : null,
        );
      },
      errorBuilder: (context, error, stackTrace) {
        if (!_didRefreshOnError) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _onImageError();
          });
          return _buildLoadingWidget();
        }
        return _buildErrorWidget();
      },
    );

    if (widget.borderRadius != null) {
      imageWidget = ClipRRect(
        borderRadius: widget.borderRadius!,
        child: imageWidget,
      );
    }

    return imageWidget;
  }

  Widget _buildLoadingWidget({double? progress}) {
    return Container(
      width: widget.width,
      height: widget.height,
      color: TuneAITheme.surfaceElevated,
      child: Center(
        child: SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(
            value: progress,
            strokeWidth: 2.5,
            color: TuneAITheme.accentCyan,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      width: widget.width,
      height: widget.height,
      padding: const EdgeInsets.all(12),
      color: TuneAITheme.surfaceElevated,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.fallbackIcon, size: 36, color: TuneAITheme.textSecondary),
            const SizedBox(height: 6),
            Text(
              widget.fallbackLabel,
              textAlign: TextAlign.center,
              style: TextStyle(color: TuneAITheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _retry(forceRefresh: true),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh, size: 14, color: TuneAITheme.accentCyan),
                    const SizedBox(width: 4),
                    Text(
                      context.l10n.retry,
                      style: const TextStyle(color: TuneAITheme.accentCyan, fontSize: 11, fontWeight: FontWeight.bold),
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
}
