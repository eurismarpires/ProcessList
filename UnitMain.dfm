object FormMain: TFormMain
  Left = 0
  Top = 0
  Caption = 'Gerenciador de Processos'
  ClientHeight = 550
  ClientWidth = 800
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  OldCreateOrder = False
  Position = poScreenCenter
  OnCreate = FormCreate
  PixelsPerInch = 96
  TextHeight = 13
  object PanelTop: TPanel
    Left = 0
    Top = 0
    Width = 800
    Height = 80
    Align = alTop
    BevelOuter = bvNone
    ParentBackground = False
    TabOrder = 0
    object lblTitle: TLabel
      Left = 16
      Top = 10
      Width = 209
      Height = 19
      Caption = 'Gerenciador de Processos'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblFilter: TLabel
      Left = 16
      Top = 44
      Width = 37
      Height = 13
      Caption = 'Filtrar:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblStatus: TLabel
      Left = 350
      Top = 44
      Width = 69
      Height = 13
      Caption = 'Carregando...'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clGrayText
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
    end
    object EditFilter: TEdit
      Left = 60
      Top = 40
      Width = 250
      Height = 21
      TabOrder = 0
      OnChange = EditFilterChange
    end
    object btnRefresh: TButton
      Left = 680
      Top = 38
      Width = 100
      Height = 25
      Caption = 'Atualizar Lista'
      TabOrder = 1
      OnClick = btnRefreshClick
    end
  end
end
