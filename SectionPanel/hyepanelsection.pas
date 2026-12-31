{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit hyepanelsection;

{$warn 5023 off : no warning about unused units}
interface

uses
  HyeSectionPanel, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('HyeSectionPanel', @HyeSectionPanel.Register);
end;

initialization
  RegisterPackage('hyepanelsection', @Register);
end.
