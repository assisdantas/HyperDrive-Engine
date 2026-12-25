{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyebuttonperiod;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyePeriodButton, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyePeriodButton', @HyePeriodButton.Register);
end;

initialization
  RegisterPackage('hyebuttonperiod', @Register);
end.
