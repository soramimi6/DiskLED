unit uWatchdog;

{ Watches processes, the internet connection and free disk space on its own
  thread and reports what uWatchRules decides to notify. Exists only while one
  of the two watches is enabled. }

interface

uses
  System.Classes,
  System.SyncObjs,
  uWatchRules;

type
  TWatchNotify = procedure(const AEvent: TWatchEvent) of object;

  TWatchOptions = record
    { CPU, memory and network notices. }
    Activity: Boolean;
    CpuThresholdPct: Integer;
    DiskSpace: Boolean;
    DiskPct: Integer;
  end;

  TWatchdog = class(TThread)
  private
    FOptions: TWatchOptions;
    FOnNotify: TWatchNotify;
    FWake: TEvent;
    procedure CheckDrives(ARules: TDiskRules);
    procedure Deliver(const AEvent: TWatchEvent);
    procedure WatchLoop;
  protected
    procedure Execute; override;
  public
    { AOnNotify runs on the main thread. }
    constructor Create(const AOptions: TWatchOptions; AOnNotify: TWatchNotify);
    destructor Destroy; override;
  end;

{ The notice as one line of text in the UI language. }
function WatchEventText(const AEvent: TWatchEvent): string;

implementation

uses
  System.SysUtils,
  System.Variants,
  System.Win.ComObj,
  System.Generics.Collections,
  Winapi.Windows,
  Winapi.ActiveX,
  uProcessCollector,
  uAppStrings;

const
  CSampleMs = 5000;
  CDriveEveryMs = 60000;
  { A longer pause between two samples means sleep or a stall. }
  CGapMs = 20000;
  CLSID_NetworkListManager: TGUID = '{DCB00C01-570F-4A9B-8D69-199FDBA5723B}';

function WatchEventText(const AEvent: TWatchEvent): string;
begin
  case AEvent.Kind of
    wkCpu:
      Result := Format(S('watch.cpu'), [AEvent.Subject, AEvent.Value]);
    wkMem:
      Result := Format(S('watch.mem'),
        [AEvent.Subject, Format('%.1f GB', [AEvent.Value / (1 shl 30)])]);
    wkNetUp:
      Result := S('watch.net_up');
    wkNetDown:
      Result := S('watch.net_down');
  else
    Result := Format(S('watch.disk'), [AEvent.Subject, AEvent.Value]);
  end;
end;

constructor TWatchdog.Create(const AOptions: TWatchOptions; AOnNotify: TWatchNotify);
begin
  FOptions := AOptions;
  FOnNotify := AOnNotify;
  FWake := TEvent.Create(nil, True, False, '');
  inherited Create(False);
end;

destructor TWatchdog.Destroy;
begin
  Terminate;
  FWake.SetEvent;
  { WaitFor may run queued notices; Deliver drops them once terminated. }
  WaitFor;
  TThread.RemoveQueuedEvents(Self);
  FWake.Free;
  inherited;
end;

procedure TWatchdog.Deliver(const AEvent: TWatchEvent);
var
  Event: TWatchEvent;
begin
  Event := AEvent;
  TThread.Queue(Self,
    procedure
    begin
      if not Terminated then
        FOnNotify(Event);
    end);
end;

{ Fixed drives only; subst drives (device path "\??\...") are left out. }
procedure TWatchdog.CheckDrives(ARules: TDiskRules);
var
  Letter: Char;
  Root, Dev: string;
  Buf: array[0..1023] of Char;
  Avail, Total, FreeBytes: Int64;
  Mask: DWORD;
begin
  Mask := GetLogicalDrives;
  for Letter := 'A' to 'Z' do
  begin
    if Mask and (1 shl (Ord(Letter) - Ord('A'))) = 0 then
      Continue;
    Root := Letter + ':\';
    if GetDriveType(PChar(Root)) <> DRIVE_FIXED then
      Continue;
    Dev := Letter + ':';
    if (QueryDosDevice(PChar(Dev), Buf, Length(Buf)) > 0) and
      (StrLComp(Buf, '\??\', 4) = 0) then
      Continue;
    if not GetDiskFreeSpaceEx(PChar(Root), Avail, Total, @FreeBytes) or (Total <= 0) then
      Continue;
    ARules.Feed(Letter, FreeBytes / Total * 100, FOptions.DiskPct);
  end;
end;

{ Apart from Execute so that every COM reference, hidden compiler temporaries
  included, is released before CoUninitialize. }
procedure TWatchdog.WatchLoop;
var
  Probe: TProcessProbe;
  Procs: TArray<TProcessSample>;
  Watch: TArray<TWatchProc>;
  ProcRules: TProcessRules;
  NetRules: TNetRules;
  DiskRules: TDiskRules;
  Events: TList<TWatchEvent>;
  Event: TWatchEvent;
  Unk: IUnknown;
  NetList: OleVariant;
  Tick, LastTick, LastDrives: UInt64;
  HasNet: Boolean;
  i: Integer;
begin
  Probe := TProcessProbe.Create;
  ProcRules := TProcessRules.Create;
  NetRules := TNetRules.Create;
  DiskRules := TDiskRules.Create;
  Events := TList<TWatchEvent>.Create;
  try
    HasNet := False;
    if FOptions.Activity and Succeeded(CoCreateInstance(CLSID_NetworkListManager,
      nil, CLSCTX_ALL, IDispatch, Unk)) then
    begin
      NetList := Unk as IDispatch;
      HasNet := True;
    end;
    LastTick := 0;
    LastDrives := 0;
    while not Terminated do
    begin
      try
        Tick := GetTickCount64;
        if (LastTick <> 0) and (Tick - LastTick > CGapMs) then
        begin
          ProcRules.ResetHistory;
          NetRules.ResetPending;
          Probe.Close;
        end;
        LastTick := Tick;

        if FOptions.Activity then
        begin
          if Probe.Sample(Procs) then
          begin
            SetLength(Watch, Length(Procs));
            for i := 0 to High(Procs) do
            begin
              Watch[i].Name := Procs[i].Name;
              Watch[i].Pid := Procs[i].Pid;
              Watch[i].CpuPct := Procs[i].CpuPct / CPUCount;
              Watch[i].MemBytes := Procs[i].MemBytes;
            end;
            ProcRules.Feed(Watch, Tick, FOptions.CpuThresholdPct, Events);
          end;
          if HasNet then
            { Kept apart so a failing query cannot drop the other notices. }
            try
              NetRules.Feed(Boolean(NetList.IsConnectedToInternet), Tick, Events);
            except
              { Skip this sample's network state. }
            end;
        end;

        if FOptions.DiskSpace and
          ((LastDrives = 0) or (Tick - LastDrives >= CDriveEveryMs)) then
        begin
          LastDrives := Tick;
          CheckDrives(DiskRules);
          DiskRules.Flush(FOptions.DiskPct, Events);
        end;

        for Event in Events do
          Deliver(Event);
      except
        { One bad sample must not end the watch. }
      end;
      Events.Clear;
      FWake.WaitFor(CSampleMs);
    end;
  finally
    Events.Free;
    DiskRules.Free;
    NetRules.Free;
    ProcRules.Free;
    Probe.Free;
  end;
end;

procedure TWatchdog.Execute;
var
  ComReady: Boolean;
begin
  ComReady := Succeeded(CoInitializeEx(nil, COINIT_MULTITHREADED));
  try
    WatchLoop;
  finally
    if ComReady then
      CoUninitialize;
  end;
end;

end.
