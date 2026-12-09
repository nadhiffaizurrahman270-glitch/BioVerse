import '../models/biology_topic.dart';
import 'api_service.dart';

class TopicService {
  final ApiService _apiService = ApiService();

  Future<List<BiologyTopic>> getAllTopics() => _apiService.fetchMateri();
}
