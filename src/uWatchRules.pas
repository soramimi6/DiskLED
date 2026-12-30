unit uWatchRules;

{ Rules of the watchdog notices (thresholds, durations, repeat suppression),
  kept apart from the collection in uWatchdog. Time is passed in as a tick
  count in milliseconds; nothing here reads the system. }

interface

uses
  System.Generics.Collections;

const
  { Share of the whole machine's CPU one application must hold, by level
    (low / medium / high threshold). }
  CWatchCpuPct: array[0..2] of Integer = (10, 20, 40);
  CWatchDiskPcts: array[0..3] of Integer = (5, 10, 15, 20);
  { Entries kept in the notice log. }
  CWatchLogMax = 20;

type
  TWatchKind = (wkCpu, wkMem, wkNetUp, wkNetDown, wkDisk);

  TWatchEvent = record
    Kind: TWatchKind;
    { Process name (CPU, memory) or drive letters (disk). }
    Subject: string;
    { CPU: threshold percent. Memory: bytes gained. Disk: threshold percent. }
    Value: Int64;
    Time: TDateTime;
  end;

  { One process in one sample. }
  TWatchProc = record
    Name: string;
    Pid: Cardinal;
    { Share of the whole machine, 0..100. }
    CpuPct: Double;
    MemBytes: Int64;
  end;

  TProcessRules = class
  private type
    TMemPoint = record
      Tick: UInt64;
      Bytes: Int64;
    end;
  private
    { Name -> tick since which it has stayed at or above the threshold. }
    FBusySince: TDictionary<string, UInt64>;
    { PID -> memory readings of the last minute. }
    FMem: TObjectDictionary<Cardinal, TList<TMemPoint>>;
    { Kind + name -> tick of the last notice. }
    FNotified: TDictionary<string, UInt64>;
    function Allow(AKind: TWatchKind; const AName: string; ATick: UInt64): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    { Forgets the running durations (not the repeat suppression), after a gap
      in sampling such as sleep. }
    procedure ResetHistory;
    procedure Feed(const AProcs: TArray<TWatchProc>; ATick: UInt64;
      ACpuThresholdPct: Integer; AEvents: TList<TWatchEvent>);
  end;

  { Connected / disconnected, reported once a changed state has lasted. }
  TNetRules = class
  private
    FKnown: Boolean;
    FState: Boolean;
    FPending: Boolean;
    FPendingSince: UInt64;
    FLastUp: UInt64;
    FLastDown: UInt64;
  public
    procedure ResetPending;
    procedure Feed(AConnected: Boolean; ATick: UInt64; AEvents: TList<TWatchEvent>);
  end;

  { Low free space: once when a drive is found or goes below the threshold,
    again only after it recovered to threshold + 1%. }
  TDiskRules = class
  private
    FLow: array['A'..'Z'] of Boolean;
    FNew: string;
  public
    procedure Feed(ADrive: Char; AFreePct: Double; AThresholdPct: Integer);
    { Drives that went low since the last call, as one notice. }
    procedure Flush(AThresholdPct: Integer; AEvents: TList<TWatchEvent>);
  end;

function WatchEvent(AKind: TWatchKind; const ASubject: string; AValue: Int64): TWatchEvent;

implementation

uses
  System.SysUtils;

const
  CCpuHoldMs = 30000;
  CMemWindowMs = 60000;
  CMemGainBytes = Int64(1) shl 30;
  CRepeatMs = 10 * 60 * 1000;
  CNetHoldMs = 5000;

function WatchEvent(AKind: TWatchKind; const ASubject: string; AValue: Int64): TWatchEvent;
begin
  Result.Kind := AKind;
  Result.Subject := ASubject;
  Result.Value := AValue;
  Result.Time := Now;
end;

constructor TProcessRules.Create;
begin
  inherited;
  FBusySince := TDictionary<string, UInt64>.Create;
  FMem := TObjectDictionary<Cardinal, TList<TMemPoint>>.Create([doOwnsValues]);
  FNotified := TDictionary<string, UInt64>.Create;
end;

destructor TProcessRules.Destroy;
begin
  FNotified.Free;
  FMem.Free;
  FBusySince.Free;
  inherited;
end;

procedure TProcessRules.ResetHistory;
begin
  FBusySince.Clear;
  FMem.Clear;
end;

function TProcessRules.Allow(AKind: TWatchKind; const AName: string;
  ATick: UInt64): Boolean;
var
  Key: string;
  Last: UInt64;
begin
  Key := IntToStr(Ord(AKind)) + LowerCase(AName);
  Result := not FNotified.TryGetValue(Key, Last) or (ATick - Last >= CRepeatMs);
  if Result then
    FNotified.AddOrSetValue(Key, ATick);
end;

procedure TProcessRules.Feed(const AProcs: TArray<TWatchProc>; ATick: UInt64;
  ACpuThresholdPct: Integer; AEvents: TList<TWatchEvent>);
var
  Cpu: TDictionary<string, Double>;
  Gain: TDictionary<string, Int64>;
  Names: TDictionary<string, string>;
  Seen: TDictionary<Cardinal, Boolean>;
  Hist: TList<TMemPoint>;
  Point: TMemPoint;
  P: TWatchProc;
  Key: string;
  Lowest, Total: Int64;
  C: Double;
  Since: UInt64;
  Pid: Cardinal;
  i: Integer;
begin
  Cpu := TDictionary<string, Double>.Create;
  Gain := TDictionary<string, Int64>.Create;
  Names := TDictionary<string, string>.Create;
  Seen := TDictionary<Cardinal, Boolean>.Create;
  try
    for P in AProcs do
    begin
      Key := LowerCase(P.Name);
      Names.AddOrSetValue(Key, P.Name);
      if not Cpu.TryGetValue(Key, C) then
        C := 0;
      Cpu.AddOrSetValue(Key, C + P.CpuPct);

      { Growth is counted per process, so one that starts or ends (or a name
        that restarts) is not taken for a surge. }
      if P.Pid = 0 then
        Continue;
      Seen.AddOrSetValue(P.Pid, True);
      if not FMem.TryGetValue(P.Pid, Hist) then
      begin
        Hist := TList<TMemPoint>.Create;
        FMem.Add(P.Pid, Hist);
      end;
      while (Hist.Count > 0) and (ATick - Hist[0].Tick > CMemWindowMs) do
        Hist.Delete(0);
      Lowest := P.MemBytes;
      for i := 0 to Hist.Count - 1 do
        if Hist[i].Bytes < Lowest then
          Lowest := Hist[i].Bytes;
      Point.Tick := ATick;
      Point.Bytes := P.MemBytes;
      Hist.Add(Point);
      if not Gain.TryGetValue(Key, Total) then
        Total := 0;
      Gain.AddOrSetValue(Key, Total + P.MemBytes - Lowest);
    end;

    for Pid in FMem.Keys.ToArray do
      if not Seen.ContainsKey(Pid) then
        FMem.Remove(Pid);

    for Key in FBusySince.Keys.ToArray do
      if not Cpu.TryGetValue(Key, C) or (C < ACpuThresholdPct) then
        FBusySince.Remove(Key);
    for Key in Cpu.Keys do
      if Cpu[Key] >= ACpuThresholdPct then
      begin
        if not FBusySince.TryGetValue(Key, Since) then
          FBusySince.Add(Key, ATick)
        else if (ATick - Since >= CCpuHoldMs) and Allow(wkCpu, Key, ATick) then
          AEvents.Add(WatchEvent(wkCpu, Names[Key], ACpuThresholdPct));
      end;

    for Key in Gain.Keys do
      if (Gain[Key] >= CMemGainBytes) and Allow(wkMem, Key, ATick) then
        AEvents.Add(WatchEvent(wkMem, Names[Key], Gain[Key]));
  finally
    Seen.Free;
    Names.Free;
    Gain.Free;
    Cpu.Free;
  end;
end;

procedure TNetRules.ResetPending;
begin
  FPending := False;
end;

procedure TNetRules.Feed(AConnected: Boolean; ATick: UInt64;
  AEvents: TList<TWatchEvent>);
var
  Last: UInt64;
begin
  if not FKnown then
  begin
    FKnown := True;
    FState := AConnected;
    Exit;
  end;
  if AConnected = FState then
  begin
    FPending := False;
    Exit;
  end;
  if not FPending then
  begin
    FPending := True;
    FPendingSince := ATick;
  end;
  if ATick - FPendingSince < CNetHoldMs then
    Exit;
  FState := AConnected;
  FPending := False;
  if AConnected then
    Last := FLastUp
  else
    Last := FLastDown;
  if (Last <> 0) and (ATick - Last < CRepeatMs) then
    Exit;
  if AConnected then
  begin
    FLastUp := ATick;
    AEvents.Add(WatchEvent(wkNetUp, '', 0));
  end
  else
  begin
    FLastDown := ATick;
    AEvents.Add(WatchEvent(wkNetDown, '', 0));
  end;
end;

procedure TDiskRules.Feed(ADrive: Char; AFreePct: Double; AThresholdPct: Integer);
begin
  if not CharInSet(ADrive, ['A'..'Z']) then
    Exit;
  if (not FLow[ADrive]) and (AFreePct < AThresholdPct) then
  begin
    FLow[ADrive] := True;
    if FNew <> '' then
      FNew := FNew + ', ';
    FNew := FNew + ADrive;
  end
  else if FLow[ADrive] and (AFreePct >= AThresholdPct + 1) then
    FLow[ADrive] := False;
end;

procedure TDiskRules.Flush(AThresholdPct: Integer; AEvents: TList<TWatchEvent>);
begin
  if FNew = '' then
    Exit;
  AEvents.Add(WatchEvent(wkDisk, FNew, AThresholdPct));
  FNew := '';
end;

end.
