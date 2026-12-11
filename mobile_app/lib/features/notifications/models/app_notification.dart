class AppNotification{
 final String id,type,title,body;final bool isRead;final DateTime createdAt;final Map<String,dynamic> data;
 const AppNotification({required this.id,required this.type,required this.title,required this.body,required this.isRead,required this.createdAt,this.data=const {}});
 factory AppNotification.fromJson(Map<String,dynamic> j)=>AppNotification(id:'${j['id']}',type:'${j['type']??'system'}',title:'${j['title']??'Alert'}',body:'${j['body']??''}',isRead:j['isRead']==true,createdAt:DateTime.tryParse('${j['createdAt']}')??DateTime.now(),data:Map<String,dynamic>.from(j['data'] is Map?j['data']:{}));
}
