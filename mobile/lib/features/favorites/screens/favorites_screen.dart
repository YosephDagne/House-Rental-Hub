import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../properties/controllers/property_controller.dart';
import '../../properties/models/property.dart';
import '../../properties/screens/property_details_screen.dart';
import '../../properties/widgets/property_card.dart';
import '../services/favorite_service.dart';

class FavoritesScreen extends StatefulWidget {
  final AuthController authController;
  final PropertyController propertyController;
  final FavoriteService? favoriteService;

  const FavoritesScreen({
    super.key,
    required this.authController,
    required this.propertyController,
    this.favoriteService,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late final FavoriteService _favoriteService;
  List<Property> _favorites = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _favoriteService = widget.favoriteService ?? FavoriteService();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final res = await _favoriteService.getFavorites();
    if (!mounted) return;

    if (res.isSuccess) {
      setState(() {
        _favorites = res.data ?? [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res.error ?? 'Failed to load saved properties';
        _isLoading = false;
      });
    }
  }

  Future<void> _removeFavorite(String propertyId) async {
    final res = await _favoriteService.removeFavorite(propertyId);
    if (res.isSuccess && mounted) {
      setState(() {
        _favorites.removeWhere((p) => p.id == propertyId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Removed from favorites'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Properties', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppColors.error)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadFavorites, child: const Text('Retry')),
                    ],
                  ),
                )
              : _favorites.isEmpty
                  ? RefreshIndicator(
                      onRefresh: _loadFavorites,
                      child: ListView(
                        children: [
                          SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.favorite_border_rounded,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'No saved properties yet',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 40),
                                  child: Text(
                                    'Tap the heart icon on any house for rent or sale to bookmark it here for quick access.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadFavorites,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _favorites.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final property = _favorites[index];
                          return Stack(
                            children: [
                              PropertyCard(
                                property: property,
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => PropertyDetailsScreen(
                                        property: property,
                                        propertyController: widget.propertyController,
                                        authController: widget.authController,
                                      ),
                                    ),
                                  );
                                  _loadFavorites();
                                },
                              ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withAlpha(40),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.favorite, color: Colors.red),
                                    tooltip: 'Remove from Saved',
                                    onPressed: () => _removeFavorite(property.id),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
    );
  }
}
