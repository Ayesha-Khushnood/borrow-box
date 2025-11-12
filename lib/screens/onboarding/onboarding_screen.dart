import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/location_service.dart';
import '../../core/constants.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _authService = AuthService();
  final _locationService = LocationService();
  String? _selectedCity;
  String? _selectedArea;
  final Set<String> _selectedCategories = {};
  bool _isLoading = false;
  bool _isLoadingLocation = false;
  List<String> _areas = [];

  @override
  void initState() {
    super.initState();
    _loadUserLocation();
  }

  Future<void> _loadUserLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      final position = await _locationService.getCurrentLocation();
      if (position != null) {
        final address = await _locationService.getAddressFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (address != null && mounted) {
          // Try to extract city from address
          // This is a simple implementation - you might want to improve it
          for (final city in AppConstants.cities) {
            if (address.contains(city)) {
              setState(() {
                _selectedCity = city;
              });
              _loadAreasForCity(city);
              break;
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        final errorMessage = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.orange,
            action: errorMessage.contains('permanently denied') ||
                    errorMessage.contains('denied')
                ? SnackBarAction(
                    label: 'Settings',
                    textColor: Colors.white,
                    onPressed: () async {
                      await _locationService.openLocationSettings();
                    },
                  )
                : null,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
      }
    }
  }

  void _loadAreasForCity(String city) {
    // Mock areas - in production, you'd fetch from a database
    setState(() {
      _areas = _getAreasForCity(city);
      _selectedArea = null;
    });
  }

  List<String> _getAreasForCity(String city) {
    // Mock data - replace with actual data source
    const areasMap = {
      'Karachi': ['Clifton', 'DHA', 'Gulshan', 'PECHS', 'Saddar'],
      'Lahore': ['DHA', 'Gulberg', 'Model Town', 'Johar Town', 'Faisal Town'],
      'Islamabad': ['F-6', 'F-7', 'F-8', 'G-6', 'G-7', 'DHA'],
      'Rawalpindi': ['DHA', 'Bahria Town', 'Gulraiz', 'Saddar'],
      'Faisalabad': ['DHA', 'Gulberg', 'Jinnah Colony'],
      'Multan': ['Cantt', 'Gulgasht', 'Shah Rukn-e-Alam'],
      'Hyderabad': ['Latifabad', 'Qasimabad', 'Hirabad'],
      'Peshawar': ['Hayatabad', 'University Town', 'Cantt'],
      'Quetta': ['Jinnah Town', 'Sariab', 'Brewery Road'],
      'Sialkot': ['Cantt', 'DHA', 'Model Town'],
    };
    return areasMap[city] ?? ['Area 1', 'Area 2', 'Area 3'];
  }

  Future<void> _completeOnboarding() async {
    if (_selectedCity == null || _selectedArea == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your city and area'),
        ),
      );
      return;
    }

    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one favorite category'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        context.go('/login');
        return;
      }

      await _authService.updateUserData(
        user.uid,
        {
          'city': _selectedCity,
          'area': _selectedArea,
          'favoriteCategories': _selectedCategories.toList(),
        },
      );

      if (!mounted) return;

      final userData = await _authService.getUserData(user.uid);
      if (userData != null) {
        final role = userData.role.toString().split('.').last;
        if (role == 'admin' ||
            role == 'moderator' ||
            role == 'support' ||
            role == 'finance') {
          context.go('/admin');
        } else {
          context.go('/home');
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              Icon(
                Icons.location_on_outlined,
                size: 60,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Welcome to BorrowBox!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Let\'s set up your profile to get started',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Text(
                'Location',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedCity,
                decoration: const InputDecoration(
                  labelText: 'City',
                  prefixIcon: Icon(Icons.location_city),
                  border: OutlineInputBorder(),
                ),
                items: AppConstants.cities.map((city) {
                  return DropdownMenuItem(
                    value: city,
                    child: Text(city),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCity = value;
                  });
                  if (value != null) {
                    _loadAreasForCity(value);
                  }
                },
              ),
              const SizedBox(height: 16),
              if (_selectedCity != null) ...[
                DropdownButtonFormField<String>(
                  value: _selectedArea,
                  decoration: const InputDecoration(
                    labelText: 'Area',
                    prefixIcon: Icon(Icons.place),
                    border: OutlineInputBorder(),
                  ),
                  items: _areas.map((area) {
                    return DropdownMenuItem(
                      value: area,
                      child: Text(area),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedArea = value;
                    });
                  },
                ),
                const SizedBox(height: 8),
                if (_isLoadingLocation)
                  const Text(
                    'Detecting your location...',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
              ],
              const SizedBox(height: 32),
              Text(
                'Favorite Categories',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Select categories you\'re interested in',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.categories.map((category) {
                  final isSelected = _selectedCategories.contains(category);
                  return FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedCategories.add(category);
                        } else {
                          _selectedCategories.remove(category);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _isLoading ? null : _completeOnboarding,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Get Started'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

