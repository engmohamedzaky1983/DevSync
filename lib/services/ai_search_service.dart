import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/developer_model.dart';
import '../models/project_model.dart';

class AiSearchService {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  // Read Gemini API Key from loaded .env file
  String get _geminiApiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  Future<List<DeveloperModel>> findMatchingDevelopers(ProjectModel project) async {
    final skills = [
      ...project.languagesAndTools,
      ...project.frameworksAndPlatforms,
    ].where((s) => s.trim().isNotEmpty).toList();

    List<Map<String, dynamic>> candidates = [];

    // 1. Fetch real developer accounts from GitHub Search API
    try {
      final String query = skills.isNotEmpty
          ? skills.take(3).join(' ')
          : 'type:user repos:>5';

      final githubResponse = await _dio.get(
        'https://api.github.com/search/users',
        queryParameters: {
          'q': '$query type:user',
          'per_page': 6,
        },
        options: Options(
          headers: {'Accept': 'application/vnd.github.v3+json'},
        ),
      );

      final List<dynamic> items = githubResponse.data['items'] ?? [];
      if (items.isEmpty) {
        return [];
      }

      // Fetch real user profile details from GitHub
      for (var item in items.take(5)) {
        try {
          final userRes = await _dio.get(
            item['url'],
            options: Options(
              headers: {'Accept': 'application/vnd.github.v3+json'},
            ),
          );
          final u = userRes.data;
          candidates.add({
            'id': u['id'].toString(),
            'name': (u['name'] != null && u['name'].toString().trim().isNotEmpty)
                ? u['name']
                : u['login'],
            'username': u['login'],
            'bio': u['bio'] ?? 'Open source GitHub developer',
            'public_repos': u['public_repos'] ?? 0,
            'githubUrl': u['html_url'] ?? 'https://github.com/${u['login']}',
            'avatarUrl': u['avatar_url'],
          });
        } catch (e) {
          debugPrint("Failed to fetch detailed GitHub profile for ${item['login']}: $e");
        }
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 403 || e.response?.statusCode == 429) {
        throw Exception(
            "GitHub API rate limit reached. Please wait a minute and try again.");
      }
      throw Exception("GitHub API Search failed: ${e.message}");
    } catch (e) {
      throw Exception("Failed to query GitHub API: $e");
    }

    if (candidates.isEmpty) {
      return [];
    }

    // 2. Call Gemini AI API to evaluate & score real candidate accounts
    try {
      final prompt = '''
You are an expert technical recruiter AI for DevSync.
Evaluate these real GitHub developers for the following open-source project and return ONLY a valid JSON array (no markdown, no backticks).

Project Name: ${project.projectName}
Description: ${project.description}
Required Track: ${project.developmentTrack}
Required Skills: ${skills.join(', ')}
Experience Level: ${project.experienceLevel}

Real GitHub Developers:
${jsonEncode(candidates)}

Return a JSON array sorted by matchScore descending. Preserve their exact real 'id', 'name', 'githubUrl', and 'avatarUrl'.
Each object MUST follow this exact schema:
[
  {
    "id": "exact candidate id",
    "name": "exact candidate name",
    "email": "",
    "role": "${project.developmentTrack} Developer",
    "developmentTrack": "${project.developmentTrack}",
    "experience": "${project.experienceLevel}",
    "projectsWorkedOn": 10,
    "githubUrl": "exact candidate githubUrl",
    "avatarUrl": "exact candidate avatarUrl",
    "skills": ${jsonEncode(skills.isNotEmpty ? skills.take(3).toList() : ["Open Source"])},
    "matchScore": 92,
    "availability": "${project.availability}"
  }
]
''';

      final geminiResponse = await _dio.post(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$_geminiApiKey',
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
          }
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $_geminiApiKey',
            'Content-Type': 'application/json',
          },
        ),
      );

      String rawText = geminiResponse.data['candidates'][0]['content']['parts'][0]['text'];
      rawText = rawText.replaceAll(RegExp(r'^```(json)?\n?'), '').replaceAll(RegExp(r'\n?```$'), '').trim();

      final List<dynamic> rankedList = jsonDecode(rawText);
      return rankedList.map((json) => DeveloperModel.fromMap(json)).toList();
    } on DioException catch (e) {
      debugPrint("Gemini API call failed (${e.response?.statusCode}): ${e.message}");
      return _buildRealDevelopersFromGithub(candidates, project, skills);
    } catch (e) {
      debugPrint("Gemini API parsing error: $e");
      return _buildRealDevelopersFromGithub(candidates, project, skills);
    }
  }

  List<DeveloperModel> _buildRealDevelopersFromGithub(
    List<Map<String, dynamic>> candidates,
    ProjectModel project,
    List<String> skills,
  ) {
    return candidates.asMap().entries.map((entry) {
      final idx = entry.key;
      final c = entry.value;
      final int score = 95 - (idx * 3);

      return DeveloperModel(
        id: c['id'] ?? 'gh_${c['username']}',
        name: c['name'] ?? c['username'] ?? 'GitHub Developer',
        email: '',
        role: '${project.developmentTrack} Developer',
        developmentTrack: project.developmentTrack,
        experience: project.experienceLevel,
        projectsWorkedOn: c['public_repos'] ?? 0,
        githubUrl: c['githubUrl'] ?? 'https://github.com/${c['username']}',
        avatarUrl: c['avatarUrl'],
        skills: skills.isNotEmpty ? skills.take(3).toList() : ['GitHub', 'Open Source'],
        matchScore: score,
        availability: project.availability,
      );
    }).toList();
  }
}
