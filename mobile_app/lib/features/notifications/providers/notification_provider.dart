import 'package:flutter/foundation.dart';import '../models/app_notification.dart';import '../services/notification_api.dart';import '../services/local_notification_service.dart';
class NotificationProvider extends ChangeNotifier{
 final _api=NotificationApi();List<AppNotification> notifications=[];bool loading=false;String? error;int unread=0;
 Future<void> load()async{if(loading)return;loading=true;error=null;notifyListeners();try{final old=notifications.map((e)=>e.id).toSet();notifications=await _api.fetchNotifications();unread=notifications.where((e)=>!e.isRead).length;for(final n in notifications.where((e)=>!e.isRead&& !old.contains(e.id))){await LocalNotificationService.show(n.title,n.body,n.id.hashCode&0x7fffffff);}}catch(e){error=e.toString();}finally{loading=false;notifyListeners();}}
 Future<void> markRead(String id)async{await _api.markRead(id);final i=notifications.indexWhere((e)=>e.id==id);if(i>=0){final n=notifications[i];notifications[i]=AppNotification(id:n.id,type:n.type,title:n.title,body:n.body,isRead:true,createdAt:n.createdAt,data:n.data);}unread=notifications.where((e)=>!e.isRead).length;notifyListeners();}
 Future<void> markAllRead()async{await _api.markAllRead();notifications=notifications.map((n)=>AppNotification(id:n.id,type:n.type,title:n.title,body:n.body,isRead:true,createdAt:n.createdAt,data:n.data)).toList();unread=0;notifyListeners();}
}
