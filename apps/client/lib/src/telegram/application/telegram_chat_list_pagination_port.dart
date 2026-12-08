/// Optional TDLib chat-list paging capability. Each load exposes the chats
/// currently loaded by TDLib; the end is authoritative only after its 404.
abstract interface class TelegramChatListPaginationPort {
  bool get hasMoreChats;
}
