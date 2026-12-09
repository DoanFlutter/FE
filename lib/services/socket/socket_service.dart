import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../constants/api.dart';

class SocketEvent {
  final String? title;
  const SocketEvent({this.title});
}

class SocketService {
  static final instance = SocketService._();
  SocketService._();
  io.Socket? _socket;
  final _events = StreamController<SocketEvent>.broadcast();
  Stream<SocketEvent> get events => _events.stream;
  String? _token;

  void connect(String token) {
    if (_socket != null && _token == token) return;
    disconnect();
    _token = token;
    final uri = Uri.parse(Api.baseUrl);
    final socket = io.io(uri.origin, io.OptionBuilder()
      .setTransports(['websocket'])
      .disableAutoConnect()
      .enableForceNew()
      .setAuth({'token': token})
      .enableReconnection()
      .build());
    _socket = socket;
    socket.onConnect((_) { if (identical(_socket, socket)) _events.add(const SocketEvent()); });
    socket.on('notification:new', (data) {
      if (!identical(_socket, socket)) return;
      _events.add(SocketEvent(title: data is Map ? data['title']?.toString() : null));
    });
    socket.on('notification:changed', (_) {
      if (identical(_socket, socket)) _events.add(const SocketEvent());
    });
    socket.connect();
  }

  void disconnect() {
    final socket = _socket;
    _socket = null;
    _token = null;
    socket?.dispose();
  }
}
