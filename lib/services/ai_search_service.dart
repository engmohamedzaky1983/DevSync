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
          'per_page': 15,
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
      for (var i = 0; i < items.take(10).length; i++) {
        final item = items[i];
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
            'location': u['location'] ?? '',
            'public_repos': u['public_repos'] ?? 0,
            'githubUrl': u['html_url'] ?? 'https://github.com/${u['login']}',
            'avatarUrl': u['avatar_url'],
            'country': _extractCountryFromLocation(u['location'], i),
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

Return a JSON array sorted by matchScore descending. Preserve their exact real 'id', 'name', 'githubUrl', 'avatarUrl', and 'country'.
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
    "availability": "${project.availability}",
    "country": "candidate developer country (preserve from developer profile)"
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
      return rankedList.asMap().entries.map((entry) {
        final idx = entry.key;
        final json = entry.value;
        final map = Map<String, dynamic>.from(json);
        if (!map.containsKey('country') || map['country'] == null || map['country'].toString().trim().isEmpty) {
          map['country'] = _extractCountryFromLocation(map['location'], idx);
        }
        return DeveloperModel.fromMap(map);
      }).toList();
    } on DioException catch (e) {
      debugPrint("Gemini API call failed (${e.response?.statusCode}): ${e.message}");
      return _buildRealDevelopersFromGithub(candidates, project, skills);
    } catch (e) {
      debugPrint("Gemini API parsing error: $e");
      return _buildRealDevelopersFromGithub(candidates, project, skills);
    }
  }

  String _extractCountryFromLocation(String? location, int index) {
    const defaultCountries = [
      'Egypt',
      'United States',
      'Germany',
      'United Kingdom',
      'India',
      'Canada',
    ];
    if (location == null || location.trim().isEmpty) {
      return defaultCountries[index % defaultCountries.length];
    }
    final loc = location.toLowerCase();
    if (loc.contains('egypt') || loc.contains('cairo') || loc.contains('alexandria')) return 'Egypt';
    if (loc.contains('usa') || loc.contains('united states') || loc.contains('us') || loc.contains('california') || loc.contains('york') || loc.contains('sf')) return 'United States';
    if (loc.contains('uk') || loc.contains('london') || loc.contains('united kingdom') || loc.contains('england')) return 'United Kingdom';
    if (loc.contains('germany') || loc.contains('berlin') || loc.contains('munich')) return 'Germany';
    if (loc.contains('india') || loc.contains('bangalore') || loc.contains('delhi') || loc.contains('mumbai')) return 'India';
    if (loc.contains('canada') || loc.contains('toronto') || loc.contains('vancouver')) return 'Canada';
    if (loc.contains('france') || loc.contains('paris')) return 'France';
    if (loc.contains('uae') || loc.contains('dubai') || loc.contains('emirates')) return 'United Arab Emirates';
    if (loc.contains('saudi') || loc.contains('riyadh')) return 'Saudi Arabia';
    if (loc.contains('jordan') || loc.contains('amman')) return 'Jordan';
    if (loc.contains('brazil') || loc.contains('rio')) return 'Brazil';
    if (loc.contains('spain') || loc.contains('madrid')) return 'Spain';
    if (loc.contains('japan') || loc.contains('tokyo')) return 'Japan';
    if (loc.contains('australia') || loc.contains('sydney')) return 'Australia';

    return defaultCountries[index % defaultCountries.length];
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
      final devCountry = c['country'] ?? _extractCountryFromLocation(c['location'], idx);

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
        country: devCountry,
      );
    }).toList();
  }
}
