unit UnitMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  Vcl.StdCtrls, Vcl.ExtCtrls, Winapi.TlHelp32, Vcl.Grids, System.UITypes,
  Winapi.PsAPI, Vcl.Menus, UnitDetails, Winapi.ShellAPI, Winapi.AccCtrl,
  Winapi.AclAPI;

type
  TProcessInfo = record
    ProcessID: DWORD;
    ExeName: string;
    FullPath: string;
    MemoryMB: Double;
    CPUTime: Double;
    StartTime: TDateTime;
    Status: string;
    UserName: string;
    Architecture: string;
    Description: string;
    Icon: TIcon;
  end;

  TSortColumn = (scNone, scPID, scName, scStatus, scUser, scArch, scDesc, scMemory, scCPU, scStart);
  TSortOrder = (soAscending, soDescending);

  TProcessGrid = class(TStringGrid)
  private
    FProcesses: TArray<TProcessInfo>;
    FFilteredProcesses: TArray<TProcessInfo>;
    FOnKillProcess: TNotifyEvent;
    FOnShowDetails: TNotifyEvent;
    FSelectedRow: Integer;
    FFilterText: string;
    FSortColumn: TSortColumn;
    FSortOrder: TSortOrder;
    FPopupMenu: TPopupMenu;
    FMenuItemDetails: TMenuItem;
    FMenuItemKill: TMenuItem;
    FMenuItemSep: TMenuItem;
    procedure ApplyFilterAndSort;
    procedure QuickSortPID(Left, Right: Integer);
    procedure QuickSortName(Left, Right: Integer);
    procedure QuickSortMemory(Left, Right: Integer);
    procedure QuickSortCPU(Left, Right: Integer);
    procedure QuickSortStart(Left, Right: Integer);
    function GetProcessUser(PID: DWORD): string;
    function GetProcessArch(PID: DWORD): string;
    function GetFileDescription(const APath: string): string;
    function GetProcessIcon(const APath: string): TIcon;
  protected
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DrawCell(ACol, ARow: Integer; ARect: TRect; AState: TGridDrawState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure LoadProcesses;
    procedure SetFilter(const AFilter: string);
    procedure ToggleSort(ACol: Integer);
    procedure HandleKillClick(Sender: TObject);
    procedure HandleDetailsClick(Sender: TObject);
    property Processes: TArray<TProcessInfo> read FProcesses;
    property FilteredProcesses: TArray<TProcessInfo> read FFilteredProcesses;
    property OnKillProcess: TNotifyEvent read FOnKillProcess write FOnKillProcess;
    property OnShowDetails: TNotifyEvent read FOnShowDetails write FOnShowDetails;
    property SelectedRow: Integer read FSelectedRow;
  end;

  TFormMain = class(TForm)
    PanelTop: TPanel;
    btnRefresh: TButton;
    lblTitle: TLabel;
    lblStatus: TLabel;
    EditFilter: TEdit;
    lblFilter: TLabel;
    procedure FormCreate(Sender: TObject);
    procedure btnRefreshClick(Sender: TObject);
    procedure EditFilterChange(Sender: TObject);
  private
    FGrid: TProcessGrid;
    procedure HandleKillProcess(Sender: TObject);
    procedure HandleShowDetails(Sender: TObject);
  public
  end;

var
  FormMain: TFormMain;
  GKillPID: DWORD;

implementation

{$R *.dfm}

function EnumWindowsProc(hwnd: HWND; lParam: LPARAM): BOOL; stdcall;
var
  dwPID: DWORD;
begin
  GetWindowThreadProcessId(hwnd, @dwPID);
  if dwPID = GKillPID then
    PostMessage(hwnd, WM_CLOSE, 0, 0);
  Result := True;
end;

constructor TProcessGrid.Create(AOwner: TComponent);
begin
  inherited;
  FixedCols := 0;
  FixedRows := 1;
  DefaultColWidth := 120;
  DefaultRowHeight := 32;
  ScrollBars := ssVertical;
  Options := Options - [goEditing] + [goThumbTracking];
  Align := alClient;
  Parent := TForm(AOwner);
  FSelectedRow := 0;
  FSortColumn := scNone;
  FSortOrder := soAscending;

  FPopupMenu := TPopupMenu.Create(Self);
  FMenuItemDetails := TMenuItem.Create(FPopupMenu);
  FMenuItemDetails.Caption := 'Exibir mais informacoes';
  FMenuItemDetails.OnClick := HandleDetailsClick;
  FPopupMenu.Items.Add(FMenuItemDetails);

  FMenuItemSep := TMenuItem.Create(FPopupMenu);
  FMenuItemSep.Caption := '-';
  FPopupMenu.Items.Add(FMenuItemSep);

  FMenuItemKill := TMenuItem.Create(FPopupMenu);
  FMenuItemKill.Caption := 'Finalizar Processo';
  FMenuItemKill.OnClick := HandleKillClick;
  FPopupMenu.Items.Add(FMenuItemKill);
end;

destructor TProcessGrid.Destroy;
var
  I: Integer;
begin
  FPopupMenu.Free;
  for I := 0 to Length(FProcesses) - 1 do
    FProcesses[I].Icon.Free;
  inherited;
end;

procedure TProcessGrid.HandleKillClick(Sender: TObject);
begin
  if Assigned(FOnKillProcess) then
    FOnKillProcess(Self);
end;

procedure TProcessGrid.HandleDetailsClick(Sender: TObject);
begin
  if Assigned(FOnShowDetails) then
    FOnShowDetails(Self);
end;

function TProcessGrid.GetProcessUser(PID: DWORD): string;
var
  hProcess, hToken: THandle;
  cbSize: DWORD;
  ptu: PTokenUser;
  Name, Domain: array[0..255] of Char;
  cchName, cchDomain: DWORD;
  snu: SID_NAME_USE;
begin
  Result := '';
  hProcess := OpenProcess(PROCESS_QUERY_INFORMATION, False, PID);
  if hProcess <> 0 then
  begin
    if OpenProcessToken(hProcess, TOKEN_QUERY, hToken) then
    begin
      GetTokenInformation(hToken, TokenUser, nil, 0, cbSize);
      ptu := AllocMem(cbSize);
      try
        if GetTokenInformation(hToken, TokenUser, ptu, cbSize, cbSize) then
        begin
          cchName := 256;
          cchDomain := 256;
          if LookupAccountSid(nil, ptu.User.Sid, Name, cchName, Domain, cchDomain, snu) then
            Result := Format('%s\%s', [Domain, Name]);
        end;
      finally
        FreeMem(ptu);
      end;
      CloseHandle(hToken);
    end;
    CloseHandle(hProcess);
  end;
end;

function TProcessGrid.GetProcessArch(PID: DWORD): string;
var
  hProcess: THandle;
  IsWow64: BOOL;
begin
  Result := '-';
  hProcess := OpenProcess(PROCESS_QUERY_INFORMATION, False, PID);
  if hProcess <> 0 then
  begin
    if IsWow64Process(hProcess, IsWow64) then
    begin
      if IsWow64 then
        Result := '32-bit'
      else
        Result := '64-bit';
    end;
    CloseHandle(hProcess);
  end;
end;

function TProcessGrid.GetFileDescription(const APath: string): string;
var
  InfoSize, Handle: DWORD;
  Buffer: PChar;
  Value: Pointer;
  Len: UINT;
begin
  Result := '';
  if (APath = '') or not FileExists(APath) then Exit;
  InfoSize := GetFileVersionInfoSize(PChar(APath), Handle);
  if InfoSize > 0 then
  begin
    GetMem(Buffer, InfoSize);
    try
      if GetFileVersionInfo(PChar(APath), Handle, InfoSize, Buffer) then
      begin
        if VerQueryValue(Buffer, '\StringFileInfo\040904B0\FileDescription', Value, Len) then
          Result := PChar(Value)
        else if VerQueryValue(Buffer, '\StringFileInfo\041604B0\FileDescription', Value, Len) then
          Result := PChar(Value);
      end;
    finally
      FreeMem(Buffer);
    end;
  end;
end;

function TProcessGrid.GetProcessIcon(const APath: string): TIcon;
var
  hIcon: THandle;
begin
  Result := TIcon.Create;
  if (APath <> '') and FileExists(APath) then
  begin
    hIcon := ExtractIcon(HInstance, PChar(APath), 0);
    if hIcon <> 0 then
      Result.Handle := hIcon
    else
      Result.Handle := LoadIcon(0, IDI_APPLICATION);
  end
  else
    Result.Handle := LoadIcon(0, IDI_APPLICATION);
end;

procedure TProcessGrid.LoadProcesses;
var
  Snapshot: THandle;
  ProcEntry: TProcessEntry32;
  Count: Integer;
  hProcess: THandle;
  Buffer: array[0..MAX_PATH - 1] of Char;
  MemCounters: PROCESS_MEMORY_COUNTERS;
  CreationTime, ExitTime, KernelTime, UserTime: TFileTime;
  TotalCPU: Int64;
  st: TSystemTime;
  I: Integer;
begin
  for I := 0 to Length(FProcesses) - 1 do
    FProcesses[I].Icon.Free;

  FProcesses := nil;
  Count := 0;

  Snapshot := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if Snapshot = INVALID_HANDLE_VALUE then
    Exit;

  try
    ProcEntry.dwSize := SizeOf(TProcessEntry32);
    if Process32First(Snapshot, ProcEntry) then
    begin
      repeat
        SetLength(FProcesses, Count + 1);
        FProcesses[Count].ProcessID := ProcEntry.th32ProcessID;
        FProcesses[Count].ExeName := ProcEntry.szExeFile;
        FProcesses[Count].FullPath := '';
        FProcesses[Count].MemoryMB := 0;
        FProcesses[Count].CPUTime := 0;
        FProcesses[Count].StartTime := 0;
        FProcesses[Count].Status := 'Em execucao';
        FProcesses[Count].UserName := '';
        FProcesses[Count].Architecture := '-';
        FProcesses[Count].Description := '';
        FProcesses[Count].Icon := nil;

        hProcess := OpenProcess(PROCESS_QUERY_INFORMATION or PROCESS_VM_READ, False, ProcEntry.th32ProcessID);
        if hProcess <> 0 then
        begin
          if GetModuleFileNameEx(hProcess, 0, Buffer, MAX_PATH) > 0 then
          begin
            FProcesses[Count].FullPath := Buffer;
            FProcesses[Count].Description := GetFileDescription(Buffer);
            FProcesses[Count].Icon := GetProcessIcon(Buffer);
          end
          else
            FProcesses[Count].Icon := GetProcessIcon('');

          MemCounters.cb := SizeOf(PROCESS_MEMORY_COUNTERS);
          if GetProcessMemoryInfo(hProcess, @MemCounters, SizeOf(MemCounters)) then
            FProcesses[Count].MemoryMB := MemCounters.WorkingSetSize / (1024 * 1024);

          if GetProcessTimes(hProcess, CreationTime, ExitTime, KernelTime, UserTime) then
          begin
            TotalCPU := Int64(KernelTime.dwLowDateTime or (Int64(KernelTime.dwHighDateTime) shl 32)) +
                        Int64(UserTime.dwLowDateTime or (Int64(UserTime.dwHighDateTime) shl 32));
            FProcesses[Count].CPUTime := TotalCPU / 10000000;

            FileTimeToSystemTime(CreationTime, st);
            FProcesses[Count].StartTime := EncodeDate(st.wYear, st.wMonth, st.wDay) +
                                           EncodeTime(st.wHour, st.wMinute, st.wSecond, st.wMilliseconds);
          end;

          FProcesses[Count].UserName := GetProcessUser(ProcEntry.th32ProcessID);
          FProcesses[Count].Architecture := GetProcessArch(ProcEntry.th32ProcessID);

          CloseHandle(hProcess);
        end
        else
          FProcesses[Count].Icon := GetProcessIcon('');

        Inc(Count);
      until not Process32Next(Snapshot, ProcEntry);
    end;
  finally
    CloseHandle(Snapshot);
  end;

  ApplyFilterAndSort;
end;

procedure TProcessGrid.SetFilter(const AFilter: string);
begin
  FFilterText := AFilter;
  ApplyFilterAndSort;
end;

procedure TProcessGrid.QuickSortPID(Left, Right: Integer);
var
  I, J: Integer;
  Pivot: DWORD;
  Temp: TProcessInfo;
begin
  I := Left; J := Right;
  Pivot := FFilteredProcesses[(Left + Right) div 2].ProcessID;
  repeat
    if FSortOrder = soAscending then
    begin
      while FFilteredProcesses[I].ProcessID < Pivot do Inc(I);
      while FFilteredProcesses[J].ProcessID > Pivot do Dec(J);
    end
    else
    begin
      while FFilteredProcesses[I].ProcessID > Pivot do Inc(I);
      while FFilteredProcesses[J].ProcessID < Pivot do Dec(J);
    end;
    if I <= J then
    begin
      Temp := FFilteredProcesses[I];
      FFilteredProcesses[I] := FFilteredProcesses[J];
      FFilteredProcesses[J] := Temp;
      Inc(I); Dec(J);
    end;
  until I > J;
  if J > Left then QuickSortPID(Left, J);
  if I < Right then QuickSortPID(I, Right);
end;

procedure TProcessGrid.QuickSortName(Left, Right: Integer);
var
  I, J: Integer;
  Pivot: string;
  Temp: TProcessInfo;
begin
  I := Left; J := Right;
  Pivot := FFilteredProcesses[(Left + Right) div 2].ExeName;
  repeat
    if FSortOrder = soAscending then
    begin
      while CompareText(FFilteredProcesses[I].ExeName, Pivot) < 0 do Inc(I);
      while CompareText(FFilteredProcesses[J].ExeName, Pivot) > 0 do Dec(J);
    end
    else
    begin
      while CompareText(FFilteredProcesses[I].ExeName, Pivot) > 0 do Inc(I);
      while CompareText(FFilteredProcesses[J].ExeName, Pivot) < 0 do Dec(J);
    end;
    if I <= J then
    begin
      Temp := FFilteredProcesses[I];
      FFilteredProcesses[I] := FFilteredProcesses[J];
      FFilteredProcesses[J] := Temp;
      Inc(I); Dec(J);
    end;
  until I > J;
  if J > Left then QuickSortName(Left, J);
  if I < Right then QuickSortName(I, Right);
end;

procedure TProcessGrid.QuickSortMemory(Left, Right: Integer);
var
  I, J: Integer;
  Pivot: Double;
  Temp: TProcessInfo;
begin
  I := Left; J := Right;
  Pivot := FFilteredProcesses[(Left + Right) div 2].MemoryMB;
  repeat
    if FSortOrder = soAscending then
    begin
      while FFilteredProcesses[I].MemoryMB < Pivot do Inc(I);
      while FFilteredProcesses[J].MemoryMB > Pivot do Dec(J);
    end
    else
    begin
      while FFilteredProcesses[I].MemoryMB > Pivot do Inc(I);
      while FFilteredProcesses[J].MemoryMB < Pivot do Dec(J);
    end;
    if I <= J then
    begin
      Temp := FFilteredProcesses[I];
      FFilteredProcesses[I] := FFilteredProcesses[J];
      FFilteredProcesses[J] := Temp;
      Inc(I); Dec(J);
    end;
  until I > J;
  if J > Left then QuickSortMemory(Left, J);
  if I < Right then QuickSortMemory(I, Right);
end;

procedure TProcessGrid.QuickSortCPU(Left, Right: Integer);
var
  I, J: Integer;
  Pivot: Double;
  Temp: TProcessInfo;
begin
  I := Left; J := Right;
  Pivot := FFilteredProcesses[(Left + Right) div 2].CPUTime;
  repeat
    if FSortOrder = soAscending then
    begin
      while FFilteredProcesses[I].CPUTime < Pivot do Inc(I);
      while FFilteredProcesses[J].CPUTime > Pivot do Dec(J);
    end
    else
    begin
      while FFilteredProcesses[I].CPUTime > Pivot do Inc(I);
      while FFilteredProcesses[J].CPUTime < Pivot do Dec(J);
    end;
    if I <= J then
    begin
      Temp := FFilteredProcesses[I];
      FFilteredProcesses[I] := FFilteredProcesses[J];
      FFilteredProcesses[J] := Temp;
      Inc(I); Dec(J);
    end;
  until I > J;
  if J > Left then QuickSortCPU(Left, J);
  if I < Right then QuickSortCPU(I, Right);
end;

procedure TProcessGrid.QuickSortStart(Left, Right: Integer);
var
  I, J: Integer;
  Pivot: TDateTime;
  Temp: TProcessInfo;
begin
  I := Left; J := Right;
  Pivot := FFilteredProcesses[(Left + Right) div 2].StartTime;
  repeat
    if FSortOrder = soAscending then
    begin
      while FFilteredProcesses[I].StartTime < Pivot do Inc(I);
      while FFilteredProcesses[J].StartTime > Pivot do Dec(J);
    end
    else
    begin
      while FFilteredProcesses[I].StartTime > Pivot do Inc(I);
      while FFilteredProcesses[J].StartTime < Pivot do Dec(J);
    end;
    if I <= J then
    begin
      Temp := FFilteredProcesses[I];
      FFilteredProcesses[I] := FFilteredProcesses[J];
      FFilteredProcesses[J] := Temp;
      Inc(I); Dec(J);
    end;
  until I > J;
  if J > Left then QuickSortStart(Left, J);
  if I < Right then QuickSortStart(I, Right);
end;

procedure TProcessGrid.ApplyFilterAndSort;
var
  I: Integer;
  Count: Integer;
  FilterUpper: string;
begin
  FFilteredProcesses := nil;
  Count := 0;
  FilterUpper := UpperCase(FFilterText);

  for I := 0 to Length(FProcesses) - 1 do
  begin
    if FilterUpper = '' then
    begin
      SetLength(FFilteredProcesses, Count + 1);
      FFilteredProcesses[Count] := FProcesses[I];
      Inc(Count);
    end
    else if (Pos(FilterUpper, UpperCase(FProcesses[I].ExeName)) > 0) or
            (Pos(FilterUpper, IntToStr(FProcesses[I].ProcessID)) > 0) or
            (Pos(FilterUpper, UpperCase(FProcesses[I].FullPath)) > 0) then
    begin
      SetLength(FFilteredProcesses, Count + 1);
      FFilteredProcesses[Count] := FProcesses[I];
      Inc(Count);
    end;
  end;

  if (FSortColumn = scPID) and (Count > 1) then QuickSortPID(0, Count - 1);
  if (FSortColumn = scName) and (Count > 1) then QuickSortName(0, Count - 1);
  if (FSortColumn = scMemory) and (Count > 1) then QuickSortMemory(0, Count - 1);
  if (FSortColumn = scCPU) and (Count > 1) then QuickSortCPU(0, Count - 1);
  if (FSortColumn = scStart) and (Count > 1) then QuickSortStart(0, Count - 1);

  RowCount := Count + 1;
  ColCount := 10;

  Cells[0, 0] := 'PID';
  Cells[1, 0] := 'Nome';
  Cells[2, 0] := 'Status';
  Cells[3, 0] := 'Usuario';
  Cells[4, 0] := 'Arq.';
  Cells[5, 0] := 'Descricao';
  Cells[6, 0] := 'Memoria';
  Cells[7, 0] := 'Tempo CPU';
  Cells[8, 0] := 'Inicio as';
  Cells[9, 0] := 'Caminho';
  ColWidths[0] := 70;
  ColWidths[1] := 120;
  ColWidths[2] := 80;
  ColWidths[3] := 130;
  ColWidths[4] := 60;
  ColWidths[5] := 180;
  ColWidths[6] := 80;
  ColWidths[7] := 80;
  ColWidths[8] := 100;
  ColWidths[9] := 300;

  for I := 0 to Count - 1 do
  begin
    Cells[0, I + 1] := IntToStr(FFilteredProcesses[I].ProcessID);
    Cells[1, I + 1] := FFilteredProcesses[I].ExeName;
    Cells[2, I + 1] := FFilteredProcesses[I].Status;
    Cells[3, I + 1] := FFilteredProcesses[I].UserName;
    Cells[4, I + 1] := FFilteredProcesses[I].Architecture;
    Cells[5, I + 1] := FFilteredProcesses[I].Description;
    Cells[6, I + 1] := Format('%.1f MB', [FFilteredProcesses[I].MemoryMB]);
    Cells[7, I + 1] := Format('%.2fs', [FFilteredProcesses[I].CPUTime]);
    if FFilteredProcesses[I].StartTime > 0 then
      Cells[8, I + 1] := FormatDateTime('hh:nn:ss', FFilteredProcesses[I].StartTime)
    else
      Cells[8, I + 1] := '-';
    Cells[9, I + 1] := FFilteredProcesses[I].FullPath;
  end;

  TForm(Owner).Caption := Format('Gerenciador de Processos - %d processos (%d filtrados)', [Length(FProcesses), Count]);
end;

procedure TProcessGrid.ToggleSort(ACol: Integer);
begin
  case ACol of
    0: if FSortColumn = scPID then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scPID; FSortOrder := soAscending; end;
    1: if FSortColumn = scName then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scName; FSortOrder := soAscending; end;
    2: if FSortColumn = scStatus then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scStatus; FSortOrder := soAscending; end;
    3: if FSortColumn = scUser then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scUser; FSortOrder := soAscending; end;
    4: if FSortColumn = scArch then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scArch; FSortOrder := soAscending; end;
    5: if FSortColumn = scDesc then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scDesc; FSortOrder := soAscending; end;
    6: if FSortColumn = scMemory then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scMemory; FSortOrder := soAscending; end;
    7: if FSortColumn = scCPU then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scCPU; FSortOrder := soAscending; end;
    8: if FSortColumn = scStart then FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder))) else begin FSortColumn := scStart; FSortOrder := soAscending; end;
  else Exit;
  end;
  ApplyFilterAndSort;
end;

procedure TProcessGrid.DrawCell(ACol, ARow: Integer; ARect: TRect; AState: TGridDrawState);
var
  Arrow: string;
  HeaderText: string;
  TextRect: TRect;
  IconRect: TRect;
  Icon: TIcon;
begin
  inherited;

  if (ARow = 0) then
  begin
    Canvas.Brush.Color := clBtnFace;
    Canvas.Font.Color := clWindowText;
    Canvas.Font.Style := [fsBold];
    Canvas.FillRect(ARect);

    case ACol of
      0: if FSortColumn = scPID then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
      1: if FSortColumn = scName then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
      2: if FSortColumn = scStatus then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
      3: if FSortColumn = scUser then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
      4: if FSortColumn = scArch then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
      5: if FSortColumn = scDesc then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
      6: if FSortColumn = scMemory then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
      7: if FSortColumn = scCPU then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
      8: if FSortColumn = scStart then if FSortOrder = soAscending then Arrow := ' ^' else Arrow := ' v';
    end;

    HeaderText := Cells[ACol, ARow] + Arrow;
    TextRect := ARect;
    InflateRect(TextRect, -4, 0);
    DrawText(Canvas.Handle, PChar(HeaderText), Length(HeaderText), TextRect, DT_LEFT or DT_VCENTER or DT_SINGLELINE);
  end
  else if (ACol = 1) and (ARow > 0) and Assigned(FFilteredProcesses[ARow - 1].Icon) then
  begin
    Icon := FFilteredProcesses[ARow - 1].Icon;
    IconRect := ARect;
    IconRect.Left := ARect.Left + 2;
    IconRect.Top := ARect.Top + 4;
    IconRect.Right := ARect.Left + 20;
    IconRect.Bottom := ARect.Top + 20;
    DrawIconEx(Canvas.Handle, IconRect.Left, IconRect.Top, Icon.Handle, 16, 16, 0, 0, DI_NORMAL);

    Canvas.Brush.Style := bsClear;
    TextRect := ARect;
    TextRect.Left := IconRect.Right + 4;
    DrawText(Canvas.Handle, PChar(Cells[ACol, ARow]), -1, TextRect, DT_LEFT or DT_VCENTER or DT_SINGLELINE);
  end;
end;

procedure TProcessGrid.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  ACol, ARow: Integer;
  Pt: TPoint;
begin
  inherited;
  MouseToCell(X, Y, ACol, ARow);

  if (Button = mbLeft) and (ARow = 0) and (ACol <= 8) then
  begin
    ToggleSort(ACol);
    Exit;
  end;

  if (Button = mbRight) and (ARow > 0) then
  begin
    FSelectedRow := ARow;
    Row := ARow;
    Pt := ClientToScreen(Point(X, Y));
    FPopupMenu.Popup(Pt.X, Pt.Y);
    Exit;
  end;

  if (Button = mbLeft) and (ARow > 0) then
  begin
    FSelectedRow := ARow;
    Row := ARow;
  end;
end;

procedure TFormMain.FormCreate(Sender: TObject);
begin
  EditFilter.Text := '';
  FGrid := TProcessGrid.Create(Self);
  FGrid.OnKillProcess := HandleKillProcess;
  FGrid.OnShowDetails := HandleShowDetails;
  FGrid.LoadProcesses;
  lblStatus.Caption := 'Clique direito em um processo para ver as opcoes';
end;

procedure TFormMain.btnRefreshClick(Sender: TObject);
begin
  FGrid.LoadProcesses;
  lblStatus.Caption := 'Lista atualizada!';
end;

procedure TFormMain.EditFilterChange(Sender: TObject);
begin
  FGrid.SetFilter(EditFilter.Text);
  lblStatus.Caption := Format('Filtro: "%s"', [EditFilter.Text]);
end;

procedure TFormMain.HandleKillProcess(Sender: TObject);
var
  SelectedRow: Integer;
  PID: DWORD;
  ProcessName: string;
  hProcess: THandle;
begin
  SelectedRow := FGrid.SelectedRow;
  if SelectedRow <= 0 then
  begin
    ShowMessage('Selecione um processo para finalizar.');
    Exit;
  end;

  PID := FGrid.FilteredProcesses[SelectedRow - 1].ProcessID;
  ProcessName := FGrid.FilteredProcesses[SelectedRow - 1].ExeName;

  if MessageDlg(
    Format('Deseja finalizar o processo "%s" (PID: %d)?', [ProcessName, PID]),
    mtConfirmation, [mbYes, mbNo], 0) = mrNo then
    Exit;

  hProcess := OpenProcess(PROCESS_TERMINATE, False, PID);
  if hProcess <> 0 then
  try
    if TerminateProcess(hProcess, 0) then
    begin
      ShowMessage(Format('Processo "%s" finalizado com sucesso!', [ProcessName]));
      FGrid.LoadProcesses;
      Exit;
    end;
  finally
    CloseHandle(hProcess);
  end;

  GKillPID := PID;
  EnumWindows(@EnumWindowsProc, 0);
  ShowMessage(Format('Fechamento suave enviado para "%s". Se nao fechar sozinho, execute como administrador.', [ProcessName]));
  FGrid.LoadProcesses;
end;

procedure TFormMain.HandleShowDetails(Sender: TObject);
var
  SelectedRow: Integer;
  PID: DWORD;
  ProcessName: string;
begin
  SelectedRow := FGrid.SelectedRow;
  if SelectedRow <= 0 then
    Exit;

  PID := FGrid.FilteredProcesses[SelectedRow - 1].ProcessID;
  ProcessName := FGrid.FilteredProcesses[SelectedRow - 1].ExeName;

  FormDetails := TFormDetails.Create(Application);
  try
    FormDetails.ShowDetails(PID, ProcessName);
  finally
    FormDetails.Free;
  end;
end;

end.
