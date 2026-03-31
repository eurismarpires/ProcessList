object FormDetails: TFormDetails
  Left = 0
  Top = 0
  BorderIcons = [biSystemMenu]
  BorderStyle = bsDialog
  Caption = 'Detalhes do Processo'
  ClientHeight = 380
  ClientWidth = 550
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  OnShow = FormShow
  PixelsPerInch = 96
  TextHeight = 13
  object PanelHeader: TPanel
    Left = 0
    Top = 0
    Width = 550
    Height = 50
    Align = alTop
    BevelOuter = bvNone
    Color = 15780518
    ParentBackground = False
    TabOrder = 0
    object lblTitle: TLabel
      Left = 16
      Top = 16
      Width = 150
      Height = 20
      Caption = 'Detalhes do Processo'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
  end
  object PanelContent: TPanel
    Left = 0
    Top = 50
    Width = 550
    Height = 280
    Align = alClient
    BevelOuter = bvNone
    TabOrder = 1
    object lblProcessName: TLabel
      Left = 20
      Top = 15
      Width = 70
      Height = 13
      Caption = 'Processo: '
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblPID: TLabel
      Left = 20
      Top = 40
      Width = 30
      Height = 13
      Caption = 'PID: '
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblPath: TLabel
      Left = 20
      Top = 70
      Width = 60
      Height = 13
      Caption = 'Caminho:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblMemory: TLabel
      Left = 20
      Top = 110
      Width = 55
      Height = 13
      Caption = 'Memoria:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblThreads: TLabel
      Left = 20
      Top = 135
      Width = 55
      Height = 13
      Caption = 'Threads:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblHandles: TLabel
      Left = 20
      Top = 160
      Width = 55
      Height = 13
      Caption = 'Handles:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblPriority: TLabel
      Left = 20
      Top = 185
      Width = 55
      Height = 13
      Caption = 'Prioridade:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblStartTime: TLabel
      Left = 20
      Top = 210
      Width = 85
      Height = 13
      Caption = 'Inicio as:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblCPU: TLabel
      Left = 20
      Top = 235
      Width = 80
      Height = 13
      Caption = 'Tempo CPU:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblPathValue: TLabel
      Left = 120
      Top = 70
      Width = 400
      Height = 30
      AutoSize = False
      Caption = '-'
      WordWrap = True
    end
    object lblMemoryValue: TLabel
      Left = 120
      Top = 110
      Width = 200
      Height = 13
      AutoSize = False
      Caption = '-'
    end
    object lblThreadsValue: TLabel
      Left = 120
      Top = 135
      Width = 100
      Height = 13
      AutoSize = False
      Caption = '-'
    end
    object lblHandlesValue: TLabel
      Left = 120
      Top = 160
      Width = 100
      Height = 13
      AutoSize = False
      Caption = '-'
    end
    object lblPriorityValue: TLabel
      Left = 120
      Top = 185
      Width = 200
      Height = 13
      AutoSize = False
      Caption = '-'
    end
    object lblStartTimeValue: TLabel
      Left = 120
      Top = 210
      Width = 200
      Height = 13
      AutoSize = False
      Caption = '-'
    end
    object lblCPUValue: TLabel
      Left = 120
      Top = 235
      Width = 200
      Height = 13
      AutoSize = False
      Caption = '-'
    end
  end
  object btnClose: TButton
    Left = 450
    Top = 340
    Width = 80
    Height = 25
    Caption = 'Fechar'
    TabOrder = 2
    OnClick = btnCloseClick
  end
end
