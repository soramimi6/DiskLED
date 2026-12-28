unit uSettings;

{ DiskLED.ini: prefer exe directory; fall back to %AppData%\DiskLED when needed. }

interface

uses
  uMetricsTypes;

type
  TAppSettings = class
  private
    FFilePath: string;
    FMode: string;
    FStayOnTop: Boolean;
    FHideOnFullScreen: Boolean;
    FFps: Integer;
    FWindowX: Integer;
    FWindowY: Integer;
    FStartup: Boolean;
    FScale: Integer;
    FOpacity: Integer;
    FWatchEnabled: Boolean;
    FWatchCpuLevel: Integer;
    FDiskSpaceWatch: Boolean;
    FDiskSpacePct: Integer;
    FLanguage: string;
    FLastRunVersion: string;
    FStartupPromptDisabled: Boolean;
    FIniExisted: Boolean;
    FCompact: Boolean;
    FWindowHidden: Boolean;
    FTrayLed: Boolean;
    FTrayLedType: string;
    FTrayLedTypeNet: string;
    FTrayLedDisk: Boolean;
    FTrayLedNet: Boolean;
    FTrayLedDrives: TDriveFlags;
    FTrayLedTotal: Boolean;
    FGraphRateHz: Double;
    FSpeedScale: TSpeedScale;
    FPingEnabled: Boolean;
    FPingIntervalSec: Integer;
    FPingAutoGateway: Boolean;
    FPingHost: string;
    FPingFairMs: Integer;
    FPingSlowMs: Integer;
    FPingTimeoutMs: Integer;
    FDashboardOpen: Boolean;
    FDashboardX: Integer;
    FDashboardY: Integer;
    FDashboardW: Integer;
    FDashboardH: Integer;
    FDashboardMaximized: Boolean;
    FDashboardProcessIntervalSec: Integer;
    FDashboardRouteIntervalMin: Integer;
    FDashboardRouteLookupAs: Boolean;
    FUpdateEnabled: Boolean;
    FUpdateLastNotified: string;
    FUpdateLatestKnown: string;
    class function ExeIniPath: string; static;
    class function AppDataIniPath: string; static;
    class function CanWriteDir(const ADir: string): Boolean; static;
    class function ExistingIniPath: string; static;
    procedure ResolvePath;
    procedure ApplyDefaults;
    procedure Normalize;
  public
    constructor Create;
    procedure Load;
    procedure Save;
    { Reads only [General] Language from whichever ini already exists, without
      constructing the full object. DiskLED.dpr needs the UI language before
      Application.CreateForm (which is what triggers a full Load). Returns
      'auto' / 'ja' / 'en'. }
    class function ReadLanguagePref: string; static;
    property FilePath: string read FFilePath;
    property Mode: string read FMode write FMode;
    property StayOnTop: Boolean read FStayOnTop write FStayOnTop;
    { Hide the gadget while a full-screen app covers its monitor. }
    property HideOnFullScreen: Boolean read FHideOnFullScreen
      write FHideOnFullScreen;
    property Fps: Integer read FFps write FFps;
    property WindowX: Integer read FWindowX write FWindowX;
    property WindowY: Integer read FWindowY write FWindowY;
    property Startup: Boolean read FStartup write FStartup;
    { Gadget display scale, integer percent. 0 = automatic (from monitor DPI);
      100/150/200 = user-pinned fixed scale. Dashboard is unaffected. }
    property Scale: Integer read FScale write FScale;
    { Gadget window opacity in percent, 10..100 in steps of 10. }
    property Opacity: Integer read FOpacity write FOpacity;
    { Watchdog notices for CPU, memory and network. }
    property WatchEnabled: Boolean read FWatchEnabled write FWatchEnabled;
    { CPU threshold level: 0 low, 1 medium, 2 high. }
    property WatchCpuLevel: Integer read FWatchCpuLevel write FWatchCpuLevel;
    { Low disk space notice, and its free-space threshold (5/10/15/20 %). }
    property DiskSpaceWatch: Boolean read FDiskSpaceWatch write FDiskSpaceWatch;
    property DiskSpacePct: Integer read FDiskSpacePct write FDiskSpacePct;
    { UI language preference: 'auto' (follow OS), 'ja', or 'en'. Applied only
      at startup (see uAppStrings.InitAppLanguage); a change needs a restart. }
    property Language: string read FLanguage write FLanguage;
    { Version that last ran with this ini ('' before 3.3.1). Compared with the
      running version to detect the first start after an upgrade. }
    property LastRunVersion: string read FLastRunVersion write FLastRunVersion;
    { "Don't show again" on the post-upgrade startup prompt. }
    property StartupPromptDisabled: Boolean read FStartupPromptDisabled
      write FStartupPromptDisabled;
    { The ini file existed when Load ran. False on a clean install, even after
      the first Save has created the file. }
    property IniExisted: Boolean read FIniExisted;
    { Window size preference (compact/full), independent of WindowHidden. }
    property Compact: Boolean read FCompact write FCompact;
    { Main window hidden (tray-only display). Orthogonal to TrayLed: the
      window can be hidden with the LED on ("tray LED only"), but not hidden
      with the LED off (Normalize forces TrayLed := True whenever this is
      True — there would be nothing left to show). }
    property WindowHidden: Boolean read FWindowHidden write FWindowHidden;
    { Tray icon shows the activity LED instead of the fixed app icon.
      Independent of WindowHidden: the window can stay visible while the
      tray also shows the LED ("window + tray LED"). }
    property TrayLed: Boolean read FTrayLed write FTrayLed;
    { Tray LED colors, skin-independent: 'green' / 'blue' / 'red' / 'yellow'.
      Assets live under assets/tray/<type>/. TrayLedType colors the disk LEDs
      (total and per-drive), TrayLedTypeNet the network LED; an ini without
      LedTypeNet (before 3.3.0) gives the network LED the disk color. }
    property TrayLedType: string read FTrayLedType write FTrayLedType;
    property TrayLedTypeNet: string read FTrayLedTypeNet write FTrayLedTypeNet;
    { Which activity the tray LED reflects. Both may be on at once: a second
      tray icon appears for whichever of the two is not the primary display
      (see TMainForm.PrimarySourceIsDisk). Normalize forces at least one on
      whenever TrayLed is on. }
    property TrayLedDisk: Boolean read FTrayLedDisk write FTrayLedDisk;
    property TrayLedNet: Boolean read FTrayLedNet write FTrayLedNet;
    property TrayLedDrives: TDriveFlags read FTrayLedDrives write FTrayLedDrives;
    property TrayLedTotal: Boolean read FTrayLedTotal write FTrayLedTotal;
    property GraphRateHz: Double read FGraphRateHz write FGraphRateHz;
    property SpeedScale: TSpeedScale read FSpeedScale write FSpeedScale;
    property PingEnabled: Boolean read FPingEnabled write FPingEnabled;
    property PingIntervalSec: Integer read FPingIntervalSec write FPingIntervalSec;
    property PingAutoGateway: Boolean read FPingAutoGateway write FPingAutoGateway;
    property PingHost: string read FPingHost write FPingHost;
    property PingFairMs: Integer read FPingFairMs write FPingFairMs;
    property PingSlowMs: Integer read FPingSlowMs write FPingSlowMs;
    property PingTimeoutMs: Integer read FPingTimeoutMs write FPingTimeoutMs;
    property DashboardOpen: Boolean read FDashboardOpen write FDashboardOpen;
    property DashboardX: Integer read FDashboardX write FDashboardX;
    property DashboardY: Integer read FDashboardY write FDashboardY;
    property DashboardW: Integer read FDashboardW write FDashboardW;
    property DashboardH: Integer read FDashboardH write FDashboardH;
    { Restored bounds are 96dpi DIP. Maximized is stored separately so a
      maximized frame is not written as WindowW/WindowH. }
    property DashboardMaximized: Boolean read FDashboardMaximized write FDashboardMaximized;
    { Process page refresh period: 3, 5 or 10 seconds. }
    property DashboardProcessIntervalSec: Integer read FDashboardProcessIntervalSec
      write FDashboardProcessIntervalSec;
    { Ping/route page automatic re-measurement: 0 (off), 1, 5 or 10 minutes. }
    property DashboardRouteIntervalMin: Integer read FDashboardRouteIntervalMin
      write FDashboardRouteIntervalMin;
    { Ping/route page: look up each global hop's AS number and operator via
      Team Cymru's DNS service (toggled on the page). Off by default -- it
      sends the route's addresses to a third party. }
    property DashboardRouteLookupAs: Boolean read FDashboardRouteLookupAs
      write FDashboardRouteLookupAs;
    { GitHub Latest check at startup. LastNotified is balloon-once; LatestKnown keeps the menu. }
    property UpdateEnabled: Boolean read FUpdateEnabled write FUpdateEnabled;
    property UpdateLastNotified: string read FUpdateLastNotified write FUpdateLastNotified;
    property UpdateLatestKnown: string read FUpdateLatestKnown write FUpdateLatestKnown;
  end;

implementation

uses
  System.SysUtils,
  System.IniFiles;

const
  CIniName = 'DiskLED.ini';

function NormalizeLang(const AValue: string): string;
begin
  Result := LowerCase(Trim(AValue));
  if (Result <> 'ja') and (Result <> 'en') then
    Result := 'auto';
end;

function NormalizeTrayLedType(const AValue: string): string;
begin
  Result := LowerCase(Trim(AValue));
  if (Result <> 'green') and (Result <> 'blue') and (Result <> 'red') and
    (Result <> 'yellow') then
    Result := 'green';
end;

{ Comma-separated drive letters such as 'C:,D:'; anything else is ignored. }
function DriveFlagsFromString(const AValue: string): TDriveFlags;
var
  Part, Item: string;
  Letter: Char;
begin
  Result := Default(TDriveFlags);
  for Part in AValue.Split([',']) do
  begin
    Item := UpperCase(Trim(Part));
    if (Length(Item) = 2) and (Item[2] = ':') and CharInSet(Item[1], ['A'..'Z']) then
    begin
      Letter := Item[1];
      Result[Letter] := True;
    end;
  end;
end;

function DriveFlagsToString(const AFlags: TDriveFlags): string;
var
  Letter: TDriveLetter;
begin
  Result := '';
  for Letter := Low(TDriveLetter) to High(TDriveLetter) do
    if AFlags[Letter] then
    begin
      if Result <> '' then
        Result := Result + ',';
      Result := Result + Letter + ':';
    end;
end;

{ Legacy 3.2.0-pre-release single-choice key ('disk' / 'net'), migrated into
  the TrayLedDisk/TrayLedNet pair. }
procedure LegacyLedSourceToFlags(const AValue: string; out ADisk, ANet: Boolean);
begin
  if SameText(Trim(AValue), 'net') then
  begin
    ADisk := False;
    ANet := True;
  end
  else
  begin
    ADisk := True;
    ANet := False;
  end;
end;

class function TAppSettings.ExeIniPath: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + CIniName;
end;

class function TAppSettings.AppDataIniPath: string;
begin
  Result := IncludeTrailingPathDelimiter(GetEnvironmentVariable('APPDATA')) +
    'DiskLED' + PathDelim + CIniName;
end;

class function TAppSettings.CanWriteDir(const ADir: string): Boolean;
var
  Probe: string;
  H: TextFile;
begin
  Result := False;
  if ADir = '' then
    Exit;
  try
    if not DirectoryExists(ADir) then
      ForceDirectories(ADir);
    Probe := IncludeTrailingPathDelimiter(ADir) + '~diskled_write_probe.tmp';
    AssignFile(H, Probe);
    Rewrite(H);
    Write(H, 'ok');
    CloseFile(H);
    DeleteFile(Probe);
    Result := True;
  except
    Result := False;
    try
      if FileExists(Probe) then
        DeleteFile(Probe);
    except
    end;
  end;
end;

class function TAppSettings.ExistingIniPath: string;
begin
  if FileExists(ExeIniPath) then
    Result := ExeIniPath
  else if FileExists(AppDataIniPath) then
    Result := AppDataIniPath
  else
    Result := '';
end;

class function TAppSettings.ReadLanguagePref: string;
var
  Path: string;
  Ini: TMemIniFile;
begin
  Result := 'auto';
  Path := ExistingIniPath;
  if Path = '' then
    Exit;
  Ini := TMemIniFile.Create(Path);
  try
    Result := NormalizeLang(Ini.ReadString('General', 'Language', 'auto'));
  finally
    Ini.Free;
  end;
end;

constructor TAppSettings.Create;
begin
  inherited Create;
  ApplyDefaults;
  ResolvePath;
end;

procedure TAppSettings.ApplyDefaults;
begin
  FMode := 'original';
  FStayOnTop := True;
  FHideOnFullScreen := False;
  FFps := 15;
  FWindowX := 100;
  FWindowY := 100;
  FStartup := False;
  FScale := 0;
  FOpacity := 100;
  FWatchEnabled := False;
  FWatchCpuLevel := 1;
  FDiskSpaceWatch := False;
  FDiskSpacePct := 10;
  FLanguage := 'auto';
  FLastRunVersion := '';
  FStartupPromptDisabled := False;
  FCompact := True;
  FWindowHidden := False;
  FTrayLed := False;
  FTrayLedType := 'green';
  FTrayLedTypeNet := 'green';
  FTrayLedDisk := True;
  FTrayLedNet := False;
  FTrayLedDrives := Default(TDriveFlags);
  { On by default: the total LED is what every version before 3.3.0 showed,
    so it stays put when per-drive LEDs are added (and an ini from those
    versions, which has no LedTotal key, keeps it too). }
  FTrayLedTotal := True;
  FGraphRateHz := 1.0;
  FSpeedScale := ssLinear;
  FPingEnabled := True;
  FPingIntervalSec := 300;
  FPingAutoGateway := False;
  FPingHost := 'mg6.jp';
  FPingFairMs := 200;
  FPingSlowMs := 500;
  FPingTimeoutMs := 1000;
  FDashboardOpen := False;
  FDashboardX := 100;
  FDashboardY := 100;
  FDashboardW := 960;
  FDashboardH := 720;
  FDashboardMaximized := False;
  FDashboardProcessIntervalSec := 3;
  FDashboardRouteIntervalMin := 0;
  FDashboardRouteLookupAs := False;
  FUpdateEnabled := True;
  FUpdateLastNotified := '';
  FUpdateLatestKnown := '';
end;

procedure TAppSettings.ResolvePath;
var
  ExePath, AppPath, ExeDir: string;
begin
  ExePath := ExeIniPath;
  AppPath := AppDataIniPath;
  if FileExists(ExePath) then
    FFilePath := ExePath
  else if FileExists(AppPath) then
    FFilePath := AppPath
  else
  begin
    ExeDir := ExtractFilePath(ExePath);
    if CanWriteDir(ExeDir) then
      FFilePath := ExePath
    else
    begin
      ForceDirectories(ExtractFilePath(AppPath));
      FFilePath := AppPath;
    end;
  end;
end;

procedure TAppSettings.Normalize;
begin
  if not ((FFps = 10) or (FFps = 15) or (FFps = 20)) then
    FFps := 15;
  if not ((FScale = 0) or (FScale = 100) or (FScale = 150) or (FScale = 200)) then
    FScale := 0;
  if FOpacity < 10 then
    FOpacity := 10
  else if FOpacity > 100 then
    FOpacity := 100;
  FOpacity := ((FOpacity + 5) div 10) * 10;
  if (FWatchCpuLevel < 0) or (FWatchCpuLevel > 2) then
    FWatchCpuLevel := 1;
  if not ((FDiskSpacePct = 5) or (FDiskSpacePct = 10) or (FDiskSpacePct = 15) or
    (FDiskSpacePct = 20)) then
    FDiskSpacePct := 10;
  FLanguage := NormalizeLang(FLanguage);
  FTrayLedType := NormalizeTrayLedType(FTrayLedType);
  FTrayLedTypeNet := NormalizeTrayLedType(FTrayLedTypeNet);
  if not (FTrayLedDisk or FTrayLedNet) then
    FTrayLedDisk := True;
  if Abs(FGraphRateHz - 2.0) < 0.01 then
    FGraphRateHz := 2.0
  else if Abs(FGraphRateHz - 0.5) < 0.01 then
    FGraphRateHz := 0.5
  else
    FGraphRateHz := 1.0;
  if FSpeedScale <> ssLog then
    FSpeedScale := ssLinear;
  if not ((FDashboardProcessIntervalSec = 3) or (FDashboardProcessIntervalSec = 5) or
    (FDashboardProcessIntervalSec = 10)) then
    FDashboardProcessIntervalSec := 3;
  if not ((FDashboardRouteIntervalMin = 0) or (FDashboardRouteIntervalMin = 1) or
    (FDashboardRouteIntervalMin = 5) or (FDashboardRouteIntervalMin = 10)) then
    FDashboardRouteIntervalMin := 0;
  if FPingIntervalSec < 300 then
    FPingIntervalSec := 300;
  if Trim(FPingHost) = '' then
    FPingHost := 'mg6.jp';
  if FPingFairMs < 1 then
    FPingFairMs := 200;
  if FPingSlowMs <= FPingFairMs then
    FPingSlowMs := FPingFairMs + 1;
  if FPingTimeoutMs <= FPingSlowMs then
    FPingTimeoutMs := FPingSlowMs + 1;
  if Trim(FMode) = '' then
    FMode := 'original';
  { A hidden window with no tray LED would leave nothing on screen at all. }
  if FWindowHidden then
    FTrayLed := True;
  { Dashboard size/pos are 96dpi DIP. Clamp leftover physical pixels from
    earlier PMv2 builds that stored window pixels instead of DIP. }
  if FDashboardW > 3840 then
    FDashboardW := 960;
  if FDashboardH > 2400 then
    FDashboardH := 720;
  if FDashboardW < 800 then
    FDashboardW := 800;
  if FDashboardH < 600 then
    FDashboardH := 600;
end;

procedure TAppSettings.Load;
var
  Ini: TMemIniFile;
  SizeStr: string;
begin
  ApplyDefaults;
  ResolvePath;
  FIniExisted := FileExists(FFilePath);
  if not FIniExisted then
  begin
    Normalize;
    Exit;
  end;

  Ini := TMemIniFile.Create(FFilePath);
  try
    FMode := Ini.ReadString('General', 'Mode', FMode);
    FStayOnTop := Ini.ReadBool('General', 'StayOnTop', FStayOnTop);
    FHideOnFullScreen := Ini.ReadBool('General', 'HideOnFullScreen',
      FHideOnFullScreen);
    FFps := Ini.ReadInteger('General', 'Fps', FFps);
    FWindowX := Ini.ReadInteger('General', 'WindowX', FWindowX);
    FWindowY := Ini.ReadInteger('General', 'WindowY', FWindowY);
    FStartup := Ini.ReadBool('General', 'Startup', FStartup);
    FScale := Ini.ReadInteger('General', 'Scale', FScale);
    FOpacity := Ini.ReadInteger('General', 'Opacity', FOpacity);
    FWatchEnabled := Ini.ReadBool('Watch', 'Enabled', FWatchEnabled);
    FWatchCpuLevel := Ini.ReadInteger('Watch', 'CpuLevel', FWatchCpuLevel);
    FDiskSpaceWatch := Ini.ReadBool('Watch', 'DiskSpace', FDiskSpaceWatch);
    FDiskSpacePct := Ini.ReadInteger('Watch', 'DiskSpacePct', FDiskSpacePct);
    FLanguage := Ini.ReadString('General', 'Language', FLanguage);
    FLastRunVersion := Trim(Ini.ReadString('General', 'LastRunVersion', FLastRunVersion));
    FStartupPromptDisabled := Ini.ReadBool('General', 'StartupPromptDisabled',
      FStartupPromptDisabled);
    FCompact := Ini.ReadBool('View', 'Compact', FCompact);
    { Size is the legacy (3.1.1) exclusive key; Compact above is read first
      as the fallback for files written before it existed. WindowHidden/
      TrayLed are the current orthogonal pair (3.2.0), read only when Size
      is absent so files already migrated aren't pulled back by a stale key. }
    SizeStr := Trim(Ini.ReadString('View', 'Size', ''));
    if SizeStr <> '' then
    begin
      FWindowHidden := SameText(SizeStr, 'tray');
      FTrayLed := FWindowHidden;
      if SameText(SizeStr, 'full') then
        FCompact := False
      else if SameText(SizeStr, 'compact') then
        FCompact := True;
      { SizeStr = 'tray': FCompact keeps the legacy value read above, which
        is the compact/full state to restore when the window is shown again. }
    end
    else
    begin
      FWindowHidden := Ini.ReadBool('View', 'WindowHidden', FWindowHidden);
      FTrayLed := Ini.ReadBool('Tray', 'Led', FTrayLed);
    end;
    FTrayLedType := Ini.ReadString('Tray', 'LedType', FTrayLedType);
    FTrayLedTypeNet := Ini.ReadString('Tray', 'LedTypeNet', FTrayLedType);
    { LedSource is the legacy (pre-release) single-choice key; LedDisk/LedNet
      are the current pair that lets both be on at once. }
    if Ini.ValueExists('Tray', 'LedSource') then
      LegacyLedSourceToFlags(Ini.ReadString('Tray', 'LedSource', ''), FTrayLedDisk, FTrayLedNet)
    else
    begin
      FTrayLedDisk := Ini.ReadBool('Tray', 'LedDisk', FTrayLedDisk);
      FTrayLedNet := Ini.ReadBool('Tray', 'LedNet', FTrayLedNet);
    end;
    FTrayLedDrives := DriveFlagsFromString(Ini.ReadString('Tray', 'LedDrives', ''));
    FTrayLedTotal := Ini.ReadBool('Tray', 'LedTotal', FTrayLedTotal);
    FGraphRateHz := Ini.ReadFloat('View', 'GraphRateHz', FGraphRateHz);
    if SameText(Trim(Ini.ReadString('View', 'SpeedScale', 'linear')), 'log') then
      FSpeedScale := ssLog
    else
      FSpeedScale := ssLinear;
    FPingEnabled := Ini.ReadBool('Ping', 'Enabled', FPingEnabled);
    FPingIntervalSec := Ini.ReadInteger('Ping', 'IntervalSec', FPingIntervalSec);
    FPingAutoGateway := Ini.ReadBool('Ping', 'AutoGateway', FPingAutoGateway);
    FPingHost := Ini.ReadString('Ping', 'Host', FPingHost);
    FPingFairMs := Ini.ReadInteger('Ping', 'ThresholdFairMs', FPingFairMs);
    FPingSlowMs := Ini.ReadInteger('Ping', 'ThresholdSlowMs', FPingSlowMs);
    FPingTimeoutMs := Ini.ReadInteger('Ping', 'ThresholdTimeoutMs', FPingTimeoutMs);
    FDashboardOpen := Ini.ReadBool('Dashboard', 'Open', FDashboardOpen);
    FDashboardX := Ini.ReadInteger('Dashboard', 'WindowX', FDashboardX);
    FDashboardY := Ini.ReadInteger('Dashboard', 'WindowY', FDashboardY);
    FDashboardW := Ini.ReadInteger('Dashboard', 'WindowW', FDashboardW);
    FDashboardH := Ini.ReadInteger('Dashboard', 'WindowH', FDashboardH);
    FDashboardMaximized := Ini.ReadBool('Dashboard', 'Maximized', FDashboardMaximized);
    FDashboardProcessIntervalSec := Ini.ReadInteger('Dashboard', 'ProcessIntervalSec',
      FDashboardProcessIntervalSec);
    FDashboardRouteIntervalMin := Ini.ReadInteger('Dashboard', 'RouteIntervalMin',
      FDashboardRouteIntervalMin);
    FDashboardRouteLookupAs := Ini.ReadBool('Dashboard', 'RouteLookupAs',
      FDashboardRouteLookupAs);
    FUpdateEnabled := Ini.ReadBool('Update', 'Enabled', FUpdateEnabled);
    FUpdateLastNotified := Trim(Ini.ReadString('Update', 'LastNotified', FUpdateLastNotified));
    FUpdateLatestKnown := Trim(Ini.ReadString('Update', 'LatestKnown', FUpdateLatestKnown));
  finally
    Ini.Free;
  end;
  Normalize;
end;

procedure TAppSettings.Save;
var
  Ini: TMemIniFile;
  Dir: string;
begin
  Normalize;
  Dir := ExtractFilePath(FFilePath);
  if not DirectoryExists(Dir) then
    ForceDirectories(Dir);

  if SameText(FFilePath, ExeIniPath) and (not CanWriteDir(Dir)) then
  begin
    FFilePath := AppDataIniPath;
    ForceDirectories(ExtractFilePath(FFilePath));
  end;

  Ini := TMemIniFile.Create(FFilePath);
  try
    Ini.WriteString('General', 'Mode', FMode);
    Ini.WriteBool('General', 'StayOnTop', FStayOnTop);
    Ini.WriteBool('General', 'HideOnFullScreen', FHideOnFullScreen);
    Ini.WriteInteger('General', 'Fps', FFps);
    Ini.WriteInteger('General', 'WindowX', FWindowX);
    Ini.WriteInteger('General', 'WindowY', FWindowY);
    Ini.WriteBool('General', 'Startup', FStartup);
    Ini.WriteInteger('General', 'Scale', FScale);
    Ini.WriteInteger('General', 'Opacity', FOpacity);
    Ini.WriteBool('Watch', 'Enabled', FWatchEnabled);
    Ini.WriteInteger('Watch', 'CpuLevel', FWatchCpuLevel);
    Ini.WriteBool('Watch', 'DiskSpace', FDiskSpaceWatch);
    Ini.WriteInteger('Watch', 'DiskSpacePct', FDiskSpacePct);
    Ini.WriteString('General', 'Language', FLanguage);
    Ini.WriteString('General', 'LastRunVersion', FLastRunVersion);
    Ini.WriteBool('General', 'StartupPromptDisabled', FStartupPromptDisabled);
    Ini.WriteBool('View', 'Compact', FCompact);
    Ini.WriteBool('View', 'WindowHidden', FWindowHidden);
    { Delete the legacy exclusive key: once this file is saved under the new
      orthogonal schema, a leftover Size=tray/compact/full would keep Load's
      migration branch active forever and shadow WindowHidden/TrayLed. }
    Ini.DeleteKey('View', 'Size');
    Ini.WriteBool('Tray', 'Led', FTrayLed);
    Ini.WriteString('Tray', 'LedType', FTrayLedType);
    Ini.WriteString('Tray', 'LedTypeNet', FTrayLedTypeNet);
    Ini.WriteBool('Tray', 'LedDisk', FTrayLedDisk);
    Ini.WriteBool('Tray', 'LedNet', FTrayLedNet);
    Ini.WriteString('Tray', 'LedDrives', DriveFlagsToString(FTrayLedDrives));
    Ini.WriteBool('Tray', 'LedTotal', FTrayLedTotal);
    Ini.DeleteKey('Tray', 'LedSource');
    Ini.WriteFloat('View', 'GraphRateHz', FGraphRateHz);
    if FSpeedScale = ssLog then
      Ini.WriteString('View', 'SpeedScale', 'log')
    else
      Ini.WriteString('View', 'SpeedScale', 'linear');
    Ini.WriteBool('Ping', 'Enabled', FPingEnabled);
    Ini.WriteInteger('Ping', 'IntervalSec', FPingIntervalSec);
    Ini.WriteBool('Ping', 'AutoGateway', FPingAutoGateway);
    Ini.WriteString('Ping', 'Host', FPingHost);
    Ini.WriteInteger('Ping', 'ThresholdFairMs', FPingFairMs);
    Ini.WriteInteger('Ping', 'ThresholdSlowMs', FPingSlowMs);
    Ini.WriteInteger('Ping', 'ThresholdTimeoutMs', FPingTimeoutMs);
    Ini.WriteBool('Dashboard', 'Open', FDashboardOpen);
    Ini.WriteInteger('Dashboard', 'WindowX', FDashboardX);
    Ini.WriteInteger('Dashboard', 'WindowY', FDashboardY);
    Ini.WriteInteger('Dashboard', 'WindowW', FDashboardW);
    Ini.WriteInteger('Dashboard', 'WindowH', FDashboardH);
    Ini.WriteBool('Dashboard', 'Maximized', FDashboardMaximized);
    Ini.WriteInteger('Dashboard', 'ProcessIntervalSec', FDashboardProcessIntervalSec);
    Ini.WriteInteger('Dashboard', 'RouteIntervalMin', FDashboardRouteIntervalMin);
    Ini.WriteBool('Dashboard', 'RouteLookupAs', FDashboardRouteLookupAs);
    Ini.WriteBool('Update', 'Enabled', FUpdateEnabled);
    Ini.WriteString('Update', 'LastNotified', FUpdateLastNotified);
    Ini.WriteString('Update', 'LatestKnown', FUpdateLatestKnown);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

end.
