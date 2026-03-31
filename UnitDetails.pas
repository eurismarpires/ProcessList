unit UnitDetails;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  Vcl.StdCtrls, Vcl.ExtCtrls, Winapi.PsAPI, Winapi.TlHelp32;

type
  TFormDetails = class(TForm)
    PanelHeader: TPanel;
    lblTitle: TLabel;
    PanelContent: TPanel;
    lblProcessName: TLabel;
    lblPID: TLabel;
    lblPath: TLabel;
    lblMemory: TLabel;
    lblThreads: TLabel;
    lblHandles: TLabel;
    lblPriority: TLabel;
    lblStartTime: TLabel;
    lblCPU: TLabel;
    lblPathValue: TLabel;
    lblMemoryValue: TLabel;
    lblThreadsValue: TLabel;
    lblHandlesValue: TLabel;
    lblPriorityValue: TLabel;
    lblStartTimeValue: TLabel;
    lblCPUValue: TLabel;
    btnClose: TButton;
    procedure btnCloseClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    FProcessID: DWORD;
    FProcessName: string;
    procedure LoadProcessDetails;
  public
    procedure ShowDetails(APID: DWORD; const AName: string);
  end;

var
  FormDetails: TFormDetails;

implementation

{$R *.dfm}

procedure TFormDetails.ShowDetails(APID: DWORD; const AName: string);
begin
  FProcessID := APID;
  FProcessName := AName;
  ShowModal;
end;

procedure TFormDetails.FormShow(Sender: TObject);
begin
  lblTitle.Caption := Format('Detalhes - %s', [FProcessName]);
  LoadProcessDetails;
end;

procedure TFormDetails.btnCloseClick(Sender: TObject);
begin
  Close;
end;

procedure TFormDetails.LoadProcessDetails;
var
  hProcess: THandle;
  MemCounters: PROCESS_MEMORY_COUNTERS;
  Buffer: array[0..MAX_PATH - 1] of Char;
  ThreadEntry: TThreadEntry32;
  Snapshot: THandle;
  ThreadCount: Integer;
  CreationTime, ExitTime, KernelTime, UserTime: TFileTime;
  SystemTime: TSystemTime;
  LocalTime: TSystemTime;
  StartTime: TDateTime;
  HandleCount: DWORD;
  PriorityClass: DWORD;
  PriorityStr: string;
  TotalCPU: Int64;
  SystemCPUTime: Int64;
begin
  lblProcessName.Caption := Format('Processo: %s', [FProcessName]);
  lblPID.Caption := Format('PID: %d', [FProcessID]);

  hProcess := OpenProcess(PROCESS_QUERY_INFORMATION or PROCESS_VM_READ, False, FProcessID);
  if hProcess = 0 then
  begin
    lblPathValue.Caption := 'Nao disponivel (sem permissao)';
    lblMemoryValue.Caption := 'Nao disponivel';
    lblThreadsValue.Caption := 'Nao disponivel';
    lblHandlesValue.Caption := 'Nao disponivel';
    lblPriorityValue.Caption := 'Nao disponivel';
    lblStartTimeValue.Caption := 'Nao disponivel';
    lblCPUValue.Caption := 'Nao disponivel';
    Exit;
  end;

  try
    { Caminho completo }
    if GetModuleFileNameEx(hProcess, 0, Buffer, MAX_PATH) > 0 then
      lblPathValue.Caption := Buffer
    else
      lblPathValue.Caption := 'Nao disponivel';

    { Memoria }
    MemCounters.cb := SizeOf(PROCESS_MEMORY_COUNTERS);
    if GetProcessMemoryInfo(hProcess, @MemCounters, SizeOf(MemCounters)) then
      lblMemoryValue.Caption := Format('%.2f MB (Working Set)', [MemCounters.WorkingSetSize / (1024 * 1024)])
    else
      lblMemoryValue.Caption := 'Nao disponivel';

    { Threads }
    ThreadCount := 0;
    Snapshot := CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0);
    if Snapshot <> INVALID_HANDLE_VALUE then
    begin
      ThreadEntry.dwSize := SizeOf(TThreadEntry32);
      if Thread32First(Snapshot, ThreadEntry) then
      begin
        repeat
          if ThreadEntry.th32OwnerProcessID = FProcessID then
            Inc(ThreadCount);
        until not Thread32Next(Snapshot, ThreadEntry);
      end;
      CloseHandle(Snapshot);
    end;
    lblThreadsValue.Caption := IntToStr(ThreadCount);

    { Handles }
    if GetProcessHandleCount(hProcess, HandleCount) then
      lblHandlesValue.Caption := IntToStr(HandleCount)
    else
      lblHandlesValue.Caption := 'Nao disponivel';

    { Prioridade }
    PriorityClass := GetPriorityClass(hProcess);
    case PriorityClass of
      REALTIME_PRIORITY_CLASS: PriorityStr := 'Realtime';
      HIGH_PRIORITY_CLASS: PriorityStr := 'Alta';
      ABOVE_NORMAL_PRIORITY_CLASS: PriorityStr := 'Acima do normal';
      NORMAL_PRIORITY_CLASS: PriorityStr := 'Normal';
      BELOW_NORMAL_PRIORITY_CLASS: PriorityStr := 'Abaixo do normal';
      IDLE_PRIORITY_CLASS: PriorityStr := 'Baixa (Idle)';
    else
      PriorityStr := 'Desconhecida';
    end;
    lblPriorityValue.Caption := PriorityStr;

    { Tempo de inicio }
    if GetProcessTimes(hProcess, CreationTime, ExitTime, KernelTime, UserTime) then
    begin
      FileTimeToSystemTime(CreationTime, SystemTime);
      SystemTimeToTzSpecificLocalTime(nil, SystemTime, LocalTime);
      StartTime := EncodeDate(LocalTime.wYear, LocalTime.wMonth, LocalTime.wDay) +
                   EncodeTime(LocalTime.wHour, LocalTime.wMinute, LocalTime.wSecond, LocalTime.wMilliseconds);
      lblStartTimeValue.Caption := FormatDateTime('dd/mm/yyyy hh:nn:ss', StartTime);
    end
    else
      lblStartTimeValue.Caption := 'Nao disponivel';

    { CPU Time }
    if GetProcessTimes(hProcess, CreationTime, ExitTime, KernelTime, UserTime) then
    begin
      TotalCPU := Int64(KernelTime.dwLowDateTime or (Int64(KernelTime.dwHighDateTime) shl 32)) +
                  Int64(UserTime.dwLowDateTime or (Int64(UserTime.dwHighDateTime) shl 32));
      lblCPUValue.Caption := Format('%.2f segundos', [TotalCPU / 10000000]);
    end
    else
      lblCPUValue.Caption := 'Nao disponivel';

  finally
    CloseHandle(hProcess);
  end;
end;

end.
