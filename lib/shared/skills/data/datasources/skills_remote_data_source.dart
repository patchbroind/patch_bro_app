
import 'package:patch_bro/core/network/api_client.dart';
import 'package:patch_bro/core/network/api_endpoinds.dart';
import 'package:patch_bro/features/employer/home/data/model/category_model.dart';

import '../models/skill_model.dart';

class SkillRemoteDataSource {
  const SkillRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<List<CategoryModel>> getCategories() async {
    final response = await _apiClient.get(
      ApiEndpoints.categories,
    );

    final responseData = response.data;

    if (responseData is! Map) {
      throw Exception('Invalid categories response.');
    }

    final data = responseData['data'];

    if (data is! List) {
      throw Exception('Categories data is missing.');
    }

    return data
        .whereType<Map>()
        .map(
          (item) => CategoryModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }

  Future<List<SkillModel>> getSkillsByCategory(
    String categoryId,
  ) async {
    final response = await _apiClient.get(
      ApiEndpoints.skills,
      queryParameters: {
        'category_id': categoryId,
      },
    );

    final responseData = response.data;

    if (responseData is! Map) {
      throw Exception('Invalid skills response.');
    }

    final data = responseData['data'];

    if (data is! List) {
      throw Exception('Skills data is missing.');
    }

    return data
        .whereType<Map>()
        .map(
          (item) => SkillModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList(growable: false);
  }
}
