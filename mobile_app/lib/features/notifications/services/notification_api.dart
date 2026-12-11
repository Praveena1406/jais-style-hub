import '../../../core/network/api_client.dart';import '../models/app_notification.dart';
class NotificationApi{
 final _api=ApiClient.instance;
 Future<List<AppNotification>> fetchNotifications()async{final d=await _api.get('/notifications',query:{'page':1,'limit':100});return (d as List).map((e)=>AppNotification.fromJson(Map<String,dynamic>.from(e))).toList();}
 Future<int> unreadCount()async{final d=await _api.get('/notifications/unread-count');return (d['count'] as num? ?? 0).toInt();}
 Future<void> markRead(String id)async{await _api.patch('/notifications/$id/read');}
 Future<void> markAllRead()async{await _api.patch('/notifications/read-all');}
 Future<void> deleteNotifications(List<String> ids)async{await _api.delete('/notifications',body:{'ids':ids});}
}
