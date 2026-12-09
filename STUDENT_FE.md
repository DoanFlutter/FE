# Student Flutter
Run BE branch feature/student-api-completion together with this branch.
Set API_URL using flutter run --dart-define=API_URL=http://10.0.2.2:5000/api (Android emulator). Other devices use the computer LAN IP.
All student APIs: login/logout, GET/PATCH me, password change, categories, activities list/detail, registers/my, register/cancel, notifications list/unread count/read/read-all. Notifications now persisted in MongoDB, no push notifications.
No admin UI. Flutter analysis and live MongoDB integration still require execution.
