// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Crossgram';

  @override
  String get settings => 'Ajustes';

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
  String get appLanguage => 'Idioma de la aplicación';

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
  String get chatListTitle => 'Chats';

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileLoadFailed => 'No se pudo cargar este perfil de Telegram.';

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
  String get usernameLabel => 'Nombre de usuario';

  @override
  String get bioLabel => 'Biografía';

  @override
  String get descriptionLabel => 'Descripción';

  @override
  String get loadingChats => 'Cargando chats de Telegram…';

  @override
  String get telegramNotConnected => 'Telegram no está conectado';

  @override
  String get connectTelegram => 'Conectar Telegram';

  @override
  String get connectService => 'Conectar los servicios de Sanovabase';

  @override
  String get backendConnectDescription =>
      'Telegram está conectado localmente. Inicia sesión con Telegram para vincular este dispositivo con la IA y los servicios de cuenta de Sanovabase. Tu sesión de chats permanece en este dispositivo.';

  @override
  String get backendAwaitingApproval =>
      'Aprueba el inicio de sesión de Sanovabase en Telegram para terminar la configuración.';

  @override
  String get invoiceHistory => 'Facturas y pagos';

  @override
  String get unlinkAccount => 'Desconectar cuenta';

  @override
  String get offline =>
      'Sin conexión: los chats locales siguen disponibles. Los mensajes nuevos esperarán a que vuelva la conexión.';

  @override
  String get noChats => 'Aún no hay chats';

  @override
  String get loadMoreChats => 'Cargar más chats';

  @override
  String get noMessages => 'No hay mensajes locales';

  @override
  String get noMessagesHint => 'Los mensajes de este chat aparecerán aquí.';

  @override
  String get loadingChatHistory => 'Cargando el historial del chat…';

  @override
  String get chatHistoryLoadFailed =>
      'No se pudo cargar el historial del chat.';

  @override
  String get loadOlderMessages => 'Cargar mensajes anteriores';

  @override
  String get loadingOlderMessages => 'Cargando mensajes anteriores…';

  @override
  String get chatHistoryLoadFailedRetry =>
      'No se pudieron cargar los mensajes anteriores. Inténtalo de nuevo.';

  @override
  String get archivedChat => 'Archivado';

  @override
  String get archiveFolderTitle => 'Chats archivados';

  @override
  String get searchChatsHint => 'Buscar chats';

  @override
  String get searchFilter => 'Filtro de búsqueda';

  @override
  String get searchFilterAll => 'Todos';

  @override
  String get searchFilterPhotos => 'Fotos';

  @override
  String get searchFilterVideos => 'Vídeos';

  @override
  String get searchFilterFiles => 'Archivos';

  @override
  String get searchFilterLinks => 'Enlaces';

  @override
  String get searchChatType => 'Tipo de chat';

  @override
  String get searchChatTypeAll => 'Todos los tipos';

  @override
  String get openChat => 'Abrir chat';

  @override
  String get mediaPhoto => 'Foto';

  @override
  String get unsupportedTelegramContent =>
      'Este mensaje de Telegram aún no se puede mostrar.';

  @override
  String get mediaVideo => 'Vídeo';

  @override
  String get mediaFile => 'Archivo';

  @override
  String get mediaAudio => 'Audio';

  @override
  String get mediaVoiceMessage => 'Mensaje de voz';

  @override
  String get mediaAnimation => 'Animación';

  @override
  String get aiInactive => 'IA inactiva';

  @override
  String get freeTrialLabel => 'Prueba gratuita';

  @override
  String get freeTrialAvailable => 'Prueba gratuita de 7 días disponible';

  @override
  String get freeTrialExpired => 'Prueba gratuita vencida';

  @override
  String get freeTrialExhausted => 'Cuota de prueba gratuita agotada';

  @override
  String freeTrialUsage(
    String characters,
    String seconds,
    String textRequests,
    String voiceRequests,
  ) {
    return '$characters caracteres • $seconds segundos de voz • hoy: $textRequests texto / $voiceRequests voz';
  }

  @override
  String get phoneConnectTitle => 'Conecta tu cuenta de Telegram';

  @override
  String get phoneNumber => 'Número de teléfono';

  @override
  String get continueButton => 'Continuar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get qrLogin => 'Usar código QR de otro dispositivo';

  @override
  String get firstName => 'Nombre';

  @override
  String get lastName => 'Apellidos';

  @override
  String get emailAddress => 'Correo electrónico';

  @override
  String get emailCode => 'Código de correo';

  @override
  String get loginCode => 'Código de acceso de Telegram';

  @override
  String get twoStepPassword => 'Contraseña de verificación en dos pasos';

  @override
  String get registrationTitle => 'Completar registro';

  @override
  String get verifyOtherDevice => 'Confirmar en otro dispositivo';

  @override
  String get starting => 'Iniciando…';

  @override
  String get awaitingCode => 'Introduce el código enviado por Telegram';

  @override
  String get loginGenericError => 'Se produjo un error. Inténtalo de nuevo.';

  @override
  String get savedLocally => 'Guardado en este dispositivo.';

  @override
  String get translationSection => 'Traducción';

  @override
  String get mediaSection => 'Media';

  @override
  String get targetLanguageLabel => 'Idioma de destino predeterminado';

  @override
  String get targetLanguageHint => 'Se puede cambiar para cada chat.';

  @override
  String get sendDirectly => 'Enviar traducciones directamente';

  @override
  String get sendDirectlyHint =>
      'Si está desactivado, podrás revisar las traducciones antes de enviarlas.';

  @override
  String get autoIncoming => 'Traducir automáticamente los mensajes entrantes';

  @override
  String get autoIncomingHint =>
      'Solo se aplica a los mensajes nuevos de este chat.';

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
  String get saveSettings => 'Guardar ajustes';

  @override
  String get settingsSaved => 'Ajustes guardados en este dispositivo.';

  @override
  String get settingsSaveFailed => 'No se pudieron guardar los ajustes.';

  @override
  String get subscriptionSection => 'Suscripción';

  @override
  String get replyMessage => 'Responder';

  @override
  String get translateMessage => 'Traducir';

  @override
  String get copyMessage => 'Copiar';

  @override
  String get editMessage => 'Editar';

  @override
  String get forwardMessage => 'Reenviar';

  @override
  String get deleteMessage => 'Eliminar';

  @override
  String get pinMessage => 'Fijar mensaje';

  @override
  String get unpinMessage => 'Desfijar mensaje';

  @override
  String get messageActions => 'Acciones del mensaje';

  @override
  String get reactMessage => 'Reaccionar';

  @override
  String get sendMessage => 'Enviar mensaje';

  @override
  String get sendMessagesDisabledByAdmins =>
      'Sending messages is disabled by the group administrators.';

  @override
  String get voiceTranslation => 'Traducción de voz';

  @override
  String get privateChatType => 'charla privada';

  @override
  String get basicGroupType => 'Grupo';

  @override
  String get supergroupType => 'Supergrupo';

  @override
  String get channelType => 'Canal';

  @override
  String get buyPackage => 'comprar un plan';

  @override
  String get supportRefund => 'Soporte y reembolsos';

  @override
  String get refundPolicy =>
      'Las solicitudes de reembolso se revisan manualmente y no se aprueban automáticamente.';

  @override
  String get contactTelegram => 'Contactar vía Telegrama';

  @override
  String get contactEmail => 'Contacto vía correo electrónico';

  @override
  String get openAppFailed => 'No se pudo abrir la aplicación solicitada.';

  @override
  String get subscriptionNotLoaded => 'Suscripción no cargada';

  @override
  String get backendSessionStatus =>
      'El estado aparece después de que la sesión de backend esté activa.';

  @override
  String get paymentWaitingCapacity => 'Pago completo • esperando capacidad';

  @override
  String activePlan(String plan) {
    return 'Plan activo: $plan';
  }

  @override
  String get noActiveEntitlement => 'Sin suscripción activa.';

  @override
  String paymentQueuePosition(Object position) {
    return 'Posición de la cola de pago: $position';
  }

  @override
  String quotaTypesAvailable(Object count) {
    return 'Tipos de cuota $count disponibles';
  }

  @override
  String queuedPlans(Object count) {
    return 'Planes en cola: $count';
  }

  @override
  String get refreshStatus => 'Actualizar estado';

  @override
  String get fieldRequired => 'Este campo es obligatorio.';

  @override
  String get paymentOptionsUnavailable =>
      'No se pudieron cargar las opciones de pago. Vuelve a intentarlo más tarde.';

  @override
  String get paymentRoutesUnavailable =>
      'No hay combinaciones de activos y redes verificadas disponibles.';

  @override
  String get selectPlan => 'Selecciona un plan';

  @override
  String get plan => 'Plan';

  @override
  String get assetAndNetwork => 'Activo y red';

  @override
  String get network => 'Red';

  @override
  String get asset => 'Activo';

  @override
  String get verifiedInvoiceOnly =>
      'El monto final de las criptomonedas, las tarifas, la dirección de destino y el tipo de cambio provienen de la factura final verificada.';

  @override
  String get creatingInvoice => 'Creando factura…';

  @override
  String get createInvoice => 'Crear factura';

  @override
  String get invoiceReady => 'Factura lista';

  @override
  String get amountReceived => 'Cantidad recibida';

  @override
  String get networkFee => 'Tarifa de red';

  @override
  String get finalTransferAmount => 'Monto final de la transferencia';

  @override
  String get destinationAddress => 'Dirección de destino';

  @override
  String get tokenContract => 'Contrato de token/identificador de activo';

  @override
  String get invoiceValid30Minutes => 'La factura es válida por 30 minutos.';

  @override
  String remainingTime(String time) {
    return 'Tiempo restante: $time';
  }

  @override
  String get expiredInvoiceReconcile =>
      'Factura caducada: los pagos válidos aún están conciliados.';

  @override
  String get sendOnlyListedNetwork =>
      'Envíe solo el activo listado en la red listada. El plan se activa después de que el backend verifique el estado final COMPLETO.';

  @override
  String get retry => 'Rever';

  @override
  String get paymentRequestConflict =>
      'La solicitud de factura está en conflicto. Actualice antes de volver a intentarlo.';

  @override
  String get invoiceCreationFailed =>
      'No se pudo crear la factura de forma segura. Por favor inténtalo de nuevo.';

  @override
  String get noInvoices => 'Aún no hay facturas.';

  @override
  String invoiceStatus(String status) {
    return 'Estado: $status';
  }

  @override
  String get invoicePending => 'En espera de pago';

  @override
  String get invoiceExpired => 'Factura vencida';

  @override
  String get ownerManualReview => 'revisión del manual del propietario';

  @override
  String get verificationFailed => 'La verificación falló';

  @override
  String get invoiceCountdownExpired =>
      'Factura caducada: los pagos válidos aún están conciliados.';

  @override
  String waitingPosition(Object position) {
    return 'Pago COMPLETO • esperando capacidad (posición $position)';
  }

  @override
  String transactions(String hashes) {
    return 'Transacciones: $hashes';
  }

  @override
  String planDurationSummary(Object days, Object characters, Object minutes) {
    return 'Días $days • Caracteres $characters • Minutos STT $minutes';
  }

  @override
  String get disconnectDeviceTitle =>
      '¿Desconectar esta cuenta de este dispositivo?';

  @override
  String get disconnectDeviceDescription =>
      'Esto revoca la sesión de Crossgram y elimina la base de datos local de Telegram, la clave de cifrado, el caché y los tokens de este dispositivo. El historial de facturas y pagos permanece en el backend.';

  @override
  String get accountDisconnected => 'Cuenta desconectada.';

  @override
  String disconnectIncomplete(String code) {
    return 'La limpieza está incompleta ($code). No asuma que este dispositivo está limpio.';
  }

  @override
  String get disconnecting => 'Desconectando…';

  @override
  String get disconnectAndDeleteLocalData =>
      'Desconectar y eliminar datos locales';

  @override
  String get disconnectBackendFailed =>
      'Crossgram no pudo confirmar el cierre de sesión. Comprueba tu conexión a Internet e inténtalo de nuevo.';

  @override
  String get disconnectTelegramCleanupFailed =>
      'No se pudieron eliminar algunos datos de Telegram de este dispositivo. Inténtalo de nuevo antes de iniciar sesión con otra cuenta.';

  @override
  String get disconnectSecretCleanupFailed =>
      'No se pudieron eliminar algunos datos de la cuenta de este dispositivo. Inténtalo de nuevo.';

  @override
  String get disconnectGenericFailed =>
      'No se completó el cierre de sesión. Inténtalo de nuevo.';

  @override
  String get deleteMessagePrompt => '¿Eliminar mensaje?';

  @override
  String get deleteMessageExplanation =>
      'Elige si eliminar este mensaje sólo para esta cuenta o para todos si Telegram lo permite.';

  @override
  String get deleteForMe => 'eliminar por mi';

  @override
  String get deleteForEveryone => 'Eliminar para todos';

  @override
  String get forwardTo => 'Reenviar a';

  @override
  String get noForwardTargets => 'No hay otros chats disponibles.';

  @override
  String get microphoneStartFailed => 'No se pudo iniciar el micrófono.';

  @override
  String get recordingActiveNotice =>
      'La grabación está activa. El audio permanece en la memoria hasta que se procesa.';

  @override
  String get voiceNoteRecordingNotice =>
      'La grabación permanece en este dispositivo hasta que la envíes a Telegram o la canceles.';

  @override
  String get cancelRecording => 'Cancelar grabación';

  @override
  String get finishRecording => 'Terminar de grabar';

  @override
  String get translationPreview => 'Vista previa de la traducción';

  @override
  String get textToSend => 'Texto para enviar';

  @override
  String get send => 'Enviar';

  @override
  String get operationFailed =>
      'La operación fracasó. Por favor inténtalo de nuevo.';

  @override
  String get telegramActionNotAllowed =>
      'Telegram no permite esta acción en este chat.';

  @override
  String get cancelUnconfirmed => 'No se pudo confirmar la cancelación.';

  @override
  String get messageStatusSending => 'Enviando';

  @override
  String get messageStatusSent => 'Enviado por Telegram';

  @override
  String get messageStatusFailed => 'Telegram no pudo enviar este mensaje';

  @override
  String get messageStatusRead => 'Leído por Telegram';

  @override
  String get messageSent => 'Mensaje enviado.';

  @override
  String get messageNotSent =>
      'Telegram confirmó que el mensaje no fue enviado.';

  @override
  String get sendStatusUnknown =>
      'El estado del envío es desconocido. El mensaje no se volvió a enviar automáticamente.';

  @override
  String get translationSent => 'Traducción enviada.';

  @override
  String get doNotRetryUnknownSend =>
      'El estado del envío es desconocido. No vuelva a intentarlo hasta que se concilie.';

  @override
  String get translationFailed => 'La traducción falló.';

  @override
  String get voiceSentAsText => 'La traducción de voz se envía como texto.';

  @override
  String get voiceSendNotRetried =>
      'El estado del envío es desconocido. La traducción de voz no se volvió a enviar.';

  @override
  String get voiceSendFailed => 'No se pudo enviar la traducción de voz.';

  @override
  String get telegramConnected => 'Conectado a Telegram';

  @override
  String get telegramConnecting => 'Conectando a Telegram…';

  @override
  String get telegramOffline => 'Telegram sin conexión';

  @override
  String get telegramDisconnected => 'Telegram desconectado';

  @override
  String get attachMedia => 'Adjuntar archivo';

  @override
  String get downloadMedia => 'Descargar contenido';

  @override
  String get openMedia => 'Abrir contenido';

  @override
  String get downloadingMedia => 'Descargando contenido…';

  @override
  String get selectMessage => 'Seleccionar mensaje';

  @override
  String selectedMessagesCount(int count) {
    return '$count seleccionados';
  }

  @override
  String get copySelectedMessages => 'Copiar mensajes seleccionados';

  @override
  String get deleteSelectedMessages => 'Delete selected messages';

  @override
  String get deleteSelectedMessagesPrompt => 'Delete selected messages?';

  @override
  String get cancelSelection => 'Cancelar selección';

  @override
  String get savedMessages => 'Mensajes guardados';

  @override
  String get presenceOnline => 'En línea';

  @override
  String get activityTyping => 'escribiendo…';

  @override
  String get activityRecordingVoiceNote => 'grabando un mensaje de voz…';

  @override
  String get presenceOffline => 'Desconectado';

  @override
  String get presenceRecently => 'Visto recientemente';

  @override
  String get presenceLastWeek => 'Visto durante la última semana';

  @override
  String get presenceLastMonth => 'Visto durante el último mes';

  @override
  String presenceLastSeenAt(String time) {
    return 'Visto $time';
  }

  @override
  String groupMemberCount(int count) {
    return '$count miembros';
  }

  @override
  String get selectCountry => 'Seleccionar país';

  @override
  String get searchCountry => 'Buscar país';

  @override
  String get phoneNumberHint =>
      'Elige el prefijo de tu país e introduce tu número';

  @override
  String get phoneNumberHelp =>
      'Selecciona tu país e introduce tu número sin el prefijo. También puedes pegar un número completo que empiece por +.';

  @override
  String get qrScanInstruction =>
      'Escanea este código QR con Telegram en un dispositivo que ya tenga una sesión iniciada.';

  @override
  String get usePhoneNumber => 'Usar número de teléfono';

  @override
  String get invalidPhoneNumber =>
      'Introduce un número de teléfono válido para el país seleccionado.';

  @override
  String get cancelQrLoginTitle => '¿Cancelar el inicio de sesión con QR?';

  @override
  String get cancelQrLoginDescription =>
      'Se cancelará el inicio de sesión actual con QR. Telegram debe finalizar la sesión de TDLib para cambiar al inicio por teléfono, lo que borrará los datos locales de Telegram de esta sesión. ¿Continuar?';

  @override
  String get chatListLoadFailed => 'No se pudo cargar la lista de chats.';

  @override
  String get telegramSessionRecoveryTitle =>
      'Vuelve a conectar tu cuenta de Telegram';

  @override
  String get telegramSessionRecoveryMessage =>
      'Crossgram no puede abrir la sesión de Telegram en este dispositivo. Tus chats en la nube siguen en tu cuenta de Telegram. Puedes configurar una sesión nueva aquí; se eliminarán la copia local de los chats y los archivos temporales de este dispositivo. Tu cuenta de Telegram no se eliminará.';

  @override
  String get telegramSessionRecoveryConfirmation =>
      'Crossgram eliminará la copia de Telegram de este dispositivo y preparará una sesión nueva. Tendrás que volver a iniciar sesión en Telegram. No se eliminarán tu cuenta ni tus chats en la nube.';

  @override
  String get telegramSessionRecoveryFailed =>
      'Crossgram no pudo preparar una sesión nueva. Cierra las demás ventanas de Crossgram e inténtalo de nuevo.';

  @override
  String get reconnectTelegram => 'Volver a conectar Telegram';

  @override
  String get runtimeCouldNotStart =>
      'No se pudo iniciar la aplicación. Comprueba su configuración e inténtalo de nuevo.';

  @override
  String get archiveChat => 'Archivar chat';

  @override
  String get unarchiveChat => 'Sacar del archivo';

  @override
  String get pinChat => 'Fijar chat';

  @override
  String get unpinChat => 'Desfijar chat';

  @override
  String get markChatUnread => 'Marcar como no leído';

  @override
  String get markChatRead => 'Marcar como leído';

  @override
  String get chatActionFailed =>
      'No se pudo actualizar el chat. Inténtalo de nuevo.';

  @override
  String get muteChat => 'Silenciar chat';

  @override
  String get unmuteChat => 'Activar notificaciones del chat';

  @override
  String get clearChatHistory => 'Borrar historial del chat';

  @override
  String get clearChatHistoryExplanation =>
      'Se borrará el historial de este chat de tu cuenta de Telegram. No se puede deshacer.';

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
  String get uploadingMedia => 'Subiendo contenido';

  @override
  String get playAudio => 'Reproducir audio';

  @override
  String get pauseAudio => 'Pausar audio';

  @override
  String get mediaPlaybackUnavailable =>
      'Reproducción multimedia no disponible';

  @override
  String get createChatFolder => 'Crear carpeta de chats';

  @override
  String get chatFolderName => 'Nombre de la carpeta';

  @override
  String get deleteChatFolder => 'Eliminar carpeta de chats';

  @override
  String get deleteChatFolderExplanation =>
      'Se eliminará la carpeta. Los chats de tu cuenta permanecerán.';

  @override
  String get addToChatFolder => 'Añadir a carpeta';

  @override
  String get removeFromChatFolder => 'Quitar de la carpeta';

  @override
  String get camera => 'Cámara';

  @override
  String get cameraUnavailable =>
      'No hay ninguna cámara disponible en este dispositivo.';

  @override
  String get cameraCaptureFailed =>
      'No se pudo capturar el contenido. Comprueba los permisos de cámara y micrófono.';

  @override
  String get capturePhoto => 'Tomar foto';

  @override
  String get recordVideoNote => 'Grabar video nota';

  @override
  String get stopRecording => 'Detener grabación';

  @override
  String get recordingVideoNote => 'Grabando';

  @override
  String sendingMediaQueueItem(int current, int total) {
    return 'Enviando contenido $current de $total';
  }

  @override
  String get mediaAlbumSent => 'Álbum multimedia enviado';

  @override
  String get searchChatsSection => 'Chats';

  @override
  String get searchContactsSection => 'Contactos';

  @override
  String get searchMessagesSection => 'Mensajes';

  @override
  String get profileMedia => 'Multimedia';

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
