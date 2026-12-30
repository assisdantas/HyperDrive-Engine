{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyepanelloading;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyeLoadingPanel, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyeLoadingPanel', @HyeLoadingPanel.Register);
end;

initialization
  RegisterPackage('hyepanelloading', @Register);
end.
