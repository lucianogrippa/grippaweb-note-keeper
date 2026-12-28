import 'package:flutter/cupertino.dart';
import 'package:note_keeper/app/domain/categories.dart';
import 'package:note_keeper/app/repositories/category_repository.dart';

class NoteCategoryNotifier extends ChangeNotifier {
  final INoteCategoryRepository _categoryRepo;

  late Set<NoteCategory> categoryList = {};

  NoteCategoryNotifier(this._categoryRepo);

  Future<void> loadCategories(String userId) async {
    categoryList = await _categoryRepo.findByUserId(userId);
    notifyListeners();
  }

  /// Forgets the categories of an account that no longer exists.
  void clear() {
    categoryList = {};
    notifyListeners();
  }

  Future<NoteCategory?> addCategory(NoteCategory category) async {
    var cat = await _categoryRepo.add(category);
    if (cat != null) await loadCategories(category.userId);
    return cat;
  }

  Future<void> deleteCategory(NoteCategory category) async {
    await _categoryRepo.delete(category.id);
    loadCategories(category.userId);
  }

  Future<NoteCategory?> updateCategory(NoteCategory category) async {
    final result = await _categoryRepo.edit(category);
    if (result != null) await loadCategories(category.userId);
    return result;
  }

  NoteCategory getCategoryById(String categoryId) {
    return categoryList.firstWhere((category) => category.id == categoryId);
  }
}
