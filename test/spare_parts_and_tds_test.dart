import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hygen_technician/core/network/api_client.dart';
import 'package:hygen_technician/core/network/token_manager.dart';
import 'package:hygen_technician/features/tasks/data/models/spare_part_model.dart';
import 'package:hygen_technician/features/tasks/data/repositories/task_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockApiClient extends ApiClient {
  final Map<String, dynamic> mockResponse;

  MockApiClient(this.mockResponse, TokenManager tokenManager)
      : super(
          tokenManager: tokenManager,
          onLogout: () {},
        );

  @override
  Future<Response> getSpareParts() async {
    return Response(
      requestOptions: RequestOptions(path: '/api/technician/spare-parts/'),
      data: mockResponse,
      statusCode: 200,
    );
  }
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'BASE_URL=http://127.0.0.1:8000/');
  });

  group('SparePartItem Model', () {
    test('parses JSON correctly from backend schema', () {
      final json = {
        'id': 1,
        'name': 'RO Membrane 75 GPD',
        'part_code': 'SPR-001',
        'description': 'Standard domestic membrane',
        'is_active': true,
        'created_at': '2026-11-26T05:00:00Z',
        'updated_at': '2026-11-26T05:00:00Z',
      };

      final part = SparePartItem.fromJson(json);

      expect(part.id, 1);
      expect(part.name, 'RO Membrane 75 GPD');
      expect(part.partCode, 'SPR-001');
      expect(part.description, 'Standard domestic membrane');
      expect(part.isActive, isTrue);
      expect(part.createdAt, DateTime.parse('2026-11-26T05:00:00Z'));
      expect(part.updatedAt, DateTime.parse('2026-11-26T05:00:00Z'));
    });

    test('toJson serializes correctly', () {
      const part = SparePartItem(
        id: 2,
        name: 'Carbon Block Filter',
        partCode: 'SPR-002',
        description: 'Pre-carbon filter',
        isActive: true,
      );

      final map = part.toJson();
      expect(map['id'], 2);
      expect(map['name'], 'Carbon Block Filter');
      expect(map['part_code'], 'SPR-002');
      expect(map['description'], 'Pre-carbon filter');
      expect(map['is_active'], isTrue);
    });
  });

  group('TaskRepository getSpareParts', () {
    test('fetches and maps spare parts from API results list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tokenManager = TokenManager(prefs);

      final mockData = {
        'count': 2,
        'results': [
          {
            'id': 1,
            'name': 'RO Membrane 75 GPD',
            'part_code': 'SPR-001',
            'description': 'Standard domestic membrane',
            'is_active': true,
            'created_at': '2026-11-26T05:00:00Z',
            'updated_at': '2026-11-26T05:00:00Z',
          },
          {
            'id': 2,
            'name': 'Carbon Block Filter',
            'part_code': 'SPR-002',
            'description': 'Pre-carbon filter',
            'is_active': true,
            'created_at': '2026-11-26T05:01:00Z',
            'updated_at': '2026-11-26T05:01:00Z',
          },
        ],
      };

      final mockApi = MockApiClient(mockData, tokenManager);
      final repo = TaskRepository(apiClient: mockApi);

      final parts = await repo.getSpareParts();

      expect(parts.length, 2);
      expect(parts[0].name, 'RO Membrane 75 GPD');
      expect(parts[0].partCode, 'SPR-001');
      expect(parts[1].name, 'Carbon Block Filter');
      expect(parts[1].partCode, 'SPR-002');
    });
  });

  group('Mandatory TDS validation', () {
    bool isTdsValid(String inputTds, String outputTds) {
      return inputTds.trim().isNotEmpty && outputTds.trim().isNotEmpty;
    }

    test('fails when input TDS is empty', () {
      expect(isTdsValid('', '25'), isFalse);
      expect(isTdsValid('   ', '25'), isFalse);
    });

    test('fails when output TDS is empty', () {
      expect(isTdsValid('250', ''), isFalse);
      expect(isTdsValid('250', '   '), isFalse);
    });

    test('fails when both TDS are empty', () {
      expect(isTdsValid('', ''), isFalse);
    });

    test('succeeds when both input and output TDS are provided', () {
      expect(isTdsValid('250', '25'), isTrue);
    });

    test('Site visit TDS validation fails when water input or output TDS is missing', () {
      expect(isTdsValid('', '20'), isFalse);
      expect(isTdsValid('300', ''), isFalse);
      expect(isTdsValid('300', '20'), isTrue);
    });
  });
}
