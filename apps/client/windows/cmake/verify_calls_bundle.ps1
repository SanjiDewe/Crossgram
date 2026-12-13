[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)]
  [string] $BundleDirectory
)

$ErrorActionPreference = 'Stop'
$bundle = (Resolve-Path -LiteralPath $BundleDirectory).Path
$callsDll = Join-Path $bundle 'tg_calls_native.dll'
if (-not (Test-Path -LiteralPath $callsDll -PathType Leaf)) {
  throw "Calls DLL not found: $callsDll"
}

$nativeCode = @'
using System;
using System.Runtime.InteropServices;

public static class TelegramCallsBundleNative {
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
  public delegate void StateCallback(IntPtr userData, int state);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
  public delegate void AudioCallback(IntPtr userData, float level);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
  public delegate void SignalBarsCallback(IntPtr userData, int bars);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
  public delegate void RemoteMediaStateCallback(IntPtr userData, int audio, int video);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
  public delegate void RemoteBatteryCallback(IntPtr userData, int isLow);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
  public delegate void RemoteAspectRatioCallback(IntPtr userData, float ratio);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
  public delegate void SignalingCallback(IntPtr userData, IntPtr data, UInt32 size);
  [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
  public delegate void ErrorCallback(IntPtr userData, IntPtr message);

  [StructLayout(LayoutKind.Sequential)]
  public struct Callbacks {
    public IntPtr stateUpdated;
    public IntPtr signalBarsUpdated;
    public IntPtr audioLevelUpdated;
    public IntPtr remoteMediaStateUpdated;
    public IntPtr remoteBatteryLevelUpdated;
    public IntPtr remotePreferredAspectRatioUpdated;
    public IntPtr signalingDataEmitted;
    public IntPtr error;
    public IntPtr userData;
  }

  public static int StateCallbackCount;
  public static int SignalBarsCallbackCount;
  public static int AudioCallbackCount;
  public static int RemoteMediaStateCallbackCount;
  public static int RemoteBatteryCallbackCount;
  public static int RemoteAspectRatioCallbackCount;
  public static int SignalingCallbackCount;
  public static int ErrorCallbackCount;

  public static readonly StateCallback StateHandler = OnState;
  public static readonly SignalBarsCallback SignalBarsHandler = OnSignalBars;
  public static readonly AudioCallback AudioHandler = OnAudio;
  public static readonly RemoteMediaStateCallback RemoteMediaStateHandler = OnRemoteMediaState;
  public static readonly RemoteBatteryCallback RemoteBatteryHandler = OnRemoteBattery;
  public static readonly RemoteAspectRatioCallback RemoteAspectRatioHandler = OnRemoteAspectRatio;
  public static readonly SignalingCallback SignalingHandler = OnSignaling;
  public static readonly ErrorCallback ErrorHandler = OnError;

  public static void OnState(IntPtr userData, int state) { StateCallbackCount++; }
  public static void OnSignalBars(IntPtr userData, int bars) { SignalBarsCallbackCount++; }
  public static void OnAudio(IntPtr userData, float level) { AudioCallbackCount++; }
  public static void OnRemoteMediaState(IntPtr userData, int audio, int video) { RemoteMediaStateCallbackCount++; }
  public static void OnRemoteBattery(IntPtr userData, int isLow) { RemoteBatteryCallbackCount++; }
  public static void OnRemoteAspectRatio(IntPtr userData, float ratio) { RemoteAspectRatioCallbackCount++; }
  public static void OnSignaling(IntPtr userData, IntPtr data, UInt32 size) { SignalingCallbackCount++; }
  public static void OnError(IntPtr userData, IntPtr message) { ErrorCallbackCount++; }

  [StructLayout(LayoutKind.Sequential)]
  public struct Protocol {
    public int udpP2p;
    public int udpReflector;
    public int minLayer;
    public int maxLayer;
    public IntPtr libraryVersions;
    public UInt32 libraryVersionCount;
  }

  [StructLayout(LayoutKind.Sequential)]
  public struct Descriptor {
    public IntPtr version;
    public IntPtr protocol;
    public IntPtr servers;
    public UInt32 serverCount;
    public IntPtr encryptionKey;
    public UInt32 encryptionKeySize;
    public int isOutgoing;
    public int enableP2p;
    public double initializationTimeoutSeconds;
    public double receiveTimeoutSeconds;
    public IntPtr customParameters;
    public IntPtr audioInputDeviceId;
    public IntPtr audioOutputDeviceId;
  }

  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  public static extern bool SetDllDirectory(string path);

  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
  public static extern IntPtr LoadLibrary(string path);

  [DllImport("kernel32.dll", SetLastError = true)]
  public static extern IntPtr GetProcAddress(IntPtr module, string name);

  [DllImport("kernel32.dll")]
  public static extern bool FreeLibrary(IntPtr module);

  [DllImport("tg_calls_native.dll")]
  public static extern int tg_calls_engine_init();

  [DllImport("tg_calls_native.dll")]
  public static extern void tg_calls_engine_shutdown();

  [DllImport("tg_calls_native.dll")]
  public static extern IntPtr tg_calls_create(IntPtr descriptor, IntPtr callbacks);

  [DllImport("tg_calls_native.dll")]
  public static extern int tg_calls_receive_signaling_data(IntPtr handle, IntPtr data, UInt32 size);

  [DllImport("tg_calls_native.dll")]
  public static extern int tg_calls_set_muted(IntPtr handle, int muted);

  [DllImport("tg_calls_native.dll")]
  public static extern int tg_calls_set_audio_input_device(IntPtr handle, IntPtr deviceId);

  [DllImport("tg_calls_native.dll")]
  public static extern int tg_calls_set_audio_output_device(IntPtr handle, IntPtr deviceId);

  [DllImport("tg_calls_native.dll")]
  public static extern int tg_calls_set_output_ducking(IntPtr handle, int enabled);

  [DllImport("tg_calls_native.dll")]
  public static extern int tg_calls_set_output_gain_control(IntPtr handle, int enabled);

  [DllImport("tg_calls_native.dll")]
  public static extern int tg_calls_destroy(IntPtr handle);
}
'@
Add-Type -TypeDefinition $nativeCode
[TelegramCallsBundleNative]::SetDllDirectory($bundle) | Out-Null
$module = [TelegramCallsBundleNative]::LoadLibrary($callsDll)
if ($module -eq [IntPtr]::Zero) {
  throw "LoadLibrary failed for $callsDll"
}

$exports = @(
  'tg_calls_engine_init',
  'tg_calls_engine_shutdown',
  'tg_calls_create',
  'tg_calls_receive_signaling_data',
  'tg_calls_set_muted',
  'tg_calls_set_audio_input_device',
  'tg_calls_set_audio_output_device',
  'tg_calls_set_output_ducking',
  'tg_calls_set_output_gain_control',
  'tg_calls_destroy'
)
foreach ($export in $exports) {
  if ([TelegramCallsBundleNative]::GetProcAddress($module, $export) -eq [IntPtr]::Zero) {
    throw "Missing C ABI export: $export"
  }
}
Write-Host "LoadLibrary and 10 C ABI exports: PASS"

$version = [Runtime.InteropServices.Marshal]::StringToHGlobalAnsi('13.0.0')
$versionArray = [Runtime.InteropServices.Marshal]::AllocHGlobal([IntPtr]::Size)
$protocolTemplate = New-Object TelegramCallsBundleNative+Protocol
$descriptorTemplate = New-Object TelegramCallsBundleNative+Descriptor
$callbacksTemplate = New-Object TelegramCallsBundleNative+Callbacks
$protocolMemory = [Runtime.InteropServices.Marshal]::AllocHGlobal([Runtime.InteropServices.Marshal]::SizeOf($protocolTemplate))
$descriptorMemory = [Runtime.InteropServices.Marshal]::AllocHGlobal([Runtime.InteropServices.Marshal]::SizeOf($descriptorTemplate))
$key = [Runtime.InteropServices.Marshal]::AllocHGlobal(256)
$custom = [Runtime.InteropServices.Marshal]::StringToHGlobalAnsi('')
$callbacksMemory = [Runtime.InteropServices.Marshal]::AllocHGlobal(
  [Runtime.InteropServices.Marshal]::SizeOf($callbacksTemplate))
$handle = [IntPtr]::Zero
try {
  [Runtime.InteropServices.Marshal]::WriteIntPtr($versionArray, $version)
  for ($i = 0; $i -lt 256; $i++) {
    [Runtime.InteropServices.Marshal]::WriteByte($key, $i, 0)
  }
  $protocol = New-Object TelegramCallsBundleNative+Protocol
  $protocol.udpP2p = 1
  $protocol.udpReflector = 1
  $protocol.minLayer = 65
  $protocol.maxLayer = 92
  $protocol.libraryVersions = $versionArray
  $protocol.libraryVersionCount = 1
  [Runtime.InteropServices.Marshal]::StructureToPtr($protocol, $protocolMemory, $false)

  $descriptor = New-Object TelegramCallsBundleNative+Descriptor
  $descriptor.version = $version
  $descriptor.protocol = $protocolMemory
  $descriptor.encryptionKey = $key
  $descriptor.encryptionKeySize = 256
  $descriptor.isOutgoing = 1
  $descriptor.enableP2p = 1
  $descriptor.initializationTimeoutSeconds = 15
  $descriptor.receiveTimeoutSeconds = 20
  $descriptor.customParameters = $custom
  [Runtime.InteropServices.Marshal]::StructureToPtr($descriptor, $descriptorMemory, $false)

  $callbacks = New-Object TelegramCallsBundleNative+Callbacks
  $callbacks.stateUpdated = [Runtime.InteropServices.Marshal]::GetFunctionPointerForDelegate([TelegramCallsBundleNative]::StateHandler)
  $callbacks.signalBarsUpdated = [Runtime.InteropServices.Marshal]::GetFunctionPointerForDelegate([TelegramCallsBundleNative]::SignalBarsHandler)
  $callbacks.audioLevelUpdated = [Runtime.InteropServices.Marshal]::GetFunctionPointerForDelegate([TelegramCallsBundleNative]::AudioHandler)
  $callbacks.remoteMediaStateUpdated = [Runtime.InteropServices.Marshal]::GetFunctionPointerForDelegate([TelegramCallsBundleNative]::RemoteMediaStateHandler)
  $callbacks.remoteBatteryLevelUpdated = [Runtime.InteropServices.Marshal]::GetFunctionPointerForDelegate([TelegramCallsBundleNative]::RemoteBatteryHandler)
  $callbacks.remotePreferredAspectRatioUpdated = [Runtime.InteropServices.Marshal]::GetFunctionPointerForDelegate([TelegramCallsBundleNative]::RemoteAspectRatioHandler)
  $callbacks.signalingDataEmitted = [Runtime.InteropServices.Marshal]::GetFunctionPointerForDelegate([TelegramCallsBundleNative]::SignalingHandler)
  $callbacks.error = [Runtime.InteropServices.Marshal]::GetFunctionPointerForDelegate([TelegramCallsBundleNative]::ErrorHandler)
  [Runtime.InteropServices.Marshal]::StructureToPtr($callbacks, $callbacksMemory, $false)

  $init = [TelegramCallsBundleNative]::tg_calls_engine_init()
  if ($init -ne 0) { throw "tg_calls_engine_init returned $init" }
  $invalidMute = [TelegramCallsBundleNative]::tg_calls_set_muted([IntPtr]::Zero, 1)
  $invalidSignal = [TelegramCallsBundleNative]::tg_calls_receive_signaling_data([IntPtr]::Zero, [IntPtr]::Zero, 0)
  if ($invalidMute -eq 0 -or $invalidSignal -eq 0) {
    throw "invalid-handle calls unexpectedly returned success (mute=$invalidMute signal=$invalidSignal)"
  }
  $handle = [TelegramCallsBundleNative]::tg_calls_create($descriptorMemory, $callbacksMemory)
  if ($handle -eq [IntPtr]::Zero) { throw 'tg_calls_create returned null' }
  foreach ($operation in @(
      @{ Name = 'mute'; Result = [TelegramCallsBundleNative]::tg_calls_set_muted($handle, 1) },
      @{ Name = 'unmute'; Result = [TelegramCallsBundleNative]::tg_calls_set_muted($handle, 0) },
      @{ Name = 'input-device'; Result = [TelegramCallsBundleNative]::tg_calls_set_audio_input_device($handle, [IntPtr]::Zero) },
      @{ Name = 'output-device'; Result = [TelegramCallsBundleNative]::tg_calls_set_audio_output_device($handle, [IntPtr]::Zero) },
      @{ Name = 'ducking'; Result = [TelegramCallsBundleNative]::tg_calls_set_output_ducking($handle, 1) },
      @{ Name = 'gain-control'; Result = [TelegramCallsBundleNative]::tg_calls_set_output_gain_control($handle, 1) }
    )) {
    if ($operation.Result -ne 0) { throw "valid $($operation.Name) returned $($operation.Result)" }
  }
  $destroy = [TelegramCallsBundleNative]::tg_calls_destroy($handle)
  if ($destroy -ne 0) { throw "tg_calls_destroy returned $destroy" }
  $handle = [IntPtr]::Zero
  [TelegramCallsBundleNative]::tg_calls_engine_shutdown()
  Write-Host "Engine init, invalid-handle rejection, callback table, audio controls, create/destroy, shutdown: PASS"
}
finally {
  if ($handle -ne [IntPtr]::Zero) {
    [TelegramCallsBundleNative]::tg_calls_destroy($handle) | Out-Null
  }
  [Runtime.InteropServices.Marshal]::FreeHGlobal($version)
  [Runtime.InteropServices.Marshal]::FreeHGlobal($versionArray)
  [Runtime.InteropServices.Marshal]::FreeHGlobal($protocolMemory)
  [Runtime.InteropServices.Marshal]::FreeHGlobal($descriptorMemory)
  [Runtime.InteropServices.Marshal]::FreeHGlobal($key)
  [Runtime.InteropServices.Marshal]::FreeHGlobal($custom)
  [Runtime.InteropServices.Marshal]::FreeHGlobal($callbacksMemory)
  [TelegramCallsBundleNative]::FreeLibrary($module) | Out-Null
}
