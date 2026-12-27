unit uFullScreen;

{ Is a full-screen application covering the monitor the gadget is on? }

interface

uses
  Winapi.Windows;

function IsFullScreenOnMonitorOf(AWnd: HWND): Boolean;

implementation

uses
  Winapi.MultiMon,
  Winapi.DwmApi;

const
  { QUERY_USER_NOTIFICATION_STATE }
  CQunsRunningD3DFullScreen = 3;
  CQunsPresentationMode = 4;

function SHQueryUserNotificationState(out AState: Integer): HRESULT; stdcall;
  external 'shell32.dll' name 'SHQueryUserNotificationState';

function IsOwnWindow(AWnd: HWND): Boolean;
var
  Pid: DWORD;
begin
  Pid := 0;
  GetWindowThreadProcessId(AWnd, @Pid);
  Result := Pid = GetCurrentProcessId;
end;

function IsDesktopWindow(AWnd: HWND): Boolean;
var
  Buf: array[0..63] of Char;
  Name: string;
begin
  if GetClassName(AWnd, Buf, Length(Buf)) = 0 then
    Exit(False);
  Name := Buf;
  Result := (Name = 'Progman') or (Name = 'WorkerW');
end;

function IsCloaked(AWnd: HWND): Boolean;
var
  Cloaked: DWORD;
begin
  Cloaked := 0;
  Result := Succeeded(DwmGetWindowAttribute(AWnd, DWMWA_CLOAKED, @Cloaked,
    SizeOf(Cloaked))) and (Cloaked <> 0);
end;

{ Walks the windows from the top of the Z order. The first ordinary window on
  the monitor decides: full screen only when it covers the whole monitor.
  Looking at the foreground window alone would lose the full-screen state as
  soon as the user clicks something on another monitor. }
function TopWindowCovers(AMon: HMONITOR; const AMonRect: TRect): Boolean;
var
  W: HWND;
  R, Part: TRect;
  ExStyle, Style: NativeInt;
  Covers: Boolean;
begin
  Result := False;
  W := GetTopWindow(0);
  while W <> 0 do
  begin
    if IsWindowVisible(W) and (not IsIconic(W)) then
    begin
      ExStyle := GetWindowLong(W, GWL_EXSTYLE);
      if ((ExStyle and (WS_EX_TRANSPARENT or WS_EX_TOOLWINDOW)) = 0) and
        (not IsOwnWindow(W)) and (not IsCloaked(W)) and
        (not IsDesktopWindow(W)) and
        (MonitorFromWindow(W, MONITOR_DEFAULTTONULL) = AMon) and
        GetWindowRect(W, R) and IntersectRect(Part, R, AMonRect) then
      begin
        Covers := (R.Left <= AMonRect.Left) and (R.Top <= AMonRect.Top) and
          (R.Right >= AMonRect.Right) and (R.Bottom >= AMonRect.Bottom);
        Style := GetWindowLong(W, GWL_STYLE);
        { A window that does not cover decides only if it is an ordinary one.
          Topmost windows (taskbar) and frameless pop-ups (tooltips, menus,
          browser bubbles) float over a full-screen window. }
        if Covers or (((ExStyle and WS_EX_TOPMOST) = 0) and
          (((Style and WS_CAPTION) = WS_CAPTION) or
          ((Style and WS_THICKFRAME) <> 0))) then
        begin
          { A maximized window with a title bar also covers the monitor when
            the taskbar auto-hides; that is not full screen. }
          Exit(Covers and not (IsZoomed(W) and
            ((Style and WS_CAPTION) = WS_CAPTION)));
        end;
      end;
    end;
    W := GetWindow(W, GW_HWNDNEXT);
  end;
end;

function IsFullScreenOnMonitorOf(AWnd: HWND): Boolean;
var
  Mon: HMONITOR;
  Info: TMonitorInfo;
  Fore: HWND;
  State: Integer;
begin
  Result := False;
  Mon := MonitorFromWindow(AWnd, MONITOR_DEFAULTTONEAREST);
  FillChar(Info, SizeOf(Info), 0);
  Info.cbSize := SizeOf(Info);
  if (Mon = 0) or (not GetMonitorInfo(Mon, @Info)) then
    Exit;
  if TopWindowCovers(Mon, Info.rcMonitor) then
    Exit(True);
  { Exclusive full screen and presentation mode. The state is not per
    monitor, so it only counts when the foreground window is on this one. }
  State := 0;
  if Failed(SHQueryUserNotificationState(State)) or
    ((State <> CQunsRunningD3DFullScreen) and (State <> CQunsPresentationMode)) then
    Exit;
  Fore := GetForegroundWindow;
  Result := (Fore <> 0) and (not IsOwnWindow(Fore)) and
    (not IsDesktopWindow(Fore)) and
    (MonitorFromWindow(Fore, MONITOR_DEFAULTTONULL) = Mon);
end;

end.
