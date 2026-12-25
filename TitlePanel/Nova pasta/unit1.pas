unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, HyePanelTitle,
  HyePeriodButton, DateTimePicker;

type

  { TForm1 }

  TForm1 = class(TForm)
    DateTimePicker1: TDateTimePicker;
    DateTimePicker2: TDateTimePicker;
    HyePanelTitle1: THyePanelTitle;
    HyePeriodButton1: THyePeriodButton;
    ilControlWindow: TImageList;
  private

  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

end.

