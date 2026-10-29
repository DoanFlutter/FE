import 'package:flutter/material.dart';

import '../../mock/mock_category.dart';
import '../../mock/mock_notification.dart';
import '../../models/notification_model.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  String typeNotification = "success";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Thông báo',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: Icon(Icons.chevron_right, color: Color(0xFF475569)),
                  ),
                ],
              ),
            ),

            const NotificationFilter(),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: ListView.builder(
                  itemCount: mockNotifications.length,
                  itemBuilder: (context, index) {
                    final notification = mockNotifications[index];
                    return NotificationItem(notification: notification);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationItem extends StatelessWidget {
  final NotificationModel notification;

  const NotificationItem({super.key, required this.notification});

  @override
  Widget build(BuildContext context) {
    IconData getNotificationIcon(NotificationType type) {
      switch (type) {
        case NotificationType.success:
          return Icons.check_circle;
        case NotificationType.system:
          return Icons.settings;
        case NotificationType.reminder:
          return Icons.notification_important;
        case NotificationType.activity:
          return Icons.adjust;
        case NotificationType.error:
          return Icons.error;
        case NotificationType.other:
          return Icons.info;
      }
    }

    Color getNotificationColor(NotificationType type) {
      switch (type) {
        case NotificationType.success:
          return Colors.green;
        case NotificationType.system:
          return Colors.purple;
        case NotificationType.reminder:
          return Colors.orange;
        case NotificationType.activity:
          return Colors.blue;
        case NotificationType.error:
          return Colors.red;
        case NotificationType.other:
          return Colors.grey;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: CircleAvatar(
            backgroundColor: Colors.white,
            child: Icon(
              getNotificationIcon(notification.type),
              color: getNotificationColor(notification.type),
            ),
          ),
        ),
        title: Text(notification.title),
        subtitle: Text(notification.message),
        trailing: Text('12:00 PM'),
      ),
    );
  }
}

class NotificationFilter extends StatefulWidget {
  const NotificationFilter({super.key});

  @override
  State<NotificationFilter> createState() => _NotificationFilterState();
}

class _NotificationFilterState extends State<NotificationFilter> {
  String selectedFilterId = "cat001";
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        spacing: 5,
        children: mockCategories.map((category) {
          return FilterBtn(
            title: category.name,
            selected: category.id == selectedFilterId,
            onTap: () {
              setState(() {
                selectedFilterId = category.id;
              });
            },
          );
        }).toList(),
      ),
    );
  }
}

class FilterBtn extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const FilterBtn({
    super.key,
    this.title = 'Tất cả',
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF3B82F6) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Text(
        title,
        style: TextStyle(
          color: selected ? Colors.white : const Color(0xFF475569),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
