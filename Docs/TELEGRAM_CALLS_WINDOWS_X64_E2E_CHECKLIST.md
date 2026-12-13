# Telegram Calls Windows x64 — manual two-account checklist

This checklist is the final gate for the Windows Calls slice. Native smoke,
FFI loading, TDLib contract tests, and packaged startup do not prove audio
interoperability.

## Preparation

Use two separate Windows devices or two isolated Windows user profiles, each
with its own local TDLib application-data directory. Do not copy a TDLib
database, session directory, OTP, password, or encryption key between them.

Build/run the packaged executable from the bundle directory so the DLL search
path is local to the application:

```powershell
Set-Location 'F:\TelegramCoreDeps\build-ninja-v145-flutter\runner'
Start-Process '.\sanovabase_client.exe'
```

If running from source instead, configure the verified runtime inputs in the
same PowerShell session as the Windows build/run command:

```powershell
$env:SANOVABASE_TDLIB_DIR = 'F:\path\to\verified\tdlib-runtime'
$env:SANOVABASE_CALLS_NATIVE_DIR = 'F:\TelegramCoreDeps\calls-build-msvc145'
$env:SANOVABASE_CALLS_RUNTIME_DIR = 'F:\Development\Microsoft\Microsoft Visual Studio 2026\18\community\VC\Redist\MSVC\14.52.37025\x64\Microsoft.VC145.CRT'
```

Authorize account A on device/profile A and account B on device/profile B.
Never put API hashes, OTPs, Telegram passwords, session data, or encryption
keys into logs or issue reports.

## Required call cases

Record pass/fail and the timestamp for each case:

- [ ] A makes an outgoing one-to-one voice call to B.
- [ ] B sees the process-level incoming-call surface while another chat is open.
- [ ] B accepts; TDLib reaches `callStateReady` and both sides hear audio.
- [ ] B rejects an incoming call; A receives a terminal state.
- [ ] Mute/unmute changes microphone behavior on both sides.
- [ ] Either side ends the connected call; the other side reaches terminal state.
- [ ] A starts a second call after the first call ends.
- [ ] An unanswered or failed call reaches a visible failure/terminal state.
- [ ] Closing the application during a call releases the microphone and speaker.
- [ ] If available, test network interruption and recovery without a false
  “connected” status.

## Evidence to collect on failure

Collect only non-secret diagnostics:

- account-independent timestamp and which side (A/B) failed;
- visible call state (`pending`, `exchangingKey`, `ready`, `hangingUp`,
  `discarded`, or `error`);
- whether the failure is signaling, native engine, audio device, or packaging;
- the exact safe error text shown by the application;
- the executable and Calls DLL SHA-256 values;
- Windows audio input/output device names only if necessary.

Do not collect or send encryption keys, signaling payloads, session databases,
phone numbers, OTPs, Telegram passwords, or full TDLib database directories.

## Acceptance rule

Calls remain **not complete** until at least one two-account test confirms
two-way audio and clean resource release after hang-up. A native create/destroy
smoke test or a successful application startup cannot substitute for this
manual test.
