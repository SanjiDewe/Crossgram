// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Configurações';

  @override
  String get refresh => 'Refresh';

  @override
  String get telegramSettingsTitle => 'Telegram';

  @override
  String get telegramAccount => 'Telegram account';

  @override
  String get telegramUserId => 'Telegram user ID';

  @override
  String get telegramSession => 'Telegram session';

  @override
  String get connectionStatus => 'Connection status';

  @override
  String get connecting => 'Connecting';

  @override
  String get connected => 'Connected';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get telegramDevices => 'Devices';

  @override
  String get currentSession => 'Current session';

  @override
  String get terminateSession => 'Terminate session';

  @override
  String get terminateSessionTitle => 'Terminate this session?';

  @override
  String terminateSessionBody(String applicationName) {
    return 'Sign out $applicationName from Telegram?';
  }

  @override
  String get sessionLoadFailed => 'Could not load active sessions.';

  @override
  String get sessionActionFailed => 'Could not update this session.';

  @override
  String get noActiveSessions => 'No active sessions found.';

  @override
  String get sessionUnknownDevice => 'Unknown device';

  @override
  String get telegramSettingsOwnership =>
      'These settings belong to Telegram and TDLib. Crossgram and backend settings are kept separately.';

  @override
  String get languageSection => 'Idioma';

  @override
  String get appLanguage => 'Idioma do aplicativo';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get themeModeLabel => 'Theme';

  @override
  String get themeModeSystem => 'Use system setting';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get chatListTitle => 'Conversas';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileLoadFailed =>
      'Não foi possível carregar este perfil do Telegram.';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get firstNameLabel => 'First name';

  @override
  String get lastNameLabel => 'Last name';

  @override
  String get profileUpdated => 'Telegram profile updated.';

  @override
  String get profileUpdateFailed => 'Could not update the Telegram profile.';

  @override
  String get members => 'Members';

  @override
  String get membersLoadFailed => 'Could not load members.';

  @override
  String get noMembers => 'No members available.';

  @override
  String get banMember => 'Ban member';

  @override
  String get unbanMember => 'Unban member';

  @override
  String get banMemberTitle => 'Ban this member?';

  @override
  String get unbanMemberTitle => 'Unban this member?';

  @override
  String get banMemberExplanation =>
      'This member will no longer be able to access the chat.';

  @override
  String get unbanMemberExplanation =>
      'This member may access the chat again if Telegram permits it.';

  @override
  String get memberActionFailed => 'Could not update this member.';

  @override
  String get restrictMember => 'Restrict member';

  @override
  String get unrestrictMember => 'Remove restrictions';

  @override
  String get restrictMemberTitle => 'Restrict this member?';

  @override
  String get unrestrictMemberTitle => 'Remove this member\'s restrictions?';

  @override
  String get restrictMemberExplanation =>
      'This member will remain in the chat but cannot send messages until restrictions are removed.';

  @override
  String get unrestrictMemberExplanation =>
      'This member will be allowed to send messages again if Telegram permits it.';

  @override
  String get promoteMember => 'Promote to administrator';

  @override
  String get demoteMember => 'Demote administrator';

  @override
  String get promoteMemberTitle => 'Promote this member?';

  @override
  String get demoteMemberTitle => 'Demote this administrator?';

  @override
  String get promoteMemberExplanation =>
      'This grants a conservative set of administrator rights: manage chat, invite users, and restrict members.';

  @override
  String get demoteMemberExplanation =>
      'This removes administrator status and returns the member to a regular member.';

  @override
  String get adminRightManageChat => 'Manage chat';

  @override
  String get adminRightChangeInfo => 'Change chat info';

  @override
  String get adminRightPostMessages => 'Post messages';

  @override
  String get adminRightEditMessages => 'Edit messages';

  @override
  String get adminRightDeleteMessages => 'Delete messages';

  @override
  String get adminRightInviteUsers => 'Invite users';

  @override
  String get adminRightRestrictMembers => 'Restrict members';

  @override
  String get adminRightPinMessages => 'Pin messages';

  @override
  String get adminRightManageVideoChats => 'Manage video chats';

  @override
  String get adminRightPromoteMembers => 'Add administrators';

  @override
  String get adminRightManageTopics => 'Manage topics';

  @override
  String get inviteLinks => 'Invite links';

  @override
  String get createInviteLink => 'Create invite link';

  @override
  String get inviteLinkName => 'Link name';

  @override
  String get createJoinRequest => 'Approve new members';

  @override
  String get noInviteLinks => 'No invite links available.';

  @override
  String get inviteLinkCopied => 'Invite link copied.';

  @override
  String get inviteLinkCreated => 'Invite link created.';

  @override
  String get revokeInviteLink => 'Revoke invite link';

  @override
  String get revokeInviteLinkTitle => 'Revoke this invite link?';

  @override
  String get revokeInviteLinkExplanation =>
      'People using this link will no longer be able to join with it.';

  @override
  String get inviteLinkActionFailed => 'Could not update invite links.';

  @override
  String get joinRequests => 'Join requests';

  @override
  String get noJoinRequests => 'No pending join requests.';

  @override
  String get joinRequestsLoadFailed => 'Could not load join requests.';

  @override
  String get approveJoinRequest => 'Approve request';

  @override
  String get rejectJoinRequest => 'Reject request';

  @override
  String get joinRequestActionFailed => 'Could not update the join request.';

  @override
  String get usernameLabel => 'Nome de usuário';

  @override
  String get bioLabel => 'Biografia';

  @override
  String get descriptionLabel => 'Descrição';

  @override
  String get loadingChats => 'Carregando conversas do Telegram…';

  @override
  String get telegramNotConnected => 'Telegram não está conectado';

  @override
  String get connectTelegram => 'Conectar Telegram';

  @override
  String get connectService => 'Conectar serviços Sanovabase';

  @override
  String get backendConnectDescription =>
      'O Telegram está conectado localmente. Entre com o Telegram para vincular este dispositivo à IA e aos serviços de conta da Sanovabase. Sua sessão de conversas permanece neste dispositivo.';

  @override
  String get backendAwaitingApproval =>
      'Aprove o acesso à Sanovabase no Telegram para concluir a configuração.';

  @override
  String get invoiceHistory => 'Faturas e pagamentos';

  @override
  String get unlinkAccount => 'Desconectar conta';

  @override
  String get offline =>
      'Offline — as conversas locais continuam disponíveis. Novas mensagens aguardarão a conexão.';

  @override
  String get noChats => 'Nenhuma conversa';

  @override
  String get loadMoreChats => 'Carregar mais conversas';

  @override
  String get noMessages => 'Nenhuma mensagem local';

  @override
  String get noMessagesHint => 'As mensagens desta conversa aparecerão aqui.';

  @override
  String get loadingChatHistory => 'Carregando o histórico da conversa…';

  @override
  String get chatHistoryLoadFailed =>
      'Não foi possível carregar o histórico da conversa.';

  @override
  String get loadOlderMessages => 'Carregar mensagens anteriores';

  @override
  String get loadingOlderMessages => 'Carregando mensagens anteriores…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'Não foi possível carregar as mensagens anteriores. Tente novamente.';

  @override
  String get archivedChat => 'Arquivado';

  @override
  String get archiveFolderTitle => 'Conversas arquivadas';

  @override
  String get searchChatsHint => 'Pesquisar conversas';

  @override
  String get searchFilter => 'Filtro de pesquisa';

  @override
  String get searchFilterAll => 'Todos';

  @override
  String get searchFilterPhotos => 'Fotos';

  @override
  String get searchFilterVideos => 'Vídeos';

  @override
  String get searchFilterFiles => 'Arquivos';

  @override
  String get searchFilterLinks => 'Links';

  @override
  String get searchChatType => 'Tipo de conversa';

  @override
  String get searchChatTypeAll => 'Todos os tipos';

  @override
  String get openChat => 'Abrir conversa';

  @override
  String get mediaPhoto => 'Foto';

  @override
  String get unsupportedTelegramContent =>
      'Esta mensagem do Telegram ainda não pode ser exibida.';

  @override
  String get mediaVideo => 'Vídeo';

  @override
  String get mediaFile => 'Arquivo';

  @override
  String get mediaAudio => 'Áudio';

  @override
  String get mediaVoiceMessage => 'Mensagem de voz';

  @override
  String get mediaAnimation => 'Animação';

  @override
  String get aiInactive => 'IA inativa';

  @override
  String get freeTrialLabel => 'Teste grátis';

  @override
  String get freeTrialAvailable => 'Teste grátis de 7 dias disponível';

  @override
  String get freeTrialExpired => 'Teste grátis expirado';

  @override
  String get freeTrialExhausted => 'Cota do teste grátis esgotada';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters caracteres • $seconds segundos de voz • hoje: $textRequests texto / $voiceRequests voz';
  }

  @override
  String get phoneConnectTitle => 'Conecte sua conta do Telegram';

  @override
  String get phoneNumber => 'Número de telefone';

  @override
  String get continueButton => 'Continuar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get qrLogin => 'Usar QR code de outro dispositivo';

  @override
  String get firstName => 'Nome';

  @override
  String get lastName => 'Sobrenome';

  @override
  String get emailAddress => 'Endereço de e-mail';

  @override
  String get emailCode => 'Código de e-mail';

  @override
  String get loginCode => 'Código de acesso do Telegram';

  @override
  String get twoStepPassword => 'Senha da verificação em duas etapas';

  @override
  String get registrationTitle => 'Concluir cadastro';

  @override
  String get verifyOtherDevice => 'Confirmar em outro dispositivo';

  @override
  String get starting => 'Iniciando…';

  @override
  String get awaitingCode => 'Digite o código enviado pelo Telegram';

  @override
  String get loginGenericError => 'Ocorreu um erro. Tente novamente.';

  @override
  String get savedLocally => 'Salvo neste dispositivo.';

  @override
  String get translationSection => 'Tradução';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => 'Idioma de destino padrão';

  @override
  String get targetLanguageHint => 'Pode ser alterado para cada conversa.';

  @override
  String get sendDirectly => 'Enviar traduções diretamente';

  @override
  String get sendDirectlyHint =>
      'Se estiver desativado, as traduções serão exibidas para revisão antes do envio.';

  @override
  String get autoIncoming => 'Traduzir mensagens recebidas automaticamente';

  @override
  String get autoIncomingHint =>
      'Aplica-se somente às novas mensagens desta conversa.';

  @override
  String get autoplayVideo => 'Autoplay videos';

  @override
  String get autoplayVideoHint =>
      'Play videos automatically when they are visible in the chat.';

  @override
  String get autoDownloadWifi => 'Auto-download media on Wi-Fi';

  @override
  String get autoDownloadWifiHint =>
      'Downloads media up to 10 MB per item. Manual download is always available.';

  @override
  String get autoDownloadCellular => 'Auto-download media on mobile data';

  @override
  String get autoDownloadCellularHint =>
      'Keep disabled to avoid unexpected mobile data usage.';

  @override
  String get autoDownloadLimit => 'Wi-Fi auto-download limit';

  @override
  String get autoDownloadLimitHint =>
      'The maximum size per item when Wi-Fi auto-download is enabled.';

  @override
  String get saveSettings => 'Salvar configurações';

  @override
  String get settingsSaved => 'Configurações salvas neste dispositivo.';

  @override
  String get settingsSaveFailed => 'Não foi possível salvar as configurações.';

  @override
  String get subscriptionSection => 'Assinatura';

  @override
  String get replyMessage => 'Responder';

  @override
  String get translateMessage => 'Traduzir';

  @override
  String get copyMessage => 'Copiar';

  @override
  String get editMessage => 'Editar';

  @override
  String get forwardMessage => 'Encaminhar';

  @override
  String get deleteMessage => 'Excluir';

  @override
  String get pinMessage => 'Fixar mensagem';

  @override
  String get unpinMessage => 'Desafixar mensagem';

  @override
  String get messageActions => 'Ações da mensagem';

  @override
  String get reactMessage => 'Reagir';

  @override
  String get sendMessage => 'Enviar mensagem';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => 'Tradução de voz';

  @override
  String get privateChatType => 'Bate-papo privado';

  @override
  String get basicGroupType => 'Grupo';

  @override
  String get supergroupType => 'Supergrupo';

  @override
  String get channelType => 'Canal';

  @override
  String get buyPackage => 'Compre um plano';

  @override
  String get supportRefund => 'Suporte e reembolsos';

  @override
  String get refundPolicy =>
      'As solicitações de reembolso são revisadas manualmente e não são aprovadas automaticamente.';

  @override
  String get contactTelegram => 'Contato via telegrama';

  @override
  String get contactEmail => 'Contato por e-mail';

  @override
  String get openAppFailed => 'Não foi possível abrir o aplicativo solicitado.';

  @override
  String get subscriptionNotLoaded => 'Assinatura não carregada';

  @override
  String get backendSessionStatus =>
      'O status aparece depois que a sessão de back-end está ativa.';

  @override
  String get paymentWaitingCapacity =>
      'Pagamento concluído • aguardando capacidade';

  @override
  String activePlan(String plan) {
    return 'Plano ativo: $plan';
  }

  @override
  String get noActiveEntitlement => 'Nenhuma assinatura ativa.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Posição na fila de pagamento: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return 'Tipos de cota $count disponíveis';
  }

  @override
  String queuedPlans(Object count) {
    return 'Planos na fila: $count';
  }

  @override
  String get refreshStatus => 'Atualizar status';

  @override
  String get fieldRequired => 'Este campo é obrigatório.';

  @override
  String get paymentOptionsUnavailable =>
      'Não foi possível carregar as opções de pagamento. Tente novamente mais tarde.';

  @override
  String get paymentRoutesUnavailable =>
      'Nenhuma combinação verificada de ativos e redes está disponível.';

  @override
  String get selectPlan => 'Selecione um plano';

  @override
  String get plan => 'Plano';

  @override
  String get assetAndNetwork => 'Ativo e rede';

  @override
  String get network => 'Rede';

  @override
  String get asset => 'Ativo';

  @override
  String get verifiedInvoiceOnly =>
      'O valor final da criptografia, as taxas, o endereço de destino e a taxa de câmbio vêm da fatura de back-end verificada.';

  @override
  String get creatingInvoice => 'Criando fatura…';

  @override
  String get createInvoice => 'Criar fatura';

  @override
  String get invoiceReady => 'Fatura pronta';

  @override
  String get amountReceived => 'Valor recebido';

  @override
  String get networkFee => 'Taxa de rede';

  @override
  String get finalTransferAmount => 'Valor final da transferência';

  @override
  String get destinationAddress => 'Endereço de destino';

  @override
  String get tokenContract => 'Contrato de token/identificador de ativo';

  @override
  String get invoiceValid30Minutes => 'A fatura é válida por 30 minutos';

  @override
  String remainingTime(String time) {
    return 'Tempo restante: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'A fatura expirou — os pagamentos válidos ainda estão reconciliados.';

  @override
  String get sendOnlyListedNetwork =>
      'Envie apenas o ativo listado na rede listada. O plano é ativado depois que o backend verifica o status final COMPLETE.';

  @override
  String get retry => 'Tentar novamente';

  @override
  String get paymentRequestConflict =>
      'Solicitação de fatura conflitante. Atualize antes de tentar novamente.';

  @override
  String get invoiceCreationFailed =>
      'A fatura não pôde ser criada com segurança. Por favor, tente novamente.';

  @override
  String get noInvoices => 'Ainda não há faturas.';

  @override
  String invoiceStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get invoicePending => 'Aguardando pagamento';

  @override
  String get invoiceExpired => 'Fatura expirou';

  @override
  String get ownerManualReview => 'Revisão do manual do proprietário';

  @override
  String get verificationFailed => 'Falha na verificação';

  @override
  String get invoiceCountdownExpired =>
      'A fatura expirou — os pagamentos válidos ainda estão reconciliados.';

  @override
  String waitingPosition(Object position) {
    return 'Pagamento COMPLETO • aguardando capacidade (posição $position)';
  }

  @override
  String transactions(String hashes) {
    return 'Transações: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return '$days dias • $characters caracteres • $minutes STT minutos';
  }

  @override
  String get disconnectDeviceTitle =>
      'Desconectar esta conta deste dispositivo?';

  @override
  String get disconnectDeviceDescription =>
      'Isso revoga a sessão do Crossgram e exclui o banco de dados local do Telegram, a chave de criptografia, o cache e os tokens deste dispositivo. O histórico de faturas e pagamentos permanece no back-end.';

  @override
  String get accountDisconnected => 'Conta desconectada.';

  @override
  String disconnectIncomplete(String code) {
    return 'A limpeza está incompleta ($code). Não presuma que este dispositivo está limpo.';
  }

  @override
  String get disconnecting => 'Desconectando…';

  @override
  String get disconnectAndDeleteLocalData => 'Desconecte e exclua dados locais';

  @override
  String get disconnectBackendFailed =>
      'O Crossgram não conseguiu confirmar a saída. Verifique sua conexão com a Internet e tente novamente.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'Não foi possível remover alguns dados do Telegram deste dispositivo. Tente novamente antes de entrar com outra conta.';

  @override
  String get disconnectSecretCleanupFailed =>
      'Não foi possível remover alguns dados da conta deste dispositivo. Tente novamente.';

  @override
  String get disconnectGenericFailed =>
      'A saída não foi concluída. Tente novamente.';

  @override
  String get deleteMessagePrompt => 'Excluir mensagem?';

  @override
  String get deleteMessageExplanation =>
      'Escolha se deseja excluir esta mensagem apenas para esta conta ou para todos se o Telegram permitir.';

  @override
  String get deleteForMe => 'Excluir para mim';

  @override
  String get deleteForEveryone => 'Excluir para todos';

  @override
  String get forwardTo => 'Encaminhar para';

  @override
  String get noForwardTargets => 'Nenhum outro bate-papo está disponível.';

  @override
  String get microphoneStartFailed => 'Não foi possível iniciar o microfone.';

  @override
  String get recordingActiveNotice =>
      'A gravação está ativa. O áudio permanece na memória até ser processado.';

  @override
  String get voiceNoteRecordingNotice =>
      'A gravação fica neste dispositivo até você enviá-la ao Telegram ou cancelá-la.';

  @override
  String get cancelRecording => 'Cancelar gravação';

  @override
  String get finishRecording => 'Concluir a gravação';

  @override
  String get translationPreview => 'Visualização da tradução';

  @override
  String get textToSend => 'Texto para enviar';

  @override
  String get send => 'Enviar';

  @override
  String get operationFailed =>
      'A operação falhou. Por favor, tente novamente.';

  @override
  String get telegramActionNotAllowed =>
      'O Telegram não permite esta ação nesta conversa.';

  @override
  String get cancelUnconfirmed => 'O cancelamento não pôde ser confirmado.';

  @override
  String get messageStatusSending => 'Enviando';

  @override
  String get messageStatusSent => 'Enviada pelo Telegram';

  @override
  String get messageStatusFailed =>
      'O Telegram não conseguiu enviar esta mensagem';

  @override
  String get messageStatusRead => 'Lida pelo Telegram';

  @override
  String get messageSent => 'Mensagem enviada.';

  @override
  String get messageNotSent =>
      'O Telegram confirmou que a mensagem não foi enviada.';

  @override
  String get sendStatusUnknown =>
      'O status de envio é desconhecido. A mensagem não foi enviada novamente automaticamente.';

  @override
  String get translationSent => 'Tradução enviada.';

  @override
  String get doNotRetryUnknownSend =>
      'O status de envio é desconhecido. Não tente novamente até que esteja reconciliado.';

  @override
  String get translationFailed => 'A tradução falhou.';

  @override
  String get voiceSentAsText => 'Tradução de voz enviada como texto.';

  @override
  String get voiceSendNotRetried =>
      'O status de envio é desconhecido. A tradução de voz não foi enviada novamente.';

  @override
  String get voiceSendFailed => 'Não foi possível enviar a tradução de voz.';

  @override
  String get telegramConnected => 'Conectado ao Telegram';

  @override
  String get telegramConnecting => 'Conectando ao Telegram…';

  @override
  String get telegramOffline => 'Telegram offline';

  @override
  String get telegramDisconnected => 'Telegram desconectado';

  @override
  String get attachMedia => 'Anexar mídia';

  @override
  String get downloadMedia => 'Baixar mídia';

  @override
  String get openMedia => 'Abrir mídia';

  @override
  String get downloadingMedia => 'Baixando mídia…';

  @override
  String get selectMessage => 'Selecionar mensagem';

  @override
  String selectedMessagesCount(int count) {
    return '$count selecionadas';
  }

  @override
  String get copySelectedMessages => 'Copiar mensagens selecionadas';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'Cancelar seleção';

  @override
  String get savedMessages => 'Mensagens salvas';

  @override
  String get presenceOnline => 'Online';

  @override
  String get activityTyping => 'digitando…';

  @override
  String get activityRecordingVoiceNote => 'gravando uma mensagem de voz…';

  @override
  String get presenceOffline => 'Offline';

  @override
  String get presenceRecently => 'Visto recentemente';

  @override
  String get presenceLastWeek => 'Visto na última semana';

  @override
  String get presenceLastMonth => 'Visto no último mês';

  @override
  String presenceLastSeenAt(String time) {
    return 'Visto $time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count membros';
  }

  @override
  String get selectCountry => 'Selecionar país';

  @override
  String get searchCountry => 'Pesquisar país';

  @override
  String get phoneNumberHint => 'Escolha o código do país e digite seu número';

  @override
  String get phoneNumberHelp =>
      'Selecione seu país e digite seu número sem o código do país. Você também pode colar o número completo começando com +.';

  @override
  String get qrScanInstruction =>
      'Leia este código QR com o Telegram em um dispositivo que já esteja conectado.';

  @override
  String get usePhoneNumber => 'Usar número de telefone';

  @override
  String get invalidPhoneNumber =>
      'Digite um número de telefone válido para o país selecionado.';

  @override
  String get cancelQrLoginTitle => 'Cancelar o login por QR?';

  @override
  String get cancelQrLoginDescription =>
      'Isso cancela o login por QR atual. O Telegram precisa encerrar a sessão TDLib para mudar para o login por telefone, o que apaga os dados locais do Telegram desta sessão. Continuar?';

  @override
  String get chatListLoadFailed =>
      'Não foi possível carregar a lista de conversas.';

  @override
  String get telegramSessionRecoveryTitle => 'Reconectar sua conta do Telegram';

  @override
  String get telegramSessionRecoveryMessage =>
      'O Crossgram não consegue abrir a sessão do Telegram neste dispositivo. Suas conversas na nuvem continuam na sua conta do Telegram. Você pode configurar uma nova sessão aqui; a cópia local das conversas e os arquivos temporários deste dispositivo serão removidos. Sua conta do Telegram não será excluída.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'O Crossgram removerá a cópia do Telegram armazenada neste dispositivo e preparará uma nova sessão. Você precisará entrar no Telegram novamente. Sua conta e suas conversas na nuvem não serão excluídas.';

  @override
  String get telegramSessionRecoveryFailed =>
      'O Crossgram não conseguiu preparar uma nova sessão. Feche outras janelas do Crossgram e tente novamente.';

  @override
  String get reconnectTelegram => 'Reconectar Telegram';

  @override
  String get runtimeCouldNotStart =>
      'Não foi possível iniciar o aplicativo. Verifique a configuração e tente novamente.';

  @override
  String get archiveChat => 'Arquivar conversa';

  @override
  String get unarchiveChat => 'Desarquivar conversa';

  @override
  String get pinChat => 'Fixar conversa';

  @override
  String get unpinChat => 'Desafixar conversa';

  @override
  String get markChatUnread => 'Marcar como não lida';

  @override
  String get markChatRead => 'Marcar como lida';

  @override
  String get chatActionFailed =>
      'Não foi possível atualizar a conversa. Tente novamente.';

  @override
  String get muteChat => 'Silenciar conversa';

  @override
  String get unmuteChat => 'Ativar notificações';

  @override
  String get clearChatHistory => 'Limpar histórico';

  @override
  String get clearChatHistoryExplanation =>
      'O histórico desta conversa será removido da sua conta do Telegram. Esta ação não pode ser desfeita.';

  @override
  String get leaveChat => 'Leave chat';

  @override
  String get leaveChatTitle => 'Leave this chat?';

  @override
  String get leaveChatExplanation =>
      'You will leave this group or channel and may need an invite to return.';

  @override
  String get joinChat => 'Join chat';

  @override
  String get uploadingMedia => 'Enviando mídia';

  @override
  String get playAudio => 'Reproduzir áudio';

  @override
  String get pauseAudio => 'Pausar áudio';

  @override
  String get mediaPlaybackUnavailable => 'Reprodução de mídia indisponível';

  @override
  String get createChatFolder => 'Criar pasta de conversas';

  @override
  String get chatFolderName => 'Nome da pasta';

  @override
  String get deleteChatFolder => 'Excluir pasta de conversas';

  @override
  String get deleteChatFolderExplanation =>
      'A pasta será excluída. As conversas da sua conta serão mantidas.';

  @override
  String get addToChatFolder => 'Adicionar à pasta';

  @override
  String get removeFromChatFolder => 'Remover da pasta';

  @override
  String get camera => 'Câmara';

  @override
  String get cameraUnavailable =>
      'Não há nenhuma câmara disponível neste dispositivo.';

  @override
  String get cameraCaptureFailed =>
      'Falha ao capturar mídia. Verifique as permissões da câmara e do microfone.';

  @override
  String get capturePhoto => 'Tirar foto';

  @override
  String get recordVideoNote => 'Gravar vídeo redondo';

  @override
  String get stopRecording => 'Parar gravação';

  @override
  String get recordingVideoNote => 'A gravar';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Enviando mídia $current de $total';
  }

  @override
  String get mediaAlbumSent => 'Álbum de mídia enviado';

  @override
  String get searchChatsSection => 'Conversas';

  @override
  String get searchContactsSection => 'Contactos';

  @override
  String get searchMessagesSection => 'Mensagens';

  @override
  String get profileMedia => 'Mídia';

  @override
  String get aboutSection => 'About';

  @override
  String get developedBySanovabase => 'Developed by Sanovabase';

  @override
  String get scheduleMessage => 'Schedule message';

  @override
  String get sendWhenOnline => 'Send when online';

  @override
  String get sendWithoutSound => 'Send without sound';

  @override
  String get scheduledMessages => 'Scheduled messages';

  @override
  String get cancelScheduledMessage => 'Cancel scheduled message';

  @override
  String get cancelScheduledMessageTitle => 'Cancel scheduled message?';

  @override
  String get moreChatActions => 'More chat actions';

  @override
  String get telegramFeatures => 'Telegram features';

  @override
  String get forumTopics => 'Forum topics';
}
