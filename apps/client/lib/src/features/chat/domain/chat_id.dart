final class ChatId {
  const ChatId(this.value);

  final int value;

  @override
  bool operator ==(Object other) => other is ChatId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'ChatId($value)';
}
