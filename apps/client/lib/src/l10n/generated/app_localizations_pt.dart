// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Sanovabase';

  @override
  String get settings => 'Configurações';

  @override
  String get languageSection => 'Idioma';

  @override
  String get appLanguage => 'Idioma do aplicativo';

  @override
  String get chatListTitle => 'Conversas';

  @override
  String get loadingChats => 'Carregando conversas do Telegram…';

  @override
  String get telegramNotConnected => 'Telegram não está conectado';

  @override
  String get connectTelegram => 'Conectar Telegram';

  @override
  String get connectService => 'Conectar serviços Sanovabase';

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
  String get messageActions => 'Ações da mensagem';

  @override
  String get sendMessage => 'Enviar mensagem';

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
      'Isso revoga a sessão do Sanovabase e exclui o banco de dados local do Telegram, a chave de criptografia, o cache e os tokens deste dispositivo. O histórico de faturas e pagamentos permanece no back-end.';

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
}
