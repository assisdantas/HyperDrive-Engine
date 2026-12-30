{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyetitlepanel;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyePanelTitle, HyeTitleAccess, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyePanelTitle', @HyePanelTitle.Register);
end;

initialization
  RegisterPackage('hyetitlepanel', @Register);
end.
