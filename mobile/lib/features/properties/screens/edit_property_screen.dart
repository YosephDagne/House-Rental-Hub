import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../controllers/property_controller.dart';
import '../models/property.dart';
import '../widgets/property_form.dart';

class EditPropertyScreen extends StatelessWidget {
  final Property property;
  final PropertyController propertyController;

  const EditPropertyScreen({
    super.key,
    required this.property,
    required this.propertyController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: propertyController,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Edit Property'),
          ),
          body: PropertyForm(
            initialProperty: property,
            isEditing: true,
            isSubmitting: propertyController.isSubmitting,
            onSubmit: (data) async {
              final result = await propertyController.updateProperty(property.id, data);
              if (result.isSuccess && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Property updated successfully!'),
                    backgroundColor: AppColors.success,
                  ),
                );
                Navigator.of(context).pop(result.data);
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      propertyController.errorMessage ?? 'Failed to update property',
                    ),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
          ),
        );
      },
    );
  }
}
