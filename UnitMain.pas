unit UnitMain;

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Variants,
  System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  Vcl.StdCtrls, Vcl.ExtCtrls, Winapi.TlHelp32, Vcl.Grids, System.UITypes,
  Winapi.PsAPI, Vcl.Menus, UnitDetails;

type
  TProcessInfo = record
    ProcessID: DWORD;
    ExeName: string;
    FullPath: string;
  end;

  TSortColumn = (scNone, scPID, scName);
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
  DefaultColWidth := 150;
  DefaultRowHeight := 25;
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
begin
  FPopupMenu.Free;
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

procedure TProcessGrid.LoadProcesses;
var
  Snapshot: THandle;
  ProcEntry: TProcessEntry32;
  Count: Integer;
  hProcess: THandle;
  Buffer: array[0..MAX_PATH - 1] of Char;
begin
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
        hProcess := OpenProcess(PROCESS_QUERY_INFORMATION or PROCESS_VM_READ, False, ProcEntry.th32ProcessID);
        if hProcess <> 0 then
        begin
          if GetModuleFileNameEx(hProcess, 0, Buffer, MAX_PATH) > 0 then
            FProcesses[Count].FullPath := Buffer;
          CloseHandle(hProcess);
        end;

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
  I := Left;
  J := Right;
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
      Inc(I);
      Dec(J);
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
  I := Left;
  J := Right;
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
      Inc(I);
      Dec(J);
    end;
  until I > J;

  if J > Left then QuickSortName(Left, J);
  if I < Right then QuickSortName(I, Right);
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

  if (FSortColumn = scPID) and (Count > 1) then
    QuickSortPID(0, Count - 1);

  if (FSortColumn = scName) and (Count > 1) then
    QuickSortName(0, Count - 1);

  RowCount := Count + 1;
  ColCount := 3;

  Cells[0, 0] := 'PID';
  Cells[1, 0] := 'Nome do Processo';
  Cells[2, 0] := 'Caminho';
  ColWidths[0] := 80;
  ColWidths[1] := 200;
  ColWidths[2] := 410;

  for I := 0 to Count - 1 do
  begin
    Cells[0, I + 1] := IntToStr(FFilteredProcesses[I].ProcessID);
    Cells[1, I + 1] := FFilteredProcesses[I].ExeName;
    Cells[2, I + 1] := FFilteredProcesses[I].FullPath;
  end;

  TForm(Owner).Caption := Format('Gerenciador de Processos - %d processos (%d filtrados)', [Length(FProcesses), Count]);
end;

procedure TProcessGrid.ToggleSort(ACol: Integer);
begin
  if ACol = 0 then
  begin
    if FSortColumn = scPID then
      FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder)))
    else
    begin
      FSortColumn := scPID;
      FSortOrder := soAscending;
    end;
  end
  else if ACol = 1 then
  begin
    if FSortColumn = scName then
      FSortOrder := TSortOrder(Ord(not Boolean(FSortOrder)))
    else
    begin
      FSortColumn := scName;
      FSortOrder := soAscending;
    end;
  end
  else
    Exit;

  ApplyFilterAndSort;
end;

procedure TProcessGrid.DrawCell(ACol, ARow: Integer; ARect: TRect; AState: TGridDrawState);
var
  Arrow: string;
  HeaderText: string;
  TextRect: TRect;
begin
  inherited;

  if (ARow = 0) and ((ACol = 0) or (ACol = 1)) then
  begin
    Canvas.Brush.Color := clBtnFace;
    Canvas.Font.Color := clWindowText;
    Canvas.Font.Style := [fsBold];
    Canvas.FillRect(ARect);

    if (ACol = 0) and (FSortColumn = scPID) then
    begin
      if FSortOrder = soAscending then
        Arrow := ' ^'
      else
        Arrow := ' v';
    end
    else if (ACol = 1) and (FSortColumn = scName) then
    begin
      if FSortOrder = soAscending then
        Arrow := ' ^'
      else
        Arrow := ' v';
    end
    else
      Arrow := '';

    HeaderText := Cells[ACol, ARow] + Arrow;
    TextRect := ARect;
    InflateRect(TextRect, -4, 0);
    DrawText(Canvas.Handle, PChar(HeaderText), Length(HeaderText), TextRect, DT_LEFT or DT_VCENTER or DT_SINGLELINE);
  end;
end;

procedure TProcessGrid.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  ACol, ARow: Integer;
  Pt: TPoint;
begin
  inherited;
  MouseToCell(X, Y, ACol, ARow);

  if (Button = mbLeft) and (ARow = 0) and ((ACol = 0) or (ACol = 1)) then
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
