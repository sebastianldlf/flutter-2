import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_input.dart';

class NewsCreateScreen extends StatefulWidget {
  const NewsCreateScreen({super.key});

  @override
  State<NewsCreateScreen> createState() => _NewsCreateScreenState();
}

class _NewsCreateScreenState extends State<NewsCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _categoryController = TextEditingController();
  final _linkController = TextEditingController();
  final _imageController = TextEditingController();
  final _impactController = TextEditingController();
  List<String> _categories = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    _linkController.dispose();
    _imageController.dispose();
    _impactController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await ApiService().getNewsCategories();
      if (mounted) {
        setState(() {
          _categories = List<String>.from(response.data['categories'] ?? []);
        });
      }
    } catch (e) {
      // Error handling
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await ApiService().createNews(
        title: _titleController.text.trim(),
        category: _categoryController.text.trim(),
        link: _linkController.text.trim(),
        image: _imageController.text.trim().isEmpty ? null : _imageController.text.trim(),
        economicImpact: _impactController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Noticia creada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al crear noticia: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear Noticia'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomInput(
                label: 'Título',
                hint: 'Ingresa el título de la noticia',
                controller: _titleController,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El título es requerido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (_categories.isNotEmpty)
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                  ),
                  items: _categories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (value) {
                    _categoryController.text = value ?? '';
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'La categoría es requerida';
                    }
                    return null;
                  },
                )
              else
                CustomInput(
                  label: 'Categoría',
                  hint: 'Ingresa la categoría',
                  controller: _categoryController,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'La categoría es requerida';
                    }
                    return null;
                  },
                ),
              const SizedBox(height: 16),
              CustomInput(
                label: 'Enlace',
                hint: 'https://example.com/news',
                controller: _linkController,
                keyboardType: TextInputType.url,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El enlace es requerido';
                  }
                  if (!value.startsWith('http://') && !value.startsWith('https://')) {
                    return 'URL inválida';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomInput(
                label: 'Imagen (URL)',
                hint: 'https://example.com/image.jpg (opcional)',
                controller: _imageController,
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 16),
              CustomInput(
                label: 'Impacto Económico',
                hint: 'Describe el impacto económico',
                controller: _impactController,
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'El impacto económico es requerido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              CustomButton(
                text: 'Crear Noticia',
                onPressed: _handleSave,
                isLoading: _isSaving,
                icon: Icons.save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

