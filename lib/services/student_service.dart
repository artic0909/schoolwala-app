import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import 'auth_service.dart';

class StudentService {
  static final http.Client _client = http.Client();

  // In-memory caches for instant screen transitions
  static Map<String, dynamic>? cachedMyClass;
  static Map<String, dynamic>? cachedPaymentInfo;
  static final Map<String, Map<String, dynamic>> _chaptersCache = {};
  static final Map<String, Map<String, dynamic>> _videosCache = {};

  static void clearCache() {
    cachedMyClass = null;
    cachedPaymentInfo = null;
    _chaptersCache.clear();
    _videosCache.clear();
  }

  // Get Profile
  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await _client.get(
        Uri.parse(ApiConstants.studentProfileEndpoint),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {'success': false, 'message': 'Failed to fetch profile'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Update Profile
  static Future<Map<String, dynamic>> updateProfile(
    Map<String, String> data,
  ) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.updateProfileEndpoint),
        body: json.encode(data),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {'success': false, 'message': 'Failed to update profile'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Change Password
  static Future<Map<String, dynamic>> changePassword(
    String currentPassword,
    String newPassword,
    String confirmPassword,
  ) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.changePasswordEndpoint),
        body: json.encode({
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirmation': confirmPassword,
        }),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Password changed successfully'};
      }
      return {'success': false, 'message': 'Failed to change password'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Get My Class (Subjects) - uses in-memory cache for instant loads
  static Future<Map<String, dynamic>> getMyClass({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && cachedMyClass != null) {
      return {'success': true, 'data': cachedMyClass, 'fromCache': true};
    }
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await _client.get(
        Uri.parse(ApiConstants.myClassEndpoint),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          cachedMyClass = decoded;
        }
        return {'success': true, 'data': decoded};
      }
      return {'success': false, 'message': 'Failed to fetch classes'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Get Subject Chapters
  static Future<Map<String, dynamic>> getChapters(
    String subjectId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _chaptersCache.containsKey(subjectId)) {
      return {
        'success': true,
        'data': _chaptersCache[subjectId],
        'fromCache': true,
      };
    }
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await _client.get(
        Uri.parse(ApiConstants.subjectChaptersEndpoint(subjectId)),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          _chaptersCache[subjectId] = decoded;
        }
        return {'success': true, 'data': decoded};
      }
      final error = json.decode(response.body);
      return {
        'success': false,
        'message': error['message'] ?? 'Failed to fetch chapters',
        'status': response.statusCode,
      };
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Get Chapter Videos
  static Future<Map<String, dynamic>> getVideos(
    String chapterId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _videosCache.containsKey(chapterId)) {
      return {
        'success': true,
        'data': _videosCache[chapterId],
        'status': 200,
        'fromCache': true,
      };
    }
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await _client.get(
        Uri.parse(ApiConstants.chapterVideosEndpoint(chapterId)),
        headers: headers,
      );
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          _videosCache[chapterId] = decoded;
        }
        return {
          'success': true,
          'data': decoded,
          'status': 200,
        };
      } else if (response.statusCode == 403) {
        final error = json.decode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'This chapter is locked',
          'status': 403,
        };
      }
      final error = json.decode(response.body);
      return {
        'success': false,
        'message': error['message'] ?? 'Failed to fetch videos',
        'status': response.statusCode,
      };
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Get Video Details
  static Future<Map<String, dynamic>> getVideoDetails(String videoId) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.get(
        Uri.parse(ApiConstants.videoDetailsEndpoint('', videoId)),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {'success': false, 'message': 'Failed to fetch video details'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Like Video
  static Future<Map<String, dynamic>> likeVideo(String videoId) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.likeVideoEndpoint),
        body: json.encode({'video_id': videoId}),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {'success': false, 'message': 'Failed to like video'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Submit Feedback
  static Future<Map<String, dynamic>> submitFeedback(
    String videoId,
    String feedback,
    int rating,
  ) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.feedbackEndpoint),
        body: json.encode({
          'video_id': videoId,
          'feedback': feedback,
          'rating': rating,
        }),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Feedback submitted'};
      }
      return {'success': false, 'message': 'Failed to submit feedback'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Get Practice Test
  static Future<Map<String, dynamic>> getPracticeTest(String videoId) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.get(
        Uri.parse(ApiConstants.practiceTestEndpoint(videoId)),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {'success': false, 'message': 'Failed to fetch test'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Submit Practice Test
  static Future<Map<String, dynamic>> submitPracticeTest(
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.submitTestEndpoint),
        body: json.encode(data),
        headers: headers,
      );
      if (response.statusCode == 200) {
        _videosCache.clear();
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {'success': false, 'message': 'Failed to submit test'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Store Payment
  // Store Payment with Image Upload
  static Future<Map<String, dynamic>> storePayment(
    Map<String, String> fields,
    File imageFile,
  ) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      headers.remove('Content-Type'); // Important for multipart requests
      final uri = Uri.parse(ApiConstants.paymentStoreEndpoint);

      var request = http.MultipartRequest('POST', uri);
      request.headers.addAll(headers);

      // Add fields
      fields.forEach((key, value) {
        request.fields[key] = value;
      });

      // Add image
      var pic = await http.MultipartFile.fromPath('receipt', imageFile.path);
      request.files.add(pic);

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {
        'success': false,
        'message':
            'Failed to store payment: ${response.statusCode} ${response.body}',
      };
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Get Payment Info - uses in-memory cache for instant loads
  static Future<Map<String, dynamic>> getPaymentInfo({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && cachedPaymentInfo != null) {
      return {'success': true, 'data': cachedPaymentInfo, 'fromCache': true};
    }
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await _client.get(
        Uri.parse(ApiConstants.paymentInfoEndpoint),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        if (decoded is Map<String, dynamic>) {
          cachedPaymentInfo = decoded;
        }
        return {'success': true, 'data': decoded};
      } else {
        final error = json.decode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to load payment information',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
  // Get Transactions
  static Future<Map<String, dynamic>> getTransactions() async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.get(
        Uri.parse(ApiConstants.paymentTransactionsEndpoint),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      } else {
        final error = json.decode(response.body);
        return {
          'success': false,
          'message': error['message'] ?? 'Failed to fetch transactions',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Create Razorpay Order
  static Future<Map<String, dynamic>> createRazorpayOrder(
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.paymentRazorpayOrderEndpoint),
        body: json.encode(data),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      try {
        final error = json.decode(response.body);
        return {'success': false, 'message': error['message'] ?? error['error'] ?? 'Failed to create order: ${response.statusCode}'};
      } catch (e) {
        return {'success': false, 'message': 'Failed to create order: ${response.statusCode}'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Verify Razorpay Payment
  static Future<Map<String, dynamic>> verifyRazorpayPayment(
    Map<String, dynamic> data,
  ) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.paymentRazorpayVerifyEndpoint),
        body: json.encode(data),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      try {
        final error = json.decode(response.body);
        return {'success': false, 'message': error['message'] ?? error['error'] ?? 'Failed to verify payment'};
      } catch (e) {
        return {'success': false, 'message': 'Failed to verify payment'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Submit Support Ticket
  static Future<Map<String, dynamic>> submitSupport(Map<String, dynamic> data) async {
    try {
      // It is a public API but we can send headers if we want, or just send regular POST
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.contactUsEndpoint),
        body: json.encode(data),
        headers: headers,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {'success': false, 'message': 'Failed to submit support ticket'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Get Support History
  static Future<Map<String, dynamic>> getSupportHistory() async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.get(
        Uri.parse(ApiConstants.supportHistoryEndpoint),
        headers: headers,
      );
      if (response.statusCode == 200) {
        return {'success': true, 'data': json.decode(response.body)};
      }
      return {'success': false, 'message': 'Failed to get support history'};
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Promote student to another class
  static Future<Map<String, dynamic>> promoteClass(String classId) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.promoteClassEndpoint),
        body: json.encode({'class_id': classId}),
        headers: headers,
      );
      final body = json.decode(response.body);
      if (response.statusCode == 200) {
        clearCache();
        return {
          'success': true,
          'data': body,
          'message': body['message'] ?? 'Promoted successfully!',
        };
      }
      return {
        'success': false,
        'message': body['message'] ?? 'Failed to promote class',
      };
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // Switch back to an archived class from Academic History
  static Future<Map<String, dynamic>> switchClass(String historyId) async {
    try {
      final headers = await AuthService.getAuthHeaders();
      final response = await http.post(
        Uri.parse(ApiConstants.switchClassEndpoint(historyId)),
        headers: headers,
      );
      final body = json.decode(response.body);
      if (response.statusCode == 200) {
        clearCache();
        return {
          'success': true,
          'data': body,
          'message': body['message'] ?? 'Switched class successfully!',
        };
      }
      return {
        'success': false,
        'message': body['message'] ?? 'Failed to switch class',
      };
    } catch (e) {
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }
}
